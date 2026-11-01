"""Files venue exports that Studio POSTs into backups/, and serves them back.

Studio can't write files, but a plugin-context script (execute_luau, Edit
datamodel) can send HTTP to localhost. Run this in the background, then run
venue-backup.luau with execute_luau (see that file's header):

    python scripts/studio/backup-receiver.py            # port 34891, until stopped
    python scripts/studio/backup-receiver.py --once     # exit after one finished upload

    GET  /ping                 -> "ok"
    POST /venue?run=R&i=1&n=1  -> one part of an export; the last part writes
                                  backups/venue-<time>.json
    GET  /venue/latest         -> the newest backups/venue-*.json
    GET  /venue/<file name>    -> that backup
    GET  /script/<name>.luau   -> scripts/studio/<name>.luau (so Studio can load it)

Only listens on 127.0.0.1. Keeps the newest 10 venue-*.json (the same rule as
scripts/backup-place.sh). backups/ is git-ignored.
"""

import glob
import http.server
import json
import os
import re
import sys
import time
import urllib.parse

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BACKUPS = os.path.join(ROOT, "backups")
SCRIPTS = os.path.dirname(os.path.abspath(__file__))
PORT = 34891
KEEP = 10
ONCE = "--once" in sys.argv
MAX_BYTES = 200 * 1024 * 1024

pending = {}  # run id -> {index: bytes}


def newest():
    files = sorted(glob.glob(os.path.join(BACKUPS, "venue-*.json")), key=os.path.getmtime, reverse=True)
    return files[0] if files else None


class Handler(http.server.BaseHTTPRequestHandler):
    def _reply(self, code, data, kind="text/plain"):
        if isinstance(data, str):
            data = data.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        path = urllib.parse.urlparse(self.path).path
        if path == "/ping":
            self._reply(200, "ok")
        elif path.startswith("/script/"):
            name = os.path.basename(path)
            full = os.path.join(SCRIPTS, name)
            if name.endswith(".luau") and os.path.isfile(full):
                self._reply(200, open(full, "rb").read())
            else:
                self._reply(404, "no such script")
        elif path.startswith("/venue/"):
            name = os.path.basename(path)
            full = newest() if name == "latest" else os.path.join(BACKUPS, name)
            if full and re.fullmatch(r"venue-[0-9-]+\.json", os.path.basename(full)) and os.path.isfile(full):
                self._reply(200, open(full, "rb").read(), "application/json")
            else:
                self._reply(404, "no such backup")
        else:
            self._reply(404, "not found")

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path != "/venue":
            self._reply(404, "not found")
            return
        query = urllib.parse.parse_qs(parsed.query)
        try:
            run = query.get("run", ["single"])[0]
            i = int(query.get("i", ["1"])[0])
            n = int(query.get("n", ["1"])[0])
            assert re.fullmatch(r"[0-9a-z]+", run) and 1 <= i <= n <= 500
        except Exception:  # noqa: BLE001
            self._reply(400, "bad query")
            return
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0 or length > MAX_BYTES:
            self._reply(400, "bad length")
            return
        pending.setdefault(run, {})[i] = self.rfile.read(length)
        if len(pending[run]) < n:
            self._reply(200, "part %d of %d" % (i, n))
            return
        parts = pending.pop(run)
        body = b"".join(parts[k] for k in range(1, n + 1))
        try:
            data = json.loads(body.decode("utf-8"))
            assert data.get("format") == "venue-export-1" and data.get("count", 0) > 0
        except Exception as e:  # noqa: BLE001
            self._reply(400, "not a venue export: %s" % e)
            return
        os.makedirs(BACKUPS, exist_ok=True)
        path = os.path.join(BACKUPS, "venue-%s.json" % time.strftime("%Y-%m-%d-%H%M%S"))
        with open(path, "wb") as f:
            f.write(body)
        olds = sorted(glob.glob(os.path.join(BACKUPS, "venue-*.json")), key=os.path.getmtime, reverse=True)[KEEP:]
        for old in olds:
            os.remove(old)
        print("saved %s (%d bytes, %d instances)" % (path, len(body), data["count"]), flush=True)
        self._reply(200, "saved %s" % os.path.basename(path))
        if ONCE:
            self.server.should_stop = True

    def log_message(self, *args):
        pass


def main():
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler, bind_and_activate=False)
    server.allow_reuse_address = False  # a second copy must fail, not share the port
    server.server_bind()
    server.server_activate()
    server.should_stop = False
    print("listening on 127.0.0.1:%d" % PORT, flush=True)
    while not server.should_stop:
        server.handle_request()


if __name__ == "__main__":
    main()
