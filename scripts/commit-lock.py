"""Commit lock: one agent at a time runs the checks and makes its commit.

    python scripts/commit-lock.py status
    python scripts/commit-lock.py acquire <owner> [--wait SECONDS]
    python scripts/commit-lock.py release <owner>
    python scripts/commit-lock.py run <owner> [--wait SECONDS] [--force-claims] -- <git commit args>
    python scripts/commit-lock.py selftest

The lock is the file .commit-lock in the repo root (git-ignored). Hold it
only around "check + commit", a few minutes at most. A lock older than
STALE_MINUTES counts as free, in case its owner crashed. `acquire --wait N`
polls every 5 s for up to N seconds.

`run` is the safe way to commit: it takes the lock (waiting up to 15 min),
refuses if a file you are about to commit is claimed by another agent
(see scripts/agent-claims.py), runs `bash scripts/check.sh --summary` (a
commit made through this script does not pass the Claude Code commit hook),
runs `git commit <args>`, and releases the lock in a finally block.
Give the files to commit after a second `--` so other agents' staged files
stay out of your commit (new files are added with `git add -N`, intent-to-add,
which another agent's commit does not sweep in the way a normal `git add` does):

    python scripts/commit-lock.py run my-agent -- -m "Subject" -- path/a path/b

`--amend` is refused. Exit codes: 0 ok, 1 held by someone else, a failed
check or a refused commit, 2 usage error; otherwise git's own exit code.
"""

import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STALE_MINUTES = 20
POLL_SECONDS = float(os.environ.get("COMMIT_LOCK_POLL", "5"))
DEFAULT_RUN_WAIT = 900
GUARD_STALE_SECONDS = 30


def lock_path(root):
    return Path(root) / ".commit-lock"


def read(root, now=None):
    now = now or time.time()
    try:
        data = json.loads(lock_path(root).read_text(encoding="utf-8"))
        age = (now - data.get("started", 0)) / 60
    except (OSError, ValueError, AttributeError):
        return None
    if age > STALE_MINUTES or "owner" not in data:
        return None
    data["age"] = round(age, 1)
    return data


def describe(data):
    return f"held by {data['owner']} for {data['age']:.0f} min"


class Guard:
    """Makes read-then-write of the lock atomic across processes (O_EXCL create)."""

    def __init__(self, root):
        self.path = Path(root) / ".commit-lock.guard"

    def __enter__(self):
        deadline = time.time() + 20
        while True:
            try:
                fd = os.open(str(self.path), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
                os.close(fd)
                return self
            except FileExistsError:
                try:
                    if time.time() - self.path.stat().st_mtime > GUARD_STALE_SECONDS:
                        self.path.unlink()
                        continue
                except OSError:
                    pass
            except PermissionError:
                pass
            if time.time() > deadline:
                raise TimeoutError("could not lock " + str(self.path))
            time.sleep(0.02)

    def __exit__(self, *exc):
        for _ in range(50):
            try:
                self.path.unlink()
                return
            except FileNotFoundError:
                return
            except PermissionError:
                time.sleep(0.02)


def write(root, owner):
    target = lock_path(root)
    tmp = target.with_name(f".commit-lock.{os.getpid()}.{threading.get_ident()}.tmp")
    try:
        tmp.write_text(json.dumps({"owner": owner, "started": time.time()}), encoding="utf-8")
        for _ in range(50):
            try:
                os.replace(tmp, target)
                return
            except PermissionError:
                time.sleep(0.02)
        os.replace(tmp, target)
    finally:
        try:
            tmp.unlink()
        except OSError:
            pass


def try_acquire(root, owner):
    """Returns (ok, holder). Re-acquiring your own lock refreshes it."""
    with Guard(root):
        holder = read(root)
        if holder and holder["owner"] != owner:
            return False, holder
        write(root, owner)
    return True, None


def acquire(root, owner, wait=0, out=print):
    deadline = time.time() + wait
    announced = False
    while True:
        ok, holder = try_acquire(root, owner)
        if ok:
            return True
        remaining = deadline - time.time()
        if remaining <= 0:
            out(describe(holder))
            return False
        if not announced and wait > 0:
            out(f"commit lock {describe(holder)}; waiting up to {wait:.0f} s")
            announced = True
        time.sleep(min(POLL_SECONDS, remaining))


def release(root, owner):
    """Returns (ok, holder)."""
    with Guard(root):
        holder = read(root)
        if holder and holder["owner"] != owner:
            return False, holder
        try:
            lock_path(root).unlink()
        except FileNotFoundError:
            pass
    return True, None


# Commit helpers


def load_claims():
    spec = importlib.util.spec_from_file_location("agent_claims", ROOT / "scripts" / "agent-claims.py")
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def git(*args):
    return subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")


def split_commit_args(args):
    """(git args, pathspecs): pathspecs follow a second `--`."""
    if args and args[0] == "commit":
        args = args[1:]
    if "--" in args:
        i = args.index("--")
        return args[:i], args[i + 1 :]
    return args, []


def run_commit(owner, args, wait, force_claims=False):
    git_args, paths = split_commit_args(args)
    if any(a == "--amend" or a.startswith("--amend=") for a in git_args):
        print("refused: never amend; it rewrites a commit another session may have made. Make a new commit.")
        return 2
    if not acquire(ROOT, owner, wait):
        return 1
    try:
        staged = paths or [l for l in git("diff", "--cached", "--name-only").stdout.splitlines() if l]
        if not staged:
            print("nothing to commit: stage files with `git add <paths>` or list them after a second `--`")
            return 1
        try:
            claims = load_claims()
            ok, lines = claims.op_check(ROOT, owner, staged)
            if not ok and not force_claims:
                print("refused: files claimed by another agent (wait for them, or ask them to release):")
                print("\n".join("  " + l for l in lines))
                return 1
        except Exception as e:  # claims are advisory: a broken claims file must not stop a commit
            print(f"(claims not checked: {e})")
        result = subprocess.run(["bash", "scripts/check.sh", "--summary"], cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
        if result.returncode != 0:
            print("Commit blocked: scripts/check.sh failed. Fix these first:")
            print(result.stdout + result.stderr)
            try:
                lines = load_claims().op_scan(ROOT, result.stdout + result.stderr, owner)
                if lines:
                    print("Failing files claimed by another agent (their work in progress; wait for them):")
                    print("\n".join("  " + l for l in lines))
            except Exception:
                pass
            return 1
        # A new file must be known to git before `git commit -- <path>` accepts it. Intent-to-add
        # (`git add -N`) records the name only, so another agent's plain `git commit` does not
        # sweep the file in, which a normal `git add` would let happen.
        for p in paths:
            if (ROOT / p).is_file() and git("ls-files", "--error-unmatch", "--", p).returncode != 0:
                git("add", "-N", "--", p)
        committed = subprocess.run(["git", "commit", *git_args, *(["--", *paths] if paths else [])], cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace")
        print(committed.stdout + committed.stderr, end="")
        return committed.returncode
    finally:
        release(ROOT, owner)


def selftest():
    failures = []

    def expect(name, cond):
        if not cond:
            failures.append(name)
            print("FAIL", name)

    global POLL_SECONDS
    POLL_SECONDS = 0.05
    quiet = lambda _: None  # noqa: E731
    with tempfile.TemporaryDirectory() as root:
        expect("free at start", read(root) is None)
        expect("acquire", acquire(root, "a", 0, quiet))
        expect("re-acquire by the owner", acquire(root, "a", 0, quiet))
        expect("blocked for another owner", not acquire(root, "b", 0, quiet))
        ok, holder = release(root, "b")
        expect("release by a non-owner refused", not ok and holder["owner"] == "a" and read(root) is not None)
        ok, _ = release(root, "a")
        expect("release", ok and read(root) is None)
        ok, _ = release(root, "a")
        expect("release when free is fine", ok)
        # wait: b gets it after a releases
        acquire(root, "a", 0, quiet)
        threading.Timer(0.3, lambda: release(root, "a")).start()
        expect("wait succeeds once released", acquire(root, "b", 5, quiet) and read(root)["owner"] == "b")
        release(root, "b")
        acquire(root, "a", 0, quiet)
        expect("wait times out", not acquire(root, "b", 0.2, quiet))
        # stale
        data = json.loads(lock_path(root).read_text(encoding="utf-8"))
        data["started"] = time.time() - (STALE_MINUTES + 1) * 60
        lock_path(root).write_text(json.dumps(data), encoding="utf-8")
        expect("stale lock counts as free", read(root) is None and acquire(root, "b", 0, quiet))
        release(root, "b")
        # mutual exclusion under contention
        inside, overlap, count = [0], [False], [0]

        def worker(i):
            for _ in range(3):
                acquire(root, f"w{i}", 30, quiet)
                inside[0] += 1
                if inside[0] > 1:
                    overlap[0] = True
                count[0] += 1
                time.sleep(0.01)
                inside[0] -= 1
                release(root, f"w{i}")

        threads = [threading.Thread(target=worker, args=(i,)) for i in range(6)]
        for t in threads:
            t.start()
        for t in threads:
            t.join()
        expect("never two holders at once", not overlap[0] and count[0] == 18)
        expect("no stray files", sorted(p.name for p in Path(root).iterdir()) == [])
        # commit argument parsing
        expect("split without paths", split_commit_args(["-m", "x"]) == (["-m", "x"], []))
        expect("split with paths", split_commit_args(["commit", "-m", "x", "--", "a", "b"]) == (["-m", "x"], ["a", "b"]))
        expect("amend refused", run_commit("a", ["--amend", "-m", "x"], 0) == 2)

    print("selftest FAILED: " + ", ".join(failures) if failures else "selftest passed")
    return 1 if failures else 0


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    command, rest = argv[1], argv[2:]
    if command == "selftest":
        return selftest()
    if command == "status":
        holder = read(ROOT)
        print(describe(holder) if holder else "free")
        return 0
    # Options before `--`; everything after the first `--` is for git.
    git_args = []
    if "--" in rest:
        i = rest.index("--")
        rest, git_args = rest[:i], rest[i + 1 :]
    wait, force_claims, args = None, False, []
    i = 0
    while i < len(rest):
        if rest[i] == "--wait" and i + 1 < len(rest):
            try:
                wait = float(rest[i + 1])
            except ValueError:
                print("--wait takes a number of seconds")
                return 2
            i += 2
        elif rest[i] == "--force-claims":
            force_claims = True
            i += 1
        else:
            args.append(rest[i])
            i += 1
    if not args or not args[0]:
        print("owner required")
        return 2
    owner = args[0]
    if command == "acquire":
        if acquire(ROOT, owner, wait or 0):
            print(f"acquired by {owner}")
            return 0
        return 1
    if command == "release":
        ok, holder = release(ROOT, owner)
        print("released" if ok else describe(holder))
        return 0 if ok else 1
    if command == "run":
        if not git_args:
            print("usage: run <owner> -- <git commit args>")
            return 2
        return run_commit(owner, git_args, DEFAULT_RUN_WAIT if wait is None else wait, force_claims)
    print("unknown command")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
