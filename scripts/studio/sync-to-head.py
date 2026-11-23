"""Brings the open Studio place's scripts to git HEAD when Rojo is not running (a verifier's first Studio step).

    python scripts/studio/sync-to-head.py <hashes-or-compare-output.txt>            plan only (dry run, the default)
    python scripts/studio/sync-to-head.py <file> --apply                            plan, check the receiver, print the Luau push snippet
    python scripts/studio/sync-to-head.py <file> --max 20 --port 34891 --root .
    python scripts/studio/sync-to-head.py selftest                                   offline checks (a temp git repo and a local fake receiver)

<file> is either the output of scripts/studio/studio-hashes.luau (preferred: it also finds scripts that exist
only in Studio) or the printed output of scripts/studio/compare-hashes.py.

What it does: lists the scripts whose Studio hash differs from git HEAD. With --apply it asks the running
backup receiver (python scripts/studio/backup-receiver.py) for each one on its /src/<path> route, checks the
bytes equal git HEAD's, and prints a Luau snippet. The verifier runs that snippet with execute_luau
(datamodel_type "Edit"); it downloads each script from the receiver, checks the hash again and only then assigns
Source. This script never talks to Studio and never writes anything: Studio is the one that pulls.

It REFUSES (exit 2, says why; the PO decides) when:
  - a script exists only in Studio, or only in git HEAD (a new script needs a Rojo sync, not a Source assignment);
  - a path is not under shared/, server/ or client/ (a venue or part line, not a script);
  - more than --max (default 12) scripts differ;
  - a differing file's working copy is not HEAD (the receiver serves the working tree, so it would push another
    agent's half-done edit): wait for that commit.
Exit 0 means the plan is fine (or nothing differs), 1 an operational failure (git, receiver not reachable or
serving other bytes), 2 a refusal, 64 a usage error.

After the snippet: re-run studio-hashes.luau and compare-hashes.py; expect "0 differ". Pushing scripts never
replaces the publish; the place stays unpublished until Daniel does it.
"""

import argparse
import http.server
import importlib.util
import os
import re
import subprocess
import sys
import tempfile
import threading
import urllib.parse
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
ROOTS = ("shared", "server", "client")
DEFAULT_MAX = 12
DEFAULT_PORT = 34891
HASH_RE = re.compile(r"^\d+:\d+$")
TUPLE_RE = re.compile(r"^\(\s*'([^']+)'\s*,\s*(None|'[^']*')\s*,\s*'([^']*)'\s*\)$")


def _load_compare():
    spec = importlib.util.spec_from_file_location("compare_hashes", os.path.join(os.path.dirname(os.path.abspath(__file__)), "compare-hashes.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def hash_bytes(data):
    """The same hash studio-hashes.luau and compare-hashes.py make (line endings do not count)."""
    h = 0
    data = data.replace(b"\r\n", b"\n")
    for b in data:
        h = (h * 31 + b) % 2147483629
    return "%d:%d" % (h, len(data))


def script_name(rel):
    """src/<root>/<...>.luau (relative to src) -> the name studio-hashes.luau prints."""
    return re.sub(r"\.(server|client)\.luau$|\.luau$", "", rel.replace("\\", "/"))


def parse_input(text):
    """Returns (kind, studio) where kind is 'hashes' or 'compare' and studio maps name -> hash or None."""
    studio = {}
    kind = "hashes"
    for raw in text.splitlines():
        line = raw.strip()
        match = TUPLE_RE.match(line)
        if match:
            kind = "compare"
            studio[match.group(1)] = None if match.group(2) == "None" else match.group(2).strip("'")
        elif re.fullmatch(r"\d+ differ", line):
            kind = "compare"
        elif " " in line:
            name, value = line.rsplit(" ", 1)
            if HASH_RE.match(value):
                studio[name] = value
    return kind, studio


def git(root, *args, data=None):
    return subprocess.run(["git", *args], cwd=root, input=data, capture_output=True, check=True).stdout


def head_scripts(root):
    """{script name: (repo-relative path, hash of git HEAD's bytes)} for every .luau under src/{shared,server,client}."""
    # -z: NUL-separated and unquoted, so a path with a space (or a non-ASCII name) stays one path.
    paths = git(root, "ls-tree", "-r", "-z", "--name-only", "HEAD", "--", "src").decode("utf-8").split("\0")
    paths = [p for p in paths if p.endswith(".luau") and p.split("/")[1:2] and p.split("/")[1] in ROOTS]
    request = "".join("HEAD:%s\n" % p for p in paths).encode()
    out = git(root, "cat-file", "--batch", data=request)
    result = {}
    pos = 0
    for p in paths:
        end = out.index(b"\n", pos)
        header = out[pos:end].split()
        size = int(header[2])
        blob = out[end + 1 : end + 1 + size]
        pos = end + 1 + size + 1
        result[script_name(p[len("src/") :])] = (p, hash_bytes(blob))
    return result


def disk_hash(root, rel):
    try:
        with open(os.path.join(root, rel), "rb") as handle:
            return hash_bytes(handle.read())
    except OSError:
        return None


def make_plan(kind, studio, head, disk, max_n=DEFAULT_MAX):
    """Pure decision. head: name -> (path, hash); disk: path -> hash of the working copy (or None).
    Returns (refusals, pushes) where pushes is a sorted list of (name, path, head hash)."""
    refusals = []
    pushes = []
    for name in sorted(studio):
        root = name.split("/", 1)[0]
        if root not in ROOTS:
            refusals.append("%s is not under shared/, server/ or client/ (a venue or part line, not a script): the PO handles it" % name)
            continue
        if name not in head:
            refusals.append("%s exists only in Studio (no such script in git HEAD): the PO decides whether it is deleted or kept" % name)
            continue
        if studio[name] is None:
            refusals.append("%s is missing in Studio (a new script needs a Rojo sync or the PO, not a Source assignment)" % name)
            continue
        if studio[name] != head[name][1]:
            pushes.append((name, head[name][0], head[name][1]))
    if kind == "hashes":
        for name in sorted(head):
            if name not in studio:
                refusals.append("%s is in git HEAD but missing in Studio (a new script needs a Rojo sync or the PO)" % name)
    for name, path, expected in pushes:
        if disk.get(path) != expected:
            refusals.append("%s: the working copy of %s is not git HEAD (another agent is editing it); the receiver serves the working tree, so wait for their commit" % (name, path))
    if len(pushes) > max_n:
        refusals.append("%d scripts differ, more than the maximum of %d: the PO decides (Rojo accept or a deliberate push)" % (len(pushes), max_n))
    return refusals, pushes


def fetch(port, path):
    url = "http://127.0.0.1:%d%s" % (port, path)
    with urllib.request.urlopen(url, timeout=10) as reply:
        return reply.read()


def check_receiver(port, pushes):
    """Returns a list of problems; empty when the receiver is up and serves HEAD's bytes for every push."""
    problems = []
    try:
        if fetch(port, "/ping") != b"ok":
            return ["the receiver on port %d answered /ping with something else; start it: python scripts/studio/backup-receiver.py" % port]
    except OSError as e:
        return ["the receiver is not reachable on 127.0.0.1:%d (%s); start it in the background: python scripts/studio/backup-receiver.py" % (port, e)]
    for name, path, expected in pushes:
        try:
            got = hash_bytes(fetch(port, "/src/" + urllib.parse.quote(path[len("src/") :])))
        except OSError as e:
            problems.append("%s: GET /src/ failed (%s)" % (name, e))
            continue
        if got != expected:
            problems.append("%s: the receiver serves %s, git HEAD is %s (an old receiver process, or the file changed): restart the receiver" % (name, got, expected))
    return problems


def luau_snippet(port, pushes):
    lines = [
        'local HttpService = game:GetService("HttpService")',
        "local roots = { shared = game.ReplicatedStorage.Shared, server = game.ServerScriptService.Server, client = game.StarterPlayer.StarterPlayerScripts.Client }",
        "local function hash(src)",
        '\tsrc = src:gsub("\\r\\n", "\\n")',
        "\tlocal h = 0",
        "\tfor i = 1, #src do h = (h * 31 + string.byte(src, i)) % 2147483629 end",
        '\treturn h .. ":" .. #src',
        "end",
        "local jobs = {",
    ]
    for name, path, expected in pushes:
        lines.append('\t{ "%s", "%s", "%s" },' % (name, urllib.parse.quote(path[len("src/") :]), expected))
    lines += [
        "}",
        "local out = {}",
        "for _, job in jobs do",
        '\tlocal parts = string.split(job[1], "/")',
        "\tlocal inst = roots[parts[1]]",
        "\tfor i = 2, #parts do inst = inst and inst:FindFirstChild(parts[i]) end",
        '\tif not (inst and inst:IsA("LuaSourceContainer")) then',
        '\t\tout[#out + 1] = job[1] .. " MISSING (not touched)"',
        "\telse",
        '\t\tlocal ok, body = pcall(function() return HttpService:GetAsync("http://127.0.0.1:%d/src/" .. job[2]) end)' % port,
        "\t\tif not ok then",
        '\t\t\tout[#out + 1] = job[1] .. " GET FAILED " .. tostring(body)',
        '\t\telseif hash(body) ~= job[3] then',
        '\t\t\tout[#out + 1] = job[1] .. " HASH MISMATCH (not assigned) got " .. hash(body)',
        "\t\telse",
        '\t\t\tinst.Source = (body:gsub("\\r\\n", "\\n"))',
        '\t\t\tout[#out + 1] = job[1] .. " ok " .. job[3]',
        "\t\tend",
        "\tend",
        "end",
        'return table.concat(out, "\\n")',
    ]
    return "\n".join(lines)


def after_commands(n):
    return [
        "execute_luau (Edit): scripts/studio/studio-hashes.luau   > save the output to a file, e.g. <notes>/hashes-after.txt",
        "python scripts/studio/compare-hashes.py <notes>/hashes-after.txt     (expect: 0 differ)",
        "python scripts/studio/sync-to-head.py <notes>/hashes-after.txt        (expect: 0 differ, nothing to push)",
    ]


def report_sentence(pushes):
    names = ", ".join(name for name, _, _ in pushes)
    return "Studio was brought to HEAD by a script push of %d script%s: %s (Rojo not running; nothing but Source was assigned; re-check: 0 differ). The place is not saved or published." % (
        len(pushes),
        "" if len(pushes) == 1 else "s",
        names,
    )


def run(text, root, apply, max_n, port, out, head=None):
    """The whole command on already-read input; writes to out(line); returns the exit code."""
    kind, studio = parse_input(text)
    if not studio:
        out("No script lines found in the input (expected studio-hashes.luau output or compare-hashes.py output).")
        return 64
    head = head if head is not None else head_scripts(root)
    disk = {path: disk_hash(root, path) for path, _ in head.values()}
    refusals, pushes = make_plan(kind, studio, head, disk, max_n)
    sha = git(root, "rev-parse", "--short", "HEAD").decode().strip()
    if refusals:
        out("REFUSED (exit 2), the PO decides. git HEAD %s." % sha)
        for r in refusals:
            out("  - " + r)
        return 2
    if kind == "compare":
        out("Note: compare-hashes output cannot show scripts that exist only in Studio; pass the raw studio-hashes.luau output to check that too.")
    if not pushes:
        out("0 differ from git HEAD %s: nothing to push." % sha)
        return 0
    out("%d script%s from git HEAD %s:" % (len(pushes), " differs" if len(pushes) == 1 else "s differ", sha))
    for name, path, expected in pushes:
        out("  %s  (%s)  Studio %s -> HEAD %s" % (name, path, studio[name], expected))
    if not apply:
        out("DRY RUN (nothing fetched, nothing printed to run). Add --apply to check the receiver and print the Luau snippet.")
    else:
        problems = check_receiver(port, pushes)
        if problems:
            out("RECEIVER CHECK FAILED (exit 1):")
            for p in problems:
                out("  - " + p)
            return 1
        out("Receiver on port %d serves git HEAD's bytes for all %d. Run this with execute_luau (datamodel_type Edit):" % (port, len(pushes)))
        out("")
        out(luau_snippet(port, pushes))
        out("")
        out("Every line must end ok; a MISSING / MISMATCH / FAILED line means stop and tell the PO.")
    out("Then re-check:")
    for c in after_commands(len(pushes)):
        out("  " + c)
    out("Put this in the report once the re-check says 0 differ:")
    out("  " + report_sentence(pushes))
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(prog="sync-to-head.py", description="Bring Studio's scripts to git HEAD through the receiver's /src route.")
    parser.add_argument("input", help="studio-hashes.luau output or compare-hashes.py output (a file), or 'selftest'")
    parser.add_argument("--apply", action="store_true", help="check the receiver and print the Luau push snippet (default is a dry run)")
    parser.add_argument("--dry-run", action="store_true", help="plan only (the default; accepted for clarity)")
    parser.add_argument("--max", type=int, default=DEFAULT_MAX, help="refuse when more scripts than this differ (default %d)" % DEFAULT_MAX)
    parser.add_argument("--port", type=int, default=DEFAULT_PORT, help="the receiver's port (default %d)" % DEFAULT_PORT)
    parser.add_argument("--root", default=ROOT, help="the repo (default: this one)")
    parser.error = lambda message: (sys.stderr.write("usage error: %s\n" % message), sys.exit(64))
    args = parser.parse_args(argv)
    if args.input == "selftest":
        return selftest()
    if args.apply and args.dry_run:
        sys.stderr.write("usage error: --apply and --dry-run together\n")
        return 64
    try:
        with open(args.input, encoding="utf-8") as handle:
            text = handle.read()
    except OSError as e:
        sys.stderr.write("cannot read %s: %s\n" % (args.input, e))
        return 64
    try:
        return run(text, os.path.abspath(args.root), args.apply, args.max, args.port, print)
    except subprocess.CalledProcessError as e:
        sys.stderr.write("git failed: %s\n" % (e.stderr or b"").decode(errors="replace"))
        return 1


# ---------------------------------------------------------------------------------------------
# Selftest: a temp git repo, a tiny local receiver that serves its working tree like /src/ does.


def selftest():
    failures = []

    def check(label, ok):
        if not ok:
            failures.append(label)

    # the hash matches the one compare-hashes.py makes
    compare = _load_compare()
    sample = tempfile.mkdtemp(prefix="sync-to-head-hash-")
    sample_file = os.path.join(sample, "a.luau")
    with open(sample_file, "wb") as handle:
        handle.write(b"local a = 1\r\nreturn a\r\n")
    check("hash equals compare-hashes.repo_hash", hash_bytes(b"local a = 1\r\nreturn a\r\n") == compare.repo_hash(sample_file))
    check("script_name strips .server/.client/.luau", script_name("server/Main.server.luau") == "server/Main" and script_name("client/Games/X.luau") == "client/Games/X")

    # input parsing
    kind, studio = parse_input("shared/A 11:2\nnoise line\n7 differ\n")
    check("parse: a plain count line makes it compare output", kind == "compare" and studio == {"shared/A": "11:2"})
    kind, studio = parse_input("('client/B', None, '5:5')\n('shared/A', '1:1', '2:2')\n2 differ\n")
    check("parse: compare tuples", kind == "compare" and studio == {"client/B": None, "shared/A": "1:1"})
    kind, studio = parse_input("shared/A 11:2\nserver/B 3:4\n")
    check("parse: raw hashes", kind == "hashes" and len(studio) == 2)

    # a temp git repo
    repo = tempfile.mkdtemp(prefix="sync-to-head-repo-")
    files = {
        "src/shared/A.luau": b"return 1\r\n",
        "src/server/B.luau": b"return 2\r\n",
        "src/server/Main.server.luau": b"print(1)\r\n",
        "src/client/Games/C.luau": b"return 3\r\n",
        "src/shared/Odd Name.luau": b"return 4\r\n",
    }
    for rel, data in files.items():
        full = os.path.join(repo, rel)
        os.makedirs(os.path.dirname(full), exist_ok=True)
        with open(full, "wb") as handle:
            handle.write(data)
    env = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t", GIT_COMMITTER_EMAIL="t@t")
    for cmd in (["init", "-q"], ["add", "."], ["-c", "core.autocrlf=false", "commit", "-q", "-m", "x"]):
        subprocess.run(["git", *cmd], cwd=repo, env=env, check=True, capture_output=True)
    head = head_scripts(repo)
    check(
        "head_scripts finds 5 scripts with the studio names (one path has a space)",
        sorted(head) == ["client/Games/C", "server/B", "server/Main", "shared/A", "shared/Odd Name"] and head["shared/Odd Name"][0] == "src/shared/Odd Name.luau",
    )

    def hashes(overrides=None, drop=(), extra=None):
        table = {name: value[1] for name, value in head.items()}
        table.update(overrides or {})
        for name in drop:
            table.pop(name, None)
        table.update(extra or {})
        return "\n".join("%s %s" % (n, v) for n, v in table.items()) + "\n"

    def go(text, apply=False, max_n=12, port=1):
        lines = []
        code = run(text, repo, apply, max_n, port, lines.append, head)
        return code, "\n".join(lines)

    code, out = go(hashes())
    check("all equal: exit 0, nothing to push", code == 0 and "0 differ" in out)

    code, out = go(hashes({"shared/A": "1:1", "server/B": "2:2"}))
    check("two differ: dry run exit 0 lists them, prints no snippet", code == 0 and "2 scripts differ" in out and "DRY RUN" in out and "local jobs" not in out)
    check("dry run prints the re-check commands and the report sentence", "compare-hashes.py" in out and "Studio was brought to HEAD by a script push of 2 scripts: server/B, shared/A" in out)

    code, out = go(hashes(extra={"server/Gone": "1:1"}))
    check("a script only in Studio: refused 2", code == 2 and "server/Gone exists only in Studio" in out)

    code, out = go(hashes(drop=["server/B"]))
    check("a script missing in Studio: refused 2", code == 2 and "server/B is in git HEAD but missing in Studio" in out)

    code, out = go(hashes(extra={"Workspace/Venue/Arcade/Wall": "1:1"}))
    check("a venue or part line: refused 2", code == 2 and "not under shared/" in out)

    code, out = go(hashes({"shared/A": "1:1", "server/B": "2:2", "server/Main": "3:3"}), max_n=2)
    check("more than the maximum: refused 2", code == 2 and "3 scripts differ, more than the maximum of 2" in out)

    kind_text = "('shared/A', '1:1', '9:9')\n1 differ\n"
    code, out = go(kind_text)
    check("compare output also plans", code == 0 and "1 script differs" in out and "cannot show scripts that exist only in Studio" in out)
    code, out = go("")
    check("empty input is a usage error", code == 64)

    # a dirty working copy is refused
    with open(os.path.join(repo, "src/shared/A.luau"), "wb") as handle:
        handle.write(b"return 'someone is editing'\r\n")
    code, out = go(hashes({"shared/A": "1:1"}))
    check("dirty working copy: refused 2", code == 2 and "working copy of src/shared/A.luau is not git HEAD" in out)
    code, out = go(hashes())
    check("dirty working copy but Studio already equals HEAD: fine", code == 0 and "0 differ" in out)
    with open(os.path.join(repo, "src/shared/A.luau"), "wb") as handle:
        handle.write(files["src/shared/A.luau"])

    # a local receiver, like the /src/ route
    class Handler(http.server.BaseHTTPRequestHandler):
        def do_GET(self):
            path = urllib.parse.urlparse(self.path).path
            body, status = b"not found", 404
            if path == "/ping":
                body, status = b"ok", 200
            elif path.startswith("/src/"):
                full = os.path.join(repo, "src", urllib.parse.unquote(path[5:]))
                if os.path.isfile(full):
                    with open(full, "rb") as handle:
                        body, status = handle.read(), 200
            self.send_response(status)
            self.send_header("Content-Length", str(len(body)))
            self.end_headers()
            self.wfile.write(body)

        def log_message(self, *args):
            pass

    server = http.server.ThreadingHTTPServer(("127.0.0.1", 0), Handler)
    port = server.server_address[1]
    threading.Thread(target=server.serve_forever, daemon=True).start()
    try:
        code, out = go(hashes({"shared/A": "1:1", "client/Games/C": "2:2"}), apply=True, port=port)
        check("--apply with a good receiver: exit 0 and a snippet", code == 0 and "local jobs" in out and head["shared/A"][1] in out and "Games/C.luau" in out)
        check("the snippet checks the hash before it assigns", out.index("HASH MISMATCH") < out.index("inst.Source"))
        with open(os.path.join(repo, "src/shared/A.luau"), "wb") as handle:
            handle.write(b"return 'edited after the plan'\r\n")
        code, out = go(hashes({"shared/A": "1:1"}), apply=True, port=port)
        check("a working copy edited meanwhile is refused", code == 2)
        with open(os.path.join(repo, "src/shared/A.luau"), "wb") as handle:
            handle.write(files["src/shared/A.luau"])
    finally:
        server.shutdown()
    real_fetch = globals()["fetch"]

    def refused(*_args):
        raise ConnectionRefusedError("refused")

    globals()["fetch"] = refused  # a real refused connection takes 2 s on Windows
    try:
        code, out = go(hashes({"shared/A": "1:1"}), apply=True, port=port)
    finally:
        globals()["fetch"] = real_fetch
    check("--apply with the receiver down: exit 1 and says how to start it", code == 1 and "backup-receiver.py" in out)

    print("selftest FAILED: " + ", ".join(failures) if failures else "selftest passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
