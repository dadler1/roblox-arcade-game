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
    /rig/<name>.luau                scripts/rig/<name>.luau            (the rig's Studio snippets, e.g. sync-check)
    /motion/finish?run=R&beat=B&t0=&seconds=&frames=&firstId=&lastId=
                                    copies a motion recording's frames from Studio's capture folder to
                                    reports/<date>/<R>/motion/<B>/ (numbers from scripts/studio/motion.luau)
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
RIG = os.path.join(ROOT, "scripts", "rig")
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
    A row id filed twice keeps the newest row (a retried phase), so a later pass replaces an earlier "call again" FAIL.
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
            # A phase called again ("call tournament_wait again", a mog_beats retry) files the same row id again: the latest
            # call's row replaces the earlier one, in the earlier one's place.
            for i, old in enumerate(results):
                if old.get("id") == row.get("id"):
                    results[i] = row
                    break
            else:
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
    # The phases that filed a part: the adapter's finish phase reads this line to find the phases a stretch never filed.
    names = []
    for p in report.get("phases", []):
        if p.get("phase") not in names:
            names.append(p.get("phase"))
    lines.append("")
    lines.append("Phases filed: %s" % ", ".join(str(n) for n in names))
    return "\n".join(lines) + "\n"


def run_dir(run):
    return os.path.join(REPORTS, run[:10], run)


CAPTURE_DIR = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "Roblox", "tmp-capture-storage")


# The window of a recording in the engine's capture folder: files from CAPTURE_LEAD_SECONDS before t0 to CAPTURE_TAIL_SECONDS after the
# recording's last second. The tail is short on purpose: a `screen_capture` that the session takes after the recording belongs to no frame
# (the lag of a frame is about 0.11 s, `docs/reviews/playtest-rig-build.md`).
CAPTURE_LEAD_SECONDS = 2.0
CAPTURE_TAIL_SECONDS = 1.0
# The engine sometimes skips a capture file number (121 frames in files 1 to 122, `docs/reviews/ui-wave-1118-reverify.md`). The collector
# accepts this many missing numbers inside the run of a recording's files; more means another capture broke it.
MAX_SKIPPED_NUMBERS = 3


def find_capture_files(folder, t0_ms, seconds):
    """The engine's capture files (wob-<studio pid><6-digit counter>) that fall inside a recording's window: [(number, mtime, path)]."""
    start = t0_ms / 1000.0 - CAPTURE_LEAD_SECONDS
    end = t0_ms / 1000.0 + seconds + CAPTURE_TAIL_SECONDS
    found = []
    for name in os.listdir(folder):
        m = re.fullmatch(r"wob-\d+(\d{6})", name)
        if not m:
            continue
        path = os.path.join(folder, name)
        mtime = os.path.getmtime(path)
        if start <= mtime <= end:
            found.append((int(m.group(1)), mtime, path))
    return found


def pick_capture_files(files, frames, first_id, last_id, max_skipped=MAX_SKIPPED_NUMBERS):
    """Matches the engine's capture files to the frames a motion recording made.

    files: [(number, mtime_seconds, path)] from tmp-capture-storage (wob-<pid>000<number>); numbers follow the rbxtemp ids by
    a constant offset, so the recording's frames are the newest `frames` files of the window, in one run of numbers. The run may
    have up to `max_skipped` missing numbers (the engine skips one now and then). An older stray file (a capture taken before the
    recording) is left out because only the newest `frames` files count. Returns (picked, error): picked is the files in frame
    order, error a string or None.
    """
    if frames <= 0:
        return [], "no frames in the recording"
    if last_id - first_id + 1 != frames:
        return [], "frame ids are not contiguous (%d..%d for %d frames): another capture ran during the recording" % (first_id, last_id, frames)
    files = sorted(files)
    if len(files) < frames:
        return [], "found %d capture files for %d frames" % (len(files), frames)
    tail = files[-frames:]
    skipped = tail[-1][0] - tail[0][0] - (frames - 1)
    if skipped > max_skipped:
        return [], "capture files %d..%d are not contiguous for %d frames (%d numbers missing, at most %d allowed)" % (tail[0][0], tail[-1][0], frames, skipped, max_skipped)
    return tail, None


def collect_motion(run, beat, t0_ms, seconds, frames, first_id, last_id, capture_dir=None):
    """Copies a motion recording's frames to reports/<date>/<run>/motion/<beat>/ and writes frames.json.

    The Studio side (scripts/studio/motion.luau) only records when each frame finished and its content id; the PNGs are the
    engine's own capture files. Returns a one-line summary, or raises ValueError with the reason.
    """
    import shutil

    found = find_capture_files(capture_dir or CAPTURE_DIR, t0_ms, seconds)
    picked, error = pick_capture_files(found, frames, first_id, last_id)
    if error:
        raise ValueError(error)
    out = os.path.join(run_dir(run), "motion", beat)
    os.makedirs(out, exist_ok=True)
    rows = []
    for i, (number, mtime, path) in enumerate(picked, 1):
        target = os.path.join(out, "frame-%04d.png" % i)
        shutil.copyfile(path, target)
        rows.append({"i": i, "file": os.path.basename(target), "t": round(mtime - t0_ms / 1000.0, 3), "source": os.path.basename(path)})
    span = rows[-1]["t"] - rows[0]["t"] if len(rows) > 1 else 0
    meta = {
        "format": "rbxtest-motion-1",
        "beat": beat,
        "run": run,
        "t0": t0_ms,
        "seconds": seconds,
        "frames": rows,
        "fps": round((len(rows) - 1) / span, 1) if span > 0 else 0,
    }
    with open(os.path.join(out, "frames.json"), "w", encoding="utf-8") as handle:
        json.dump(meta, handle, indent=1)
    return "%d frames, %.1f fps, %s" % (len(rows), meta["fps"], os.path.relpath(out, ROOT).replace("\\", "/"))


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
        elif path.startswith("/rig/"):
            self._file(RIG, os.path.basename(path), (".luau",))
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
        elif path == "/motion/finish":
            # scripts/studio/motion.luau's header gives these numbers; the frames are copied from the engine's capture folder
            try:
                run = safe_name(query["run"][0])
                beat = safe_name(query["beat"][0])
                assert run and beat
                summary = collect_motion(
                    run,
                    beat,
                    int(query["t0"][0]),
                    float(query["seconds"][0]),
                    int(query["frames"][0]),
                    int(query["firstId"][0]),
                    int(query["lastId"][0]),
                )
            except (KeyError, AssertionError, ValueError, OSError) as e:
                self._reply(400, "motion finish failed: %s" % e)
                return
            self._reply(200, summary)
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


def selftest():
    """`python report-receiver.py selftest`: the pure merge and table helpers (run by tests/specs/rehearsal-stretches.spec)."""

    def part(phase, start, rows):
        return {"phase": phase, "datamodel": "Server", "startedAt": start, "finishedAt": start + 1, "seconds": 1, "results": rows}

    fail = {"id": "mog_beats", "ok": False, "detail": "cutscene still running"}
    good = {"id": "mog_beats", "ok": True, "detail": "14 beats"}
    other = {"id": "mog_start", "ok": True, "detail": "started"}
    # a retried phase: the later row replaces the earlier FAIL, in its place
    report = merge_parts([part("mog_start", 0, [other]), part("mog_beats", 1, [fail]), part("mog_beats", 5, [good])])
    assert [r["id"] for r in report["results"]] == ["mog_start", "mog_beats"], report["results"]
    assert report["summary"]["ok"] and report["summary"]["failed"] == 0, report["summary"]
    # a retry that failed again keeps the FAIL; a row of another id is never dropped
    report = merge_parts([part("mog_beats", 1, [good]), part("mog_beats", 5, [fail]), part("mog_start", 6, [other])])
    assert report["summary"]["failedIds"] == ["mog_beats"] and report["summary"]["total"] == 2, report["summary"]
    # the table ends with the phases that filed, once each, in order of filing
    table = render_table(merge_parts([part("boot", 0, [other]), part("boot", 1, [other]), part("mog_start", 2, [good])]))
    assert table.rstrip().endswith("Phases filed: boot, mog_start"), table
    # motion capture files: a hole in the numbers is accepted, a capture taken after the recording is left out, a bigger break is refused
    import tempfile

    def files_of(numbers):
        return [(n, 100.0 + n * 0.066, "wob-%d" % n) for n in numbers]

    picked, error = pick_capture_files(files_of(list(range(1, 73)) + list(range(74, 124))), 121, 1, 121)
    assert error is None and len(picked) == 121 and picked[0][0] == 2, (error, len(picked))
    picked, error = pick_capture_files(files_of(range(1, 122)), 121, 1, 121)
    assert error is None and len(picked) == 121, error
    picked, error = pick_capture_files(files_of(list(range(1, 120)) + [125]), 120, 1, 120)
    assert error and "missing" in error, error
    picked, error = pick_capture_files(files_of(range(1, 100)), 121, 1, 121)
    assert error and "found 99" in error, error
    picked, error = pick_capture_files(files_of(range(1, 122)), 121, 1, 130)
    assert error and "not contiguous" in error, error
    with tempfile.TemporaryDirectory() as folder:
        t0 = 1_700_000_000_000
        recording = [(n, t0 / 1000.0 + (n - 1) * 0.066) for n in range(1, 31) if n != 12]  # 29 files: number 12 was skipped
        stray_after = (31, t0 / 1000.0 + 2.0 + 3.0)  # a screen_capture 3 s after a 2 s recording
        stray_name = "screen_capture_1.png"  # not an engine capture file at all
        for number, when in recording + [stray_after]:
            path = os.path.join(folder, "wob-4242%06d" % number)
            open(path, "wb").close()
            os.utime(path, (when, when))
        open(os.path.join(folder, stray_name), "wb").close()
        found = find_capture_files(folder, t0, 2.0)
        assert len(found) == 29 and all(f[0] != 31 for f in found), [f[0] for f in found]
        picked, error = pick_capture_files(found, 29, 1, 29)
        assert error is None and len(picked) == 29, error
    print("selftest passed")


def main():
    if len(sys.argv) > 1 and sys.argv[1] == "selftest":
        selftest()
        return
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
