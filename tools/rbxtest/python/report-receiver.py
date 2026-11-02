"""rbxtest receiver: the localhost server a Studio run talks to.

Studio can't write files and its scripts can't call the MCP, but a script run through execute_luau
can send HTTP to 127.0.0.1. Start this once, in the background, before a rehearsal:

    python tools/rbxtest/python/report-receiver.py            # port 34891, until stopped
    python tools/rbxtest/python/report-receiver.py --once     # exit after one finished venue upload

Routes (GET unless noted):

    /ping                           "ok"
    /kit/<name>.luau                tools/rbxtest/studio/<name>.luau   (Studio loads the kit with loadstring)
    /adapter/<name>.luau|.json      tests/adapters/<name>              (the game's rehearsal, contract, budgets)
    /src/<path under src/>          a script as it is on disk (to put one right in Studio after a stale sync)
    /sync                           JSON {script name: "hash:length"} for the repo's scripts, in the same
                                    hash as scripts/studio/studio-hashes.luau, so Studio can compare itself
    /script/<name>.luau             scripts/studio/<name>.luau         (older helpers such as venue-backup)
    POST /report?run=R&part=P       one phase's JSON -> reports/<date>/<R>/<P>.json
    /report/summary?run=R           merges the run's parts into reports/<date>/<R>/report.json and
                                    returns the Markdown table
    /venue/latest, /venue/<file>    the venue backups (see scripts/studio/README.md)
    POST /venue?run=R&i=1&n=1       one part of a venue export; the last part writes backups/venue-<time>.json

Only listens on 127.0.0.1. reports/ and backups/ are git-ignored (reports/ keeps a .gitkeep).
The pure helpers (merge_parts, render_table, safe_name, repo_hashes) are imported by the tests.
"""

import glob
import http.server
import json
import os
import re
import sys
import time
import urllib.parse

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
KIT_STUDIO = os.path.join(ROOT, "tools", "rbxtest", "studio")
ADAPTERS = os.path.join(ROOT, "tests", "adapters")
SCRIPTS = os.path.join(ROOT, "scripts", "studio")
REPORTS = os.path.join(ROOT, "reports")
BACKUPS = os.path.join(ROOT, "backups")
# Script roots hashed by /sync: name used by the Studio side -> folder under the repo.
SYNC_ROOTS = {"shared": "src/shared", "server": "src/server", "client": "src/client"}
PORT = 34891
KEEP = 10
MAX_BYTES = 200 * 1024 * 1024
NAME = re.compile(r"[A-Za-z0-9][A-Za-z0-9_.-]{0,80}")

pending = {}  # venue run id -> {index: bytes}


def safe_name(value):
    """A file or run name that is safe to use as a path part, or None."""
    return value if isinstance(value, str) and NAME.fullmatch(value) else None


def repo_hash(data):
    """The hash scripts/studio/studio-hashes.luau computes: LF text, h*31+byte mod 2147483629, ':' length."""
    data = data.replace(b"\r\n", b"\n")
    h = 0
    for b in data:
        h = (h * 31 + b) % 2147483629
    return "%d:%d" % (h, len(data))


def repo_hashes(root=ROOT, roots=None):
    out = {}
    for name, folder in (roots or SYNC_ROOTS).items():
        base = os.path.join(root, folder)
        for dirpath, _dirs, files in os.walk(base):
            for f in files:
                if not f.endswith(".luau"):
                    continue
                full = os.path.join(dirpath, f)
                rel = os.path.relpath(full, base).replace("\\", "/")
                script = re.sub(r"\.(server|client)\.luau$|\.luau$", "", rel)
                with open(full, "rb") as handle:
                    out[name + "/" + script] = repo_hash(handle.read())
    return out


def merge_parts(parts):
    """Merges the per-phase JSON documents of one run into a single report.

    Each part is {"phase", "datamodel", "startedAt", "finishedAt", "seconds", "results": [{id, ok, detail, numbers}]}.
    Returns {"results", "summary": {total, passed, failed, failedIds, ok, seconds, wallSeconds}, "phases"}.
    """
    parts = sorted(parts, key=lambda p: (p.get("startedAt", 0), p.get("phase", "")))
    results = []
    phases = []
    seconds = 0.0
    for part in parts:
        phases.append({"phase": part.get("phase"), "datamodel": part.get("datamodel"), "seconds": part.get("seconds", 0)})
        seconds += float(part.get("seconds", 0) or 0)
        for r in part.get("results", []):
            row = dict(r)
            row["phase"] = part.get("phase")
            results.append(row)
    failed = [r["id"] for r in results if not r.get("ok")]
    starts = [p["startedAt"] for p in parts if "startedAt" in p]
    ends = [p["finishedAt"] for p in parts if "finishedAt" in p]
    return {
        "format": "rbxtest-report-1",
        "results": results,
        "phases": phases,
        "summary": {
            "total": len(results),
            "passed": len(results) - len(failed),
            "failed": len(failed),
            "failedIds": failed,
            "ok": len(results) > 0 and not failed,
            "seconds": round(seconds, 1),
            "wallSeconds": (max(ends) - min(starts)) if starts and ends else None,
        },
    }


def render_table(report):
    s = report["summary"]
    lines = [
        "%s: %d checks, %d passed, %d failed, %s s in the phases%s"
        % (
            "PASS" if s["ok"] else "FAIL",
            s["total"],
            s["passed"],
            s["failed"],
            s["seconds"],
            "" if s.get("wallSeconds") is None else ", %s s wall clock" % s["wallSeconds"],
        ),
        "",
        "| Id | Result | Detail | Numbers |",
        "|---|---|---|---|",
    ]
    for r in report["results"]:
        numbers = ", ".join("%s=%s" % (k, v) for k, v in sorted((r.get("numbers") or {}).items()))
        detail = str(r.get("detail", "")).replace("|", "/").replace("\n", " ")
        lines.append("| %s | %s | %s | %s |" % (r.get("id"), "pass" if r.get("ok") else "FAIL", detail, numbers))
    return "\n".join(lines) + "\n"


def run_dir(run):
    return os.path.join(REPORTS, run[:10], run)


def newest():
    files = sorted(glob.glob(os.path.join(BACKUPS, "venue-*.json")), key=os.path.getmtime, reverse=True)
    return files[0] if files else None


def read_bytes(path):
    with open(path, "rb") as handle:
        return handle.read()


class Handler(http.server.BaseHTTPRequestHandler):
    def _reply(self, code, data, kind="text/plain; charset=utf-8"):
        if isinstance(data, str):
            data = data.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", kind)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _file(self, folder, name, suffixes):
        full = os.path.join(folder, name)
        if safe_name(name) and name.endswith(suffixes) and os.path.isfile(full):
            self._reply(200, read_bytes(full))
        else:
            self._reply(404, "no such file")

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        path = parsed.path
        query = urllib.parse.parse_qs(parsed.query)
        if path == "/ping":
            self._reply(200, "ok")
        elif path.startswith("/kit/"):
            self._file(KIT_STUDIO, os.path.basename(path), (".luau",))
        elif path.startswith("/adapter/"):
            self._file(ADAPTERS, os.path.basename(path), (".luau", ".json"))
        elif path.startswith("/script/"):
            self._file(SCRIPTS, os.path.basename(path), (".luau",))
        elif path.startswith("/src/"):
            rel = os.path.normpath(urllib.parse.unquote(path[len("/src/") :]))
            full = os.path.join(ROOT, "src", rel)
            inside = os.path.abspath(full).startswith(os.path.join(ROOT, "src") + os.sep)
            if inside and full.endswith(".luau") and os.path.isfile(full):
                self._reply(200, read_bytes(full))
            else:
                self._reply(404, "no such script")
        elif path == "/sync":
            self._reply(200, json.dumps(repo_hashes()), "application/json")
        elif path == "/report/summary":
            run = safe_name(query.get("run", [""])[0])
            folder = run_dir(run) if run else None
            if not folder or not os.path.isdir(folder):
                self._reply(404, "no such run")
                return
            parts = []
            for f in sorted(glob.glob(os.path.join(folder, "*.json"))):
                if os.path.basename(f) != "report.json":
                    with open(f, encoding="utf-8") as handle:
                        parts.append(json.load(handle))
            report = merge_parts(parts)
            report["run"] = run
            with open(os.path.join(folder, "report.json"), "w", encoding="utf-8") as handle:
                json.dump(report, handle, indent=1)
            self._reply(200, render_table(report))
        elif path.startswith("/venue/"):
            name = os.path.basename(path)
            full = newest() if name == "latest" else os.path.join(BACKUPS, name)
            if full and re.fullmatch(r"venue-[0-9-]+\.json", os.path.basename(full)) and os.path.isfile(full):
                self._reply(200, read_bytes(full), "application/json")
            else:
                self._reply(404, "no such backup")
        else:
            self._reply(404, "not found")

    def _body(self):
        length = int(self.headers.get("Content-Length", "0"))
        if length <= 0 or length > MAX_BYTES:
            self._reply(400, "bad length")
            return None
        return self.rfile.read(length)

    def do_POST(self):
        parsed = urllib.parse.urlparse(self.path)
        query = urllib.parse.parse_qs(parsed.query)
        if parsed.path == "/report":
            run = safe_name(query.get("run", [""])[0])
            part = safe_name(query.get("part", ["report"])[0])
            body = self._body()
            if not run or not part or body is None:
                if body is not None:
                    self._reply(400, "bad query")
                return
            try:
                json.loads(body.decode("utf-8"))
            except ValueError as e:
                self._reply(400, "not JSON: %s" % e)
                return
            folder = run_dir(run)
            os.makedirs(folder, exist_ok=True)
            target = os.path.join(folder, part + ".json")
            with open(target, "wb") as handle:
                handle.write(body)
            print("saved %s (%d bytes)" % (os.path.relpath(target, ROOT), len(body)), flush=True)
            self._reply(200, "saved %s" % os.path.relpath(target, ROOT).replace("\\", "/"))
            return
        if parsed.path != "/venue":
            self._reply(404, "not found")
            return
        try:
            run = query.get("run", ["single"])[0]
            i = int(query.get("i", ["1"])[0])
            n = int(query.get("n", ["1"])[0])
            assert re.fullmatch(r"[0-9a-z]+", run) and 1 <= i <= n <= 500
        except Exception:  # noqa: BLE001
            self._reply(400, "bad query")
            return
        body = self._body()
        if body is None:
            return
        pending.setdefault(run, {})[i] = body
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
        if "--once" in sys.argv:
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
