"""Pushes changed scripts into an open Studio place without Rojo.

For when `rojo serve` is down (Studio restarted and nobody has clicked Connect).
It serves the changed src/ files from localhost and prints a Luau snippet. Run
the snippet with execute_luau (datamodel_type "Edit"); it downloads each file
with HttpService and sets the script's Source. Studio must allow HTTP requests
from plugins (it did in sprint 2).

  python scripts/studio/push-scripts.py              files changed since HEAD
  python scripts/studio/push-scripts.py src/client/UI.luau src/shared/Config.luau
  python scripts/studio/push-scripts.py --seconds 120  how long to keep serving

Afterwards run the sync check (README.md) to confirm 0 scripts differ, and tell
Daniel to restart `rojo serve` and click Connect when he is back.
"""

import functools
import http.server
import os
import re
import subprocess
import sys
import tempfile
import threading
import time

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PORT = 8765
PARENTS = {
    "shared": "game.ReplicatedStorage.Shared",
    "server": "game.ServerScriptService.Server",
    "client": "game.StarterPlayer.StarterPlayerScripts.Client",
}


def changed_files():
    out = subprocess.check_output(["git", "diff", "--name-only", "HEAD", "--", "src"], cwd=ROOT).decode()
    untracked = subprocess.check_output(["git", "ls-files", "--others", "--exclude-standard", "src"], cwd=ROOT).decode()
    return [f for f in (out + untracked).split() if f.endswith(".luau")]


def instance_path(rel):
    parts = rel.replace("\\", "/").split("/")  # src/<root>/<...>/<Name>.luau
    root, rest = parts[1], parts[2:]
    rest[-1] = re.sub(r"\.(server|client)\.luau$|\.luau$", "", rest[-1])
    return PARENTS[root], rest


def main():
    args = sys.argv[1:]
    seconds = 300
    if "--seconds" in args:
        i = args.index("--seconds")
        seconds = int(args[i + 1])
        del args[i : i + 2]
    files = args or changed_files()
    if not files:
        sys.exit("No changed src/*.luau files.")
    tmp = tempfile.mkdtemp(prefix="studio-push-")
    jobs = []
    for n, rel in enumerate(files):
        data = open(os.path.join(ROOT, rel), "rb").read().replace(b"\r\n", b"\n")
        name = "f%d.txt" % n
        open(os.path.join(tmp, name), "wb").write(data)
        parent, rest = instance_path(rel)
        jobs.append((name, parent, rest))
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=tmp)
    handler.log_message = lambda *a, **k: None
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()

    lines = ['local HttpService = game:GetService("HttpService")', "local out = {}", "local function find(root, path)", "\tfor _, n in path do root = root:FindFirstChild(n) if not root then return nil end end", "\treturn root", "end"]
    for name, parent, rest in jobs:
        lines.append(
            'do local inst = find(%s, {%s}) if inst then local ok, body = pcall(function() return HttpService:GetAsync("http://127.0.0.1:%d/%s") end) if ok then inst.Source = body out[#out + 1] = "%s ok " .. #body else out[#out + 1] = "%s ERR " .. tostring(body) end else out[#out + 1] = "%s missing" end end'
            % (parent, ", ".join('"%s"' % p for p in rest), PORT, name, "/".join(rest), "/".join(rest), "/".join(rest))
        )
    lines.append('return table.concat(out, "; ")')
    print("Run this with execute_luau (datamodel_type Edit). Serving on 127.0.0.1:%d for %d s.\n" % (PORT, seconds))
    print("\n".join(lines))
    sys.stdout.flush()
    time.sleep(seconds)


if __name__ == "__main__":
    main()
