"""The playtest rig's runner (R-0054, phase P4): one command per step of a Studio stretch, and one report.

Python cannot call the Studio MCP, so "one command" is this script plus the skill `.claude/skills/playtest-rig/SKILL.md`: the script owns
everything around the engine (the lock, the sync-check snippet, the receiver, Studio's priority, the clock, the report) and prints the
short list of MCP calls the session makes inside the stretch. No computer-use input is used anywhere.

    python scripts/rig/run.py start <suite> [--owner NAME] [--seeds 1-5] [--players 2] [--beat NAME]
    python scripts/rig/run.py tick                     elapsed time and what is left of the 5-minute stretch; re-applies BelowNormal
    python scripts/rig/run.py ingest <file>            files the `PART ...` lines of a saved phase answer (the playtest cannot use HTTP, so answers carry the parts)
    python scripts/rig/run.py finish [--calls N]       merges the report, copies the bot's screenshots, writes report.md, stops the receiver, releases the lock
    python scripts/rig/run.py status
    python scripts/rig/run.py --selftest

Suites: motion (a recording of one beat), l5 (the multi-player layer: Lune fakes for 2 to 4 players, then one real Studio client), bot
(the bot over seeds), all (the three, each its own stretch: run `start all`, do the first stretch, `finish`, and start the next).
`start` prints the calls for the first suite not yet done; `--suite` on finish names which one the stretch was.
"""

import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
REPORTS = os.path.join(ROOT, "reports")
CURRENT = os.path.join(REPORTS, "rig-current.json")
RECEIVER = os.path.join(ROOT, "tools", "rbxtest", "python", "report-receiver.py")
LOCK = os.path.join(ROOT, "scripts", "studio", "studio-lock.py")
PRIORITY = os.path.join(ROOT, "scripts", "rig", "priority.ps1")
BASE = "http://127.0.0.1:34891"
STRETCH_SECONDS = 300
CAPTURE_DIR = os.path.join(os.environ.get("LOCALAPPDATA", os.path.expanduser("~")), "Roblox", "tmp-capture-storage")
SUITES = ("motion", "l5", "bot")

NOT_TESTED = {
    "motion": [
        "anything shorter than about 0.07 s between two frames, feel, sound; the first 0.14 s of a recording",
        "whether a minimised or covered Studio window still draws (frames are opened by eye in every run)",
    ],
    "l5": [
        "more than one real client: the Studio MCP cannot start the Test tab's local server with 2 to 4 players (docs/studio-gotchas.md); 2 to 4 players run on the fakes (`lune run tests/run rig_l5`)",
        "latency, replication timing and spectators between real clients",
    ],
    "bot": [
        "sitting through the real ProximityPrompt, clicking the Goals and Gift buttons, real arcade play (inputs are noise, nothing is won), walking the nav graph (the bot teleports next to a cabinet)",
        "the Goals and Gift panels' layout (driven through their remotes, not opened); the bot reads server state for them",
    ],
}

# ---------------------------------------------------------------------------------------------------------- helpers


def run_text(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", **kw)


def get(path, timeout=20):
    with urllib.request.urlopen(BASE + path, timeout=timeout) as response:
        return response.read().decode("utf-8")


def receiver_up():
    try:
        return get("/ping", 2) == "ok"
    except OSError:
        return False


def port_pid():
    out = run_text(["powershell", "-NoProfile", "-Command", "(Get-NetTCPConnection -LocalPort 34891 -State Listen -ErrorAction SilentlyContinue).OwningProcess"]).stdout.strip()
    return int(out.split()[0]) if out else None


def read_current():
    if not os.path.isfile(CURRENT):
        return None
    with open(CURRENT, encoding="utf-8") as handle:
        return json.load(handle)


def write_current(state):
    os.makedirs(REPORTS, exist_ok=True)
    with open(CURRENT, "w", encoding="utf-8") as handle:
        json.dump(state, handle, indent=1)


def set_priority():
    out = run_text(["powershell", "-NoProfile", "-File", PRIORITY]).stdout.strip()
    return out


def mmss(seconds):
    return "%dm%02ds" % (seconds // 60, seconds % 60)


# ---------------------------------------------------------------------------------------------------------- the call lists

RUN_CALL = 'return require(game.ReplicatedStorage.RbxtestKit.rig_common:Clone()).run("%s", "%s", "%s"%s)'

CALLS = {
    "motion": [
        "1. Edit  execute_luau: scripts/rig/sync-check.luau (the sync check; expect `0 differ`, else push-scripts.py and run it again)",
        "2. Edit  execute_luau: scripts/rig/install.luau (MODE install)",
        "3. start_stop_play is_start=true, then `python scripts/rig/run.py tick` (re-applies BelowNormal)",
        "4. Server execute_luau: put the game in the beat's state, e.g. game.ServerStorage.DevCommands:Invoke(\"teleport\", \"SnackBar\")",
        "5. Client execute_luau: scripts/studio/motion.luau MODE start (BEAT, DURATION), then in the same message the call that starts the beat; NO screen_capture meanwhile",
        "6. Client execute_luau: scripts/studio/motion.luau MODE read -> the header line",
        "7. python scripts/rig/motion-collect.py <run> <beat> \"<header>\"; node scripts/studio/motion-sheet.mjs reports/<date>/<run>/motion/<beat> reports/<date>/<run>/<beat> --title \"<beat>\"; OPEN both PNGs",
        "8. start_stop_play is_start=false; Edit execute_luau: scripts/rig/install.luau MODE remove; python scripts/rig/run.py finish --calls <n>",
    ],
    "l5": [
        "0. before the stretch: `lune run tests/run rig_l5` (the 2 to 4 player half on the fakes, 163 checks); pass its result line to finish with --fakes \"<line>\"",
        "1-2. Edit  sync-check.luau, then install.luau (MODE install)",
        "3. start_stop_play is_start=true; `python scripts/rig/run.py tick`",
        "4. Server " + (RUN_CALL % ("l5", "l5_join", "<run>", "")) + "   (opens the relay, resets the profile)",
        "5. Client " + (RUN_CALL % ("l5", "l5_listen", "<run>", "")),
        "6. Server l5_sit, then l5_leave (same call form, suite \"l5\")",
        "7. Client l5_results",
        "8. Server l5_tournament_start then l5_tournament_wait (suite \"rehearsal\": the rehearsal's own phases; ask again while it says so)",
        "9. Server l5_console, Client l5_console_client; start_stop_play is_start=false; Edit install.luau MODE remove; run.py finish",
    ],
    "bot": [
        "1-2. Edit  sync-check.luau, then install.luau (MODE install)",
        "3. start_stop_play is_start=true; `python scripts/rig/run.py tick`",
        "4. Server " + (RUN_CALL % ("bot", "bot_open", "<run>", "")) + "   (the relay and the bot's function)",
        "5. Client " + (RUN_CALL % ("bot", "bot_start", "<run>", ", { seeds = { <seeds> } }")) + "   (returns at once; the seeds run in a thread)",
        "6. Client the same call with phase bot_read, options { wait = 50 }; ask again until it says DONE (stay inside the stretch: about 40 s a seed, 70 s with a battle)",
        "7. Server bot_console; start_stop_play is_start=false; Edit install.luau MODE remove; python scripts/rig/run.py finish",
        "   (the bot's findings carry screenshot ids: finish copies the PNGs from Studio's capture folder; take no screen_capture during the seeds)",
    ],
}

# ---------------------------------------------------------------------------------------------------------- start / tick / finish


def cmd_start(args):
    if not args or args[0] not in SUITES + ("all",):
        sys.exit("usage: run.py start <motion|l5|bot|all> [--owner NAME] [--seeds 1-5] [--players 2] [--beat NAME]")
    suite = args[0]
    opts = {"owner": "playtest-rig", "seeds": "1-5", "players": "2", "beat": "beat"}
    i = 1
    while i < len(args):
        key = args[i].lstrip("-")
        if key not in opts or i + 1 >= len(args):
            sys.exit("bad option " + args[i])
        opts[key] = args[i + 1]
        i += 2
    current = read_current()
    if current and not current.get("finished"):
        sys.exit("a rig run is open (%s, suite %s): `run.py finish` it first (the lock and the receiver belong to it)" % (current["run"], current["suite"]))
    first = SUITES[0] if suite == "all" else suite
    purpose = "playtest rig %s" % first
    lock = run_text([sys.executable, LOCK, "acquire", opts["owner"], "--wait", "600", purpose])
    print(lock.stdout.strip() or lock.stderr.strip())
    if lock.returncode != 0:
        sys.exit("the Studio lock is held by someone else: nothing was started")
    started_receiver = False
    if not receiver_up():
        subprocess.Popen([sys.executable, RECEIVER], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, creationflags=0x00000008 | 0x00000200 if os.name == "nt" else 0)
        started_receiver = True
        for _ in range(20):
            time.sleep(0.25)
            if receiver_up():
                break
    if not receiver_up():
        run_text([sys.executable, LOCK, "release", opts["owner"]])
        sys.exit("the receiver did not start; the lock was released")
    run = time.strftime("%Y-%m-%d-%H%M%S")
    state = {
        "run": run,
        "suite": first,
        "all": suite == "all",
        "owner": opts["owner"],
        "seeds": opts["seeds"],
        "players": opts["players"],
        "beat": opts["beat"],
        "startedAt": time.time(),
        "receiverPid": port_pid() if started_receiver else None,
        "priority": [set_priority()],
        "finished": False,
    }
    write_current(state)
    os.makedirs(os.path.join(REPORTS, run[:10], run), exist_ok=True)
    print("run %s, suite %s, stretch started (limit %s)" % (run, first, mmss(STRETCH_SECONDS)))
    print("receiver %s; Studio priority:\n  %s" % ("started (pid %s)" % state["receiverPid"] if started_receiver else "was already running", state["priority"][0].replace("\n", "\n  ")))
    print("\nThe calls for this stretch (the skill has the exact snippets):")
    for line in CALLS[first]:
        print("  " + line.replace("<run>", run).replace("<seeds>", ", ".join(seeds_list(opts["seeds"])) if first == "bot" else ""))
    print("\nAfter the playtest: `python scripts/rig/run.py finish --calls <number of tool calls you made>`. No computer-use tool, no screen_capture while a recording or the bot runs.")


def seeds_list(text):
    out = []
    for part in re.split(r"[,\s]+", text.strip()):
        m = re.fullmatch(r"(\d+)-(\d+)", part)
        if m:
            out.extend(str(n) for n in range(int(m.group(1)), int(m.group(2)) + 1))
        elif part.isdigit():
            out.append(part)
    return out


def cmd_tick(_args):
    state = read_current()
    if not state or state.get("finished"):
        sys.exit("no open rig run")
    elapsed = int(time.time() - state["startedAt"])
    out = set_priority()
    state["priority"].append(out)
    write_current(state)
    left = STRETCH_SECONDS - elapsed
    print("elapsed %s of %s%s" % (mmss(elapsed), mmss(STRETCH_SECONDS), "" if left > 0 else "  OVER THE LIMIT: stop the playtest, finish, release"))
    print(out)


def stretch_summary(state):
    seconds = int(time.time() - state["startedAt"])
    return seconds


# ---------------------------------------------------------------------------------------------------------- the report


def capture_files():
    out = []
    for path in glob.glob(os.path.join(CAPTURE_DIR, "wob-*")):
        m = re.fullmatch(r"wob-\d+(\d{6})", os.path.basename(path))
        if m:
            out.append((int(m.group(1)), os.path.getmtime(path), path))
    return out


def map_shots(rows, files, dest_dir, rel_to):
    """Copies each finding's capture next to the report. rows: report rows; files: [(number, mtime, path)].

    The engine writes a capture's PNG at the moment its callback runs, so the newest file whose modification time is not after the
    finding's own `shot.ms` (and within 0.4 s of it) is the picture. (Matching by the counter offset between a capture
    id and the file number was tried first and failed when something else captured in between.)
    Sets row['png'] (relative path) or row['pngError']. Returns how many were copied.
    """
    copied = 0
    os.makedirs(dest_dir, exist_ok=True)
    for r in rows:
        shot = r.get("shot")
        if not shot or not isinstance(shot, dict):
            continue
        when = shot["ms"] / 1000.0
        # the PNG is written when the callback runs and the bot notices it up to 0.05 s later: the newest file not after that moment
        before = sorted((f for f in files if when - 0.4 <= f[1] <= when + 0.01), key=lambda f: f[1])
        if not before:
            r["pngError"] = "no capture file written in the 0.4 s before that moment"
            continue
        near = [before[-1]]
        target = os.path.join(dest_dir, "%s.png" % r["id"])
        shutil.copyfile(near[0][2], target)
        r["png"] = os.path.relpath(target, rel_to).replace("\\", "/")
        copied += 1
    return copied


def bot_report(report, run_folder, files):
    rows = report.get("results", [])
    copied = map_shots(rows, files, os.path.join(run_folder, "bot"), run_folder)
    seeds = [r for r in rows if re.fullmatch(r"bot-seed-\d+", r.get("id", ""))]
    findings = [r for r in rows if r.get("kind")]
    crashes = [r for r in seeds if not r.get("ok")]
    by_kind = {}
    for f in findings:
        by_kind[f["kind"]] = by_kind.get(f["kind"], 0) + 1
    doc = {"seeds": len(seeds), "crashes": len(crashes), "findings": len(findings), "byKind": by_kind, "rows": [r for r in rows if r.get("id", "").startswith("bot-") and not r["id"].startswith("bot-calib")], "screenshots": copied}
    with open(os.path.join(run_folder, "bot-report.json"), "w", encoding="utf-8") as handle:
        json.dump(doc, handle, indent=1)
    lines = ["# Bot report", "", "%d seeds, %d crashes, %d findings (%s); %d screenshots copied." % (len(seeds), len(crashes), len(findings), ", ".join("%s %d" % kv for kv in sorted(by_kind.items())) or "none", copied), ""]
    lines += ["| Seed | Result | Detail |", "|---|---|---|"]
    for r in sorted(seeds, key=lambda r: r["id"]):
        lines.append("| %s | %s | %s |" % (r["id"], "ok" if r.get("ok") else "CRASHED", str(r.get("detail", "")).replace("|", "/")))
    lines += ["", "## Findings", ""]
    if not findings:
        lines.append("none")
    else:
        lines += ["| Id | Severity | Kind | Step | Detail | Screenshot |", "|---|---|---|---|---|---|"]
        order = {"blocker": 0, "major": 1, "minor": 2}
        for f in sorted(findings, key=lambda f: (order.get(f.get("severity"), 3), f["id"])):
            lines.append("| %s | %s | %s | %s | %s | %s |" % (f["id"], f.get("severity"), f.get("kind"), str(f.get("step", "")).replace("|", "/"), str(f.get("detail", "")).replace("|", "/")[:160], f.get("png") or f.get("pngError") or "none"))
    lines += ["", "OPEN every screenshot before you act on a finding: a measured finding is a lead, the picture decides.", "", "## Not tested", ""] + ["- " + t for t in NOT_TESTED["bot"]]
    with open(os.path.join(run_folder, "bot-report.md"), "w", encoding="utf-8") as handle:
        handle.write("\n".join(lines) + "\n")
    return doc


def motion_summary(run_folder):
    out = []
    for meta in sorted(glob.glob(os.path.join(run_folder, "motion", "*", "frames.json"))):
        with open(meta, encoding="utf-8") as handle:
            m = json.load(handle)
        frames = m["frames"]
        gaps = [frames[i]["t"] - frames[i - 1]["t"] for i in range(1, len(frames))]
        out.append({"beat": m["beat"], "frames": len(frames), "fps": m.get("fps"), "longestGap": round(max(gaps), 3) if gaps else 0})
    return out


def render_report(state, report, table, motion, bot, calls, seconds, lune):
    s = report["summary"] if report else None
    lines = [
        "# Playtest rig report: %s (%s)" % (state["suite"], state["run"]),
        "",
        "Date: %s · Suite: %s · Studio stretch: %s of %s · MCP/tool calls: %s · Owner: %s" % (state["run"][:10], state["suite"], mmss(seconds), mmss(STRETCH_SECONDS), calls if calls is not None else "not given", state["owner"]),
        "",
        "## Verdict",
        "",
    ]
    verdict = []
    if s and s["total"] > 0:
        verdict.append("%s: %d checks, %d passed, %d failed" % ("PASS" if s["ok"] else "FAIL", s["total"], s["passed"], s["failed"]))
    if bot:
        verdict.append("bot: %d seeds, %d crashes, %d findings" % (bot["seeds"], bot["crashes"], bot["findings"]))
    if motion:
        verdict.append("motion: " + "; ".join("%s %d frames at %s fps (longest gap %s s)" % (m["beat"], m["frames"], m["fps"], m["longestGap"]) for m in motion))
    if lune:
        verdict.append("fakes: " + lune)
    lines.append(". ".join(verdict) + "." if verdict else "no results were filed.")
    lines += ["", "## Environment", "", "- Studio priority: `%s`" % (state["priority"][-1].replace("\n", "` / `") if state.get("priority") else "not read"), "- The stretch ran %s against the 5-minute limit; no computer-use tool was used (the rig calls only the Studio MCP and scripts)." % mmss(seconds)]
    if table and s and s["total"] > 0:
        failing = [ln for ln in table.splitlines() if "| FAIL |" in ln]
        lines += ["", "## Results", ""]
        head = table.splitlines()[:1]
        lines += head + [""]
        rows = [ln for ln in table.splitlines() if ln.startswith("| ") and not ln.startswith("| Id") and "|---" not in ln]
        lines += ["| Id | Result | Detail | Numbers |", "|---|---|---|---|"] + (failing + [r for r in rows if r not in failing])[:30]
        if len(rows) > 30:
            lines.append("| ... | | %d more rows in report.json | |" % (len(rows) - 30))
    if motion:
        lines += ["", "## Motion", ""] + ["- `%s`: strip and sheet next to this file (`%s.strip.png`, `%s.sheet.png`) if built; frames in `motion/%s/`" % (m["beat"], m["beat"], m["beat"], m["beat"]) for m in motion]
    if bot:
        lines += ["", "## Bot", "", "See `bot-report.md` (%d findings, each with its screenshot path)." % bot["findings"]]
    lines += ["", "## Not tested", ""] + ["- " + t for t in NOT_TESTED.get(state["suite"], [])]
    return "\n".join(lines) + "\n"


def cmd_finish(args):
    state = read_current()
    if not state or state.get("finished"):
        sys.exit("no open rig run")
    calls = None
    lune = ""
    if "--calls" in args:
        calls = int(args[args.index("--calls") + 1])
    if "--fakes" in args:
        lune = args[args.index("--fakes") + 1]
    run = state["run"]
    run_folder = os.path.join(REPORTS, run[:10], run)
    seconds = stretch_summary(state)
    report, table = None, None
    try:
        table = get("/report/summary?run=" + run)
        with open(os.path.join(run_folder, "report.json"), encoding="utf-8") as handle:
            report = json.load(handle)
    except (OSError, ValueError):
        print("no phase results were filed for this run")
    bot = bot_report(report, run_folder, capture_files()) if report and state["suite"] == "bot" else None
    motion = motion_summary(run_folder)
    text = render_report(state, report, table, motion, bot, calls, seconds, lune)
    with open(os.path.join(run_folder, "report.md"), "w", encoding="utf-8") as handle:
        handle.write(text)
    print(text)
    print("report: %s" % os.path.relpath(os.path.join(run_folder, "report.md"), ROOT).replace("\\", "/"))
    if seconds > STRETCH_SECONDS:
        print("WARNING: the stretch took %s, over the %s limit" % (mmss(seconds), mmss(STRETCH_SECONDS)))
    # stop the receiver only if this run started it, by PID; then release the lock
    pid = state.get("receiverPid")
    if pid:
        run_text(["powershell", "-NoProfile", "-Command", "Stop-Process -Id %d -Force -ErrorAction SilentlyContinue" % pid])
        print("receiver stopped (pid %d)" % pid)
    print(run_text([sys.executable, LOCK, "release", state["owner"]]).stdout.strip())
    state["finished"] = True
    state["seconds"] = seconds
    write_current(state)
    with open(os.path.join(run_folder, "rig-run.json"), "w", encoding="utf-8") as handle:
        json.dump(state, handle, indent=1)
    if state.get("all"):
        nxt = SUITES[SUITES.index(state["suite"]) + 1] if state["suite"] in SUITES[:-1] else None
        if nxt:
            print("suite `all`: next stretch is `python scripts/rig/run.py start %s` (after a pause: each suite is its own Studio stretch)" % nxt)


NAME_RE = r"[A-Za-z0-9][A-Za-z0-9_.-]{0,80}"


def ingest_text(text):
    """Files the parts in the saved answers of phase calls, as the receiver's /report would have.

    The playtest datamodels cannot use HTTP in this Studio setup, so an answer (tests/adapters/rig_common.luau, Rig.run) carries its part as
    a `PART <run> <part> <json>` line (full rows, with numbers and screenshot ids). An answer saved without its PART line still files its
    rows from the readable lines (`run=R phase=P datamodel=D ...` and one `ok   id: detail` or `FAIL id: detail` per row; no numbers).
    Returns [(run, part, rows)].
    """
    out = []
    seen = set()
    for line in text.splitlines():
        m = re.match(r"PART (\S+) (\S+) (\{.*\})\s*$", line)
        if not m:
            continue
        run, part, body = m.groups()
        if not re.fullmatch(NAME_RE, run) or not re.fullmatch(NAME_RE, part):
            continue
        doc = json.loads(body)
        write_part(run, part, doc)
        seen.add((run, part))
        out.append((run, part, len(doc.get("results", []))))
    current = None
    parts_open = []
    for line in text.splitlines():
        head = re.match(r"run=(%s) phase=(%s) datamodel=(\w+) " % (NAME_RE, NAME_RE), line)
        if head:
            current = {"run": head.group(1), "part": head.group(2), "datamodel": head.group(3), "results": []}
            parts_open.append(current)
            continue
        row = re.match(r"(ok  |FAIL) (%s): (.*)$" % NAME_RE, line)
        if row and current:
            current["results"].append({"id": row.group(2), "ok": row.group(1).strip() == "ok", "detail": row.group(3), "numbers": {}})
    for part in parts_open:
        if (part["run"], part["part"]) in seen or not part["results"]:
            continue
        doc = {"phase": part["part"], "datamodel": part["datamodel"], "run": part["run"], "seconds": 0, "results": part["results"], "format": "rbxtest-phase-1"}
        write_part(part["run"], part["part"], doc)
        out.append((part["run"], part["part"], len(doc["results"])))
    return out


def write_part(run, part, doc):
    folder = os.path.join(REPORTS, run[:10], run)
    os.makedirs(folder, exist_ok=True)
    with open(os.path.join(folder, part + ".json"), "w", encoding="utf-8") as handle:
        json.dump(doc, handle)


def cmd_ingest(args):
    if len(args) != 1:
        sys.exit("usage: run.py ingest <file with the saved answer of a phase call>")
    with open(args[0], encoding="utf-8", errors="replace") as handle:
        filed = ingest_text(handle.read())
    for run, part, n in filed:
        print("filed %s/%s (%d rows)" % (run, part, n))
    if not filed:
        print("no PART lines found in %s" % args[0])


def cmd_rebuild(args):
    """Writes bot-report.* and report.md again for a finished run (after a fix to this script); needs the receiver."""
    if len(args) != 1:
        sys.exit("usage: run.py rebuild <run id>")
    run = args[0]
    run_folder = os.path.join(REPORTS, run[:10], run)
    with open(os.path.join(run_folder, "rig-run.json"), encoding="utf-8") as handle:
        state = json.load(handle)
    table = get("/report/summary?run=" + run)
    with open(os.path.join(run_folder, "report.json"), encoding="utf-8") as handle:
        report = json.load(handle)
    bot = bot_report(report, run_folder, capture_files()) if state["suite"] == "bot" else None
    text = render_report(state, report, table, motion_summary(run_folder), bot, None, state.get("seconds", 0), "")
    with open(os.path.join(run_folder, "report.md"), "w", encoding="utf-8") as handle:
        handle.write(text)
    print("rebuilt %s" % os.path.relpath(os.path.join(run_folder, "report.md"), ROOT).replace("\\", "/"))


def cmd_status(_args):
    state = read_current()
    print(json.dumps(state, indent=1) if state else "no rig run yet")


# ---------------------------------------------------------------------------------------------------------- self test


def selftest():
    failed = []

    def check(name, ok):
        if not ok:
            failed.append(name)
            print("FAIL " + name)

    check("seeds range", seeds_list("1-5") == ["1", "2", "3", "4", "5"])
    check("seeds list", seeds_list("1,3, 7") == ["1", "3", "7"])
    check("mmss", mmss(252) == "4m12s")
    tmp = os.path.join(os.environ.get("TEMP", "."), "rig-selftest-%d" % os.getpid())
    os.makedirs(tmp, exist_ok=True)
    src = os.path.join(tmp, "src")
    os.makedirs(src, exist_ok=True)
    files = []
    base = 1_800_000_000.0
    for number in range(100, 110):
        path = os.path.join(src, "wob-33556%06d" % number)
        with open(path, "wb") as handle:
            handle.write(b"png%d" % number)
        os.utime(path, (base + number, base + number))
        files.append((number, base + number, path))
    rows = [
        {"id": "bot-1-1", "seed": 1, "kind": "stuck", "shot": {"id": 75, "ms": (base + 105.03) * 1000}},
        {"id": "bot-1-2", "seed": 1, "kind": "stuck", "shot": {"id": 75, "ms": (base + 150) * 1000}},
    ]
    copied = map_shots(rows, files, os.path.join(tmp, "dest"), tmp)
    check("the file written at that moment is copied", copied == 1 and rows[0].get("png") == "dest/bot-1-1.png")
    with open(os.path.join(tmp, "dest", "bot-1-1.png"), "rb") as handle:
        check("it is the right file", handle.read() == b"png105")
    check("a capture from a moment with no file is refused", "pngError" in rows[1])
    shutil.rmtree(tmp, ignore_errors=True)
    state = {"suite": "bot", "run": "2026-11-17-000000", "owner": "x", "priority": ["RobloxStudioBeta pid 1: BelowNormal"]}
    text = render_report(state, {"summary": {"ok": True, "total": 3, "passed": 3, "failed": 0}}, "PASS: 3\n\n| Id | Result | Detail | Numbers |\n|---|---|---|---|\n| a | pass | d | n |\n", [], {"seeds": 5, "crashes": 0, "findings": 2}, 40, 252, "")
    check("report names the verdict", "PASS: 3 checks" in text and "bot: 5 seeds, 0 crashes, 2 findings" in text)
    check("report states the stretch and priority", "4m12s of 5m00s" in text and "BelowNormal" in text)
    check("report is one page", len(text.splitlines()) < 60)
    if failed:
        sys.exit("%d self-test check(s) failed" % len(failed))
    print("run.py selftest: ok")


def main():
    argv = sys.argv[1:]
    if not argv or argv[0] in ("-h", "--help"):
        print(__doc__)
        return
    if argv[0] == "--selftest":
        selftest()
        return
    commands = {"start": cmd_start, "tick": cmd_tick, "finish": cmd_finish, "status": cmd_status, "ingest": cmd_ingest, "rebuild": cmd_rebuild}
    if argv[0] not in commands:
        sys.exit("unknown command %s (start, tick, finish, ingest, status, --selftest)" % argv[0])
    commands[argv[0]](argv[1:])


if __name__ == "__main__":
    main()
