"""Agent claims: say which files you are editing so parallel agents keep out.

    python scripts/agent-claims.py claim <owner> <path-or-glob>... [--purpose TEXT]
    python scripts/agent-claims.py release <owner> [path...]
    python scripts/agent-claims.py status
    python scripts/agent-claims.py check <owner> <path>...
    python scripts/agent-claims.py who <path>... [--except OWNER]    (holder of each claimed path)
    python scripts/agent-claims.py scan [--except OWNER]             (reads text on stdin, lists claimed files in it)
    python scripts/agent-claims.py selftest

Claims live in .agent-claims.json in the repo root (git-ignored), shared by
every session that works in this folder. A claim is a path, a directory
(it covers every file under it) or a glob (src/server/Sign*). Claims older
than STALE_HOURS count as free, in case their owner crashed. Writes are
atomic (temp file + os.replace) and read-modify-write runs under a small
lock file, so two agents claiming at once do not lose each other's update.
The owner is your agent id (for example "sign-agent" or "main").

Exit codes: 0 ok, 1 conflict with another owner, 2 usage error.
"""

import fnmatch
import json
import os
import re
import sys
import tempfile
import threading
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
STALE_HOURS = 4
LOCK_STALE_SECONDS = 30
LOCK_WAIT_SECONDS = 20


def store_path(root):
    return Path(root) / ".agent-claims.json"


def norm(path, root=None):
    """Repo-relative, forward slashes, no leading ./ or trailing /."""
    p = str(path).strip().replace("\\", "/")
    root_s = str(Path(root or ROOT)).replace("\\", "/").rstrip("/")
    if p.lower().startswith(root_s.lower() + "/"):
        p = p[len(root_s) + 1 :]
    while p.startswith("./"):
        p = p[2:]
    return p.rstrip("/")


def covers(pattern, path):
    """True if the claim `pattern` covers `path`: same file, a directory above it, or a glob match.
    Case-insensitive, like Windows."""
    pattern, path = pattern.lower(), path.lower()
    if pattern == path or path.startswith(pattern + "/"):
        return True
    parts = path.split("/")
    for i in range(1, len(parts) + 1):
        if fnmatch.fnmatchcase("/".join(parts[:i]), pattern):
            return True
    return False


def overlaps(a, b):
    return covers(a, b) or covers(b, a)


class Guard:
    """A short-lived lock file around read-modify-write. O_EXCL create is atomic on every OS."""

    def __init__(self, root):
        self.path = Path(root) / ".agent-claims.json.lock"

    def __enter__(self):
        deadline = time.time() + LOCK_WAIT_SECONDS
        while True:
            try:
                fd = os.open(str(self.path), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
                os.write(fd, str(os.getpid()).encode())
                os.close(fd)
                return self
            except FileExistsError:
                try:
                    if time.time() - self.path.stat().st_mtime > LOCK_STALE_SECONDS:
                        self.path.unlink()  # a crashed writer left it behind
                        continue
                except OSError:
                    pass  # it vanished or is being replaced: retry
            except PermissionError:
                pass  # Windows: the file is mid-delete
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


def load(root, now=None):
    """All fresh claims, each with an `age` in minutes. Stale ones are dropped."""
    now = now or time.time()
    text = None
    for _ in range(50):
        try:
            text = store_path(root).read_text(encoding="utf-8")
            break
        except FileNotFoundError:
            return []
        except PermissionError:
            time.sleep(0.02)  # being replaced right now (Windows)
        except OSError:
            return []
    try:
        claims = json.loads(text or "{}").get("claims", [])
    except (ValueError, AttributeError):
        return []
    fresh = []
    for c in claims:
        if not isinstance(c, dict) or "owner" not in c or "pattern" not in c:
            continue
        age_h = (now - c.get("started", 0)) / 3600
        if age_h > STALE_HOURS:
            continue
        c["age"] = round(age_h * 60)
        fresh.append(c)
    return fresh


def save(root, claims):
    target = store_path(root)
    clean = [{k: v for k, v in c.items() if k != "age"} for c in claims]
    tmp = target.with_name(f".agent-claims.json.{os.getpid()}.{threading.get_ident()}.tmp")
    try:
        tmp.write_text(json.dumps({"claims": clean}, indent=2) + "\n", encoding="utf-8")
        for _ in range(50):
            try:
                os.replace(tmp, target)
                return
            except PermissionError:
                time.sleep(0.02)  # a reader has it open on Windows
        os.replace(tmp, target)
    finally:
        try:
            tmp.unlink()
        except OSError:
            pass


def describe(c):
    return f"{c['pattern']} held by {c['owner']} for {c['age']} min: {c.get('purpose', 'unspecified')}"


def conflicts(claims, owner, path):
    return [c for c in claims if c["owner"] != owner and overlaps(c["pattern"], path)]


# Operations. Each takes the root so the selftest can use a temp folder.


def op_claim(root, owner, patterns, purpose="unspecified"):
    """Returns (ok, lines). All or nothing: one conflict claims nothing."""
    patterns = [norm(p, root) for p in patterns]
    with Guard(root):
        claims = load(root)
        bad = []
        for p in patterns:
            bad += conflicts(claims, owner, p)
        if bad:
            return False, [describe(c) for c in bad]
        now = time.time()
        for p in patterns:
            claims = [c for c in claims if not (c["owner"] == owner and c["pattern"].lower() == p.lower())]
            claims.append({"owner": owner, "pattern": p, "purpose": purpose, "started": now})
        save(root, claims)
    return True, [f"{owner} claimed {', '.join(patterns)}"]


def op_release(root, owner, paths=()):
    paths = [norm(p, root) for p in paths]
    with Guard(root):
        claims = load(root)
        keep, gone = [], []
        for c in claims:
            mine = c["owner"] == owner
            if mine and (not paths or any(covers(p, c["pattern"]) for p in paths)):
                gone.append(c)
            else:
                keep.append(c)
        if gone or store_path(root).exists():
            save(root, keep)  # also drops stale claims
    return [f"released {len(gone)} claim(s) of {owner}"]


def op_check(root, owner, paths):
    """Returns (ok, lines): ok when every path is unclaimed or claimed by `owner`."""
    claims = load(root)
    bad = []
    for p in paths:
        bad += conflicts(claims, owner, norm(p, root))
    if bad:
        return False, [describe(c) for c in bad]
    return True, []


def op_who(root, paths, except_owner=None):
    """One line per path that is claimed by anyone but except_owner."""
    claims = [c for c in load(root) if c["owner"] != except_owner]
    out = []
    for p in paths:
        n = norm(p, root)
        for c in claims:
            if overlaps(c["pattern"], n):
                out.append(f"{p}: claimed by {c['owner']} ({c.get('purpose', 'unspecified')}, {c['age']} min)")
                break
    return out


PATH_RE = re.compile(r"(?:[A-Za-z]:)?[A-Za-z0-9_./\\-]+\.(?:luau|lua|md|json|py|sh|toml|yml)")


def op_scan(root, text, except_owner=None):
    """Claimed files named in `text` (for example check output): one line per file."""
    seen, paths = set(), []
    for m in PATH_RE.findall(text):
        n = norm(m, root)
        if n not in seen:
            seen.add(n)
            paths.append(m.replace("\\", "/"))
    return op_who(root, paths, except_owner)


def op_status(root):
    claims = load(root)
    if not claims:
        return ["no claims"]
    return [f"{c['owner']:<18} {c['age']:>4} min  {c['pattern']}  ({c.get('purpose', 'unspecified')})" for c in claims]


def selftest():
    failures = []

    def expect(name, cond):
        if not cond:
            failures.append(name)
            print("FAIL", name)

    with tempfile.TemporaryDirectory() as root:
        ok, _ = op_claim(root, "a", ["src/shared/SignStyle.luau"], "signs")
        expect("claim ok", ok)
        ok, lines = op_claim(root, "b", ["src/shared/SignStyle.luau"])
        expect("conflict on same file", not ok and "held by a" in lines[0])
        ok, _ = op_claim(root, "a", ["src/shared/SignStyle.luau"], "again")
        expect("same owner may reclaim", ok and len(load(root)) == 1)
        ok, _ = op_claim(root, "b", ["src/shared/Other.luau", "src/shared/SignStyle.luau"])
        expect("all or nothing", not ok and len(load(root)) == 1)
        ok, _ = op_claim(root, "b", ["src/shared/Other.luau", "docs\\x.md"])
        expect("unrelated paths ok, backslashes normalised", ok and len(load(root)) == 3)
        ok, _ = op_check(root, "a", ["src/shared/SignStyle.luau", "src/shared/NewFile.luau"])
        expect("check own and unclaimed", ok)
        ok, lines = op_check(root, "b", ["src/shared/SignStyle.luau"])
        expect("check conflict names holder", not ok and "held by a" in lines[0])
        ok, _ = op_check(root, "b", [str(Path(root) / "src" / "shared" / "SignStyle.luau")])
        expect("absolute paths are made relative", not ok)
        # directories and globs
        ok, _ = op_claim(root, "c", ["tests/specs"])
        expect("directory claim", ok)
        ok, _ = op_check(root, "a", ["tests/specs/foo.spec.luau"])
        expect("directory covers files under it", not ok)
        ok, _ = op_check(root, "c", ["tests/specs/foo.spec.luau"])
        expect("owner passes its own directory", ok)
        ok, _ = op_claim(root, "d", ["src/server/Sign*.luau"])
        expect("glob claim", ok)
        ok, _ = op_check(root, "a", ["src/server/SignPlate.luau"])
        expect("glob matches a file", not ok)
        ok, _ = op_check(root, "a", ["src/server/Venue.luau"])
        expect("glob does not match others", ok)
        ok, _ = op_claim(root, "e", ["src/server/SignPlate.luau"])
        expect("file under another's glob conflicts", not ok)
        ok, _ = op_claim(root, "e", ["tests"])
        expect("directory above another's claim conflicts", not ok)
        expect("who finds the holder", len(op_who(root, ["tests/specs/x.luau"], None)) == 1)
        expect("who skips own", op_who(root, ["tests/specs/x.luau"], "c") == [])
        scan = op_scan(root, "tests\\specs\\x.spec.luau:3: error in src/shared/SignStyle.luau(4:1)", "a")
        expect("scan finds claimed files in output", len(scan) == 1 and "specs" in scan[0])
        # release
        op_release(root, "b", ["src/shared/Other.luau"])
        expect("release one path", len(load(root)) == 4)
        op_release(root, "b")
        expect("release all of an owner", all(c["owner"] != "b" for c in load(root)))
        expect("status lists claims", len(op_status(root)) == 3)
        # stale claims count as free
        data = json.loads(store_path(root).read_text(encoding="utf-8"))
        for c in data["claims"]:
            if c["owner"] == "a":
                c["started"] = time.time() - (STALE_HOURS + 1) * 3600
        store_path(root).write_text(json.dumps(data), encoding="utf-8")
        ok, _ = op_check(root, "b", ["src/shared/SignStyle.luau"])
        expect("stale claim counts as free", ok)
        ok, _ = op_claim(root, "b", ["src/shared/SignStyle.luau"])
        expect("stale claim can be taken over", ok)
        for o in ("b", "c", "d"):
            op_release(root, o)
        expect("everything released", op_status(root) == ["no claims"])

    # concurrent writers: no lost updates
    with tempfile.TemporaryDirectory() as root:
        errors = []

        def worker(i):
            try:
                for j in range(5):
                    ok, _ = op_claim(root, f"w{i}", [f"dir{i}/file{j}.txt"])
                    if not ok:
                        errors.append((i, j))
            except Exception as e:
                errors.append(repr(e))

        threads = [threading.Thread(target=worker, args=(i,)) for i in range(8)]
        for t in threads:
            t.start()
        for t in threads:
            t.join()
        expect("concurrent writers raise no errors", not errors)
        expect("concurrent writers lose no claims", len(load(root)) == 40)
        expect("no temp or lock files left", sorted(p.name for p in Path(root).iterdir()) == [".agent-claims.json"])

    print("selftest FAILED: " + ", ".join(failures) if failures else "selftest passed")
    return 1 if failures else 0


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 2
    command, rest = argv[1], argv[2:]
    purpose, except_owner = "unspecified", None
    args = []
    i = 0
    while i < len(rest):
        if rest[i] == "--purpose" and i + 1 < len(rest):
            purpose = rest[i + 1]
            i += 2
        elif rest[i] == "--except" and i + 1 < len(rest):
            except_owner = rest[i + 1]
            i += 2
        else:
            args.append(rest[i])
            i += 1
    if command == "selftest":
        return selftest()
    if command == "status":
        print("\n".join(op_status(ROOT)))
        return 0
    if command == "who":
        print("\n".join(op_who(ROOT, args, except_owner or os.environ.get("AGENT_OWNER"))))
        return 0
    if command == "scan":
        print("\n".join(op_scan(ROOT, sys.stdin.read(), except_owner or os.environ.get("AGENT_OWNER"))))
        return 0
    if command in ("claim", "release", "check"):
        if not args:
            print("owner required")
            return 2
        owner, paths = args[0], args[1:]
        if command == "claim":
            if not paths:
                print("at least one path or glob required")
                return 2
            ok, lines = op_claim(ROOT, owner, paths, purpose)
            print("\n".join(lines))
            return 0 if ok else 1
        if command == "release":
            print("\n".join(op_release(ROOT, owner, paths)))
            return 0
        if not paths:
            print("at least one path required")
            return 2
        ok, lines = op_check(ROOT, owner, paths)
        print("\n".join(lines) if lines else "ok")
        return 0 if ok else 1
    print("unknown command")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
