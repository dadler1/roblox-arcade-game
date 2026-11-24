"""Checks that the PUBLISHED place holds the same scripts as git (card da57cb).

It runs scripts/studio/studio-hashes.luau in the published place through the Open Cloud Luau Execution API,
reads the hash list the script returns and compares it with src/ using compare-hashes.py. No Studio is needed.

    python scripts/studio/published-sync.py --universe <universeId> [--place 138310403112781]
                                            [--timeout 120] [--poll 3] [--save hashes.txt]
    python scripts/studio/published-sync.py selftest

Needs the environment variable ROBLOX_OPEN_CLOUD_KEY: an Open Cloud API key with the permission
"Luau Execution" (write) for this experience. The key is read from the environment only. It is never
printed, never written to a file and never put in an error message.

Exit codes: 0 the published place matches git ("0 differ"); 1 some scripts differ (they are printed);
2 the check could not run (no key, HTTP error, task failed, timeout, unreadable output).

Status: the request and response shapes follow the Luau Execution API as documented by Roblox at the time of
writing. They are NOT yet proved against the live service: the live proof run waits for card 228 (the key).
The selftest uses fake responses only. If the live API answers differently, fix `create_task` and `read_task`.
"""

import importlib.util
import json
import os
import sys
import time
import urllib.error
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
API = "https://apis.roblox.com/cloud/v2"
DEFAULT_PLACE = "138310403112781"  # "The Mog Arcade" (CLAUDE.md)
KEY_ENV = "ROBLOX_OPEN_CLOUD_KEY"


class SyncError(Exception):
    """The check could not run (exit 2). The message never holds the API key."""


def _load_compare():
    spec = importlib.util.spec_from_file_location("compare_hashes", os.path.join(HERE, "compare-hashes.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def hashes_script():
    """The Luau source to run: studio-hashes.luau, unchanged (it returns one string, one line per script)."""
    with open(os.path.join(HERE, "studio-hashes.luau"), encoding="utf-8") as f:
        return f.read()


def scrub(text, key):
    """Removes the key from any text that could be shown."""
    return text.replace(key, "<key>") if key else text


def http_json(method, url, key, body=None):
    """One JSON request. Returns the parsed answer. Raises SyncError with a short message (no key)."""
    data = None if body is None else json.dumps(body).encode("utf-8")
    request = urllib.request.Request(url, data=data, method=method)
    request.add_header("x-api-key", key)
    if data is not None:
        request.add_header("Content-Type", "application/json")
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        detail = scrub(error.read().decode("utf-8", "replace")[:300], key)
        hint = {
            401: " (the key is wrong or expired)",
            403: " (the key lacks the Luau Execution permission for this experience)",
            404: " (the universe id or the place id is wrong)",
            429: " (rate limited: wait and run again)",
        }.get(error.code, "")
        raise SyncError("HTTP %d from %s%s: %s" % (error.code, method, hint, detail))
    except (urllib.error.URLError, OSError, ValueError) as error:
        raise SyncError("request failed: %s" % scrub(str(error), key))


def create_task(universe, place, key, script, timeout_seconds, transport=http_json):
    """Starts the Luau task. Returns its path (for example universes/U/places/P/luau-execution-sessions/S/tasks/T)."""
    url = "%s/universes/%s/places/%s/luau-execution-session-tasks" % (API, universe, place)
    answer = transport("POST", url, key, {"script": script, "timeout": "%ds" % timeout_seconds})
    path = answer.get("path") if isinstance(answer, dict) else None
    if not path:
        raise SyncError("the service did not return a task path")
    return path


def read_task(path, key, transport=http_json):
    """Reads the task once. Returns the answer dict (state, output, error)."""
    answer = transport("GET", "%s/%s" % (API, path), key)
    if not isinstance(answer, dict):
        raise SyncError("the task answer is not an object")
    return answer


def wait_for_output(path, key, timeout_seconds, poll_seconds, transport=http_json, sleep=time.sleep, clock=time.monotonic):
    """Polls until the task is COMPLETE and returns the script's returned string."""
    deadline = clock() + timeout_seconds
    while True:
        task = read_task(path, key, transport)
        state = task.get("state")
        if state == "COMPLETE":
            results = (task.get("output") or {}).get("results")
            if not isinstance(results, list) or not results or not isinstance(results[0], str):
                raise SyncError("the task finished but returned no hash text")
            return results[0]
        if state == "FAILED":
            error = task.get("error") or {}
            raise SyncError("the Luau task failed: %s" % scrub(str(error.get("message", error))[:300], key))
        if clock() >= deadline:
            raise SyncError("timeout after %d s (last state %s)" % (timeout_seconds, state))
        sleep(poll_seconds)


def run(universe, place, key, timeout_seconds=120, poll_seconds=3, transport=http_json, sleep=time.sleep, clock=time.monotonic):
    """Returns (differ list, hash text). Raises SyncError when the check cannot run."""
    path = create_task(universe, place, key, hashes_script(), timeout_seconds, transport)
    text = wait_for_output(path, key, timeout_seconds, poll_seconds, transport, sleep, clock)
    compare = _load_compare()
    studio = compare.parse(text)
    if len(studio) < 50:
        raise SyncError("the hash list holds only %d scripts: the place looks empty or the output was cut" % len(studio))
    return compare.differences(studio), text


def main(argv):
    if argv and argv[0] == "selftest":
        return selftest()
    args = {"--universe": None, "--place": DEFAULT_PLACE, "--timeout": "120", "--poll": "3", "--save": None}
    i = 0
    while i < len(argv):
        if argv[i] in args and i + 1 < len(argv):
            args[argv[i]] = argv[i + 1]
            i += 2
        else:
            print(__doc__)
            return 2
    key = os.environ.get(KEY_ENV)
    if not key:
        print("published-sync: set %s (an Open Cloud key with Luau Execution permission). Nothing was sent." % KEY_ENV)
        return 2
    if not args["--universe"]:
        print("published-sync: pass --universe <universeId> (Creator Hub, the experience's Universe ID).")
        return 2
    try:
        differ, text = run(args["--universe"], args["--place"], key, int(args["--timeout"]), float(args["--poll"]))
    except SyncError as error:
        print("published-sync: " + scrub(str(error), key))
        return 2
    if args["--save"]:
        with open(args["--save"], "w", encoding="utf-8") as f:
            f.write(text)
    for item in differ:
        print(item)
    print(len(differ), "differ")
    return 1 if differ else 0


# --- selftest: fake responses only; no network -----------------------------------------------------------------------


def selftest():
    compare = _load_compare()
    failures = []

    def check(name, condition):
        if not condition:
            failures.append(name)

    # A hash list that equals the repo (every script), and one with a changed script and a missing one.
    lines = []
    for root in ("shared", "server", "client"):
        base = os.path.join(compare.ROOT, "src", root)
        for dirpath, _dirs, files in os.walk(base):
            for f in files:
                if f.endswith(".luau"):
                    full = os.path.join(dirpath, f)
                    rel = os.path.relpath(full, os.path.join(compare.ROOT, "src")).replace("\\", "/")
                    name = rel[: -len(".luau")]
                    for suffix in (".server", ".client"):
                        if name.endswith(suffix):
                            name = name[: -len(suffix)]
                    lines.append("%s %s" % (name, compare.repo_hash(full)))
    same = "\n".join(lines)
    check("the repo's own hashes are enough scripts", len(lines) >= 50)

    key = "SECRET-KEY-123"

    def fake(states, output):
        """A transport that answers POST with a task path and GET with the given states in order."""
        calls = []
        queue = list(states)

        def transport(method, url, k, body=None):
            calls.append((method, url, k, body))
            if method == "POST":
                return {"path": "universes/1/places/2/luau-execution-sessions/s/tasks/t"}
            state = queue.pop(0) if len(queue) > 1 else queue[0]
            if state == "COMPLETE":
                return {"state": "COMPLETE", "output": {"results": [output]}}
            if state == "FAILED":
                return {"state": "FAILED", "error": {"message": "boom " + k}}
            return {"state": state}

        return transport, calls

    clock_value = [0.0]

    def clock():
        return clock_value[0]

    def sleep(seconds):
        clock_value[0] += seconds

    # 1. Matching place: polls through QUEUED and PROCESSING, then 0 differ.
    transport, calls = fake(["QUEUED", "PROCESSING", "COMPLETE"], same)
    differ, text = run("1", "2", key, 60, 3, transport, sleep, clock)
    check("a matching place has no differences", differ == [])
    check("the first call is a POST to the tasks url", calls[0][0] == "POST" and calls[0][1].endswith("/universes/1/places/2/luau-execution-session-tasks"))
    check("the posted script is studio-hashes.luau", "walk(r[2], r[1])" in calls[0][3]["script"])
    check("the key goes in the header argument only", calls[0][2] == key and key not in json.dumps(calls[0][3]))
    check("the check polled three times", len([c for c in calls if c[0] == "GET"]) == 3)

    # 2. A changed script and a script the place lacks are both reported.
    changed = [l for l in lines if not l.startswith("shared/Config ")]
    changed.append("shared/Config 1:1")
    missing = [l for l in changed if not l.startswith("server/Telemetry ")]
    transport, _ = fake(["COMPLETE"], "\n".join(missing))
    differ, _ = run("1", "2", key, 60, 3, transport, sleep, clock)
    names = {d[0]: d for d in differ}
    check("a changed script is reported with both hashes", "shared/Config" in names and names["shared/Config"][1] == "1:1")
    check("a script missing from the place is reported with None", "server/Telemetry" in names and names["server/Telemetry"][1] is None)
    check("only those two differ", len(differ) == 2)

    # 3. A failed task is an error, and the key is scrubbed from its message.
    transport, _ = fake(["PROCESSING", "FAILED"], "")
    try:
        run("1", "2", key, 60, 3, transport, sleep, clock)
        check("a failed task raises", False)
    except SyncError as error:
        check("a failed task raises", "failed" in str(error))
        check("the key is scrubbed from the failure text", key not in str(error))

    # 4. A task that never completes times out.
    clock_value[0] = 0.0
    transport, _ = fake(["PROCESSING"], "")
    try:
        run("1", "2", key, 10, 3, transport, sleep, clock)
        check("a stuck task times out", False)
    except SyncError as error:
        check("a stuck task times out", "timeout" in str(error))

    # 5. Output that is empty or too short is refused, not read as "0 differ".
    for bad in ("", "a/b 1:1"):
        transport, _ = fake(["COMPLETE"], bad)
        try:
            run("1", "2", key, 60, 3, transport, sleep, clock)
            check("short output %r is refused" % bad, False)
        except SyncError:
            pass
    transport_none = lambda method, url, k, body=None: {"path": "p"} if method == "POST" else {"state": "COMPLETE", "output": {"results": []}}
    try:
        run("1", "2", key, 60, 3, transport_none, sleep, clock)
        check("no results is refused", False)
    except SyncError:
        pass

    # 6. A POST answer without a path is refused.
    try:
        create_task("1", "2", key, "return 1", 60, lambda *a, **k: {})
        check("an answer without a path is refused", False)
    except SyncError:
        pass

    # 7. main without a key sends nothing and exits 2.
    saved = os.environ.pop(KEY_ENV, None)
    try:
        check("no key exits 2", main(["--universe", "1"]) == 2)
    finally:
        if saved is not None:
            os.environ[KEY_ENV] = saved

    # 8. The key is never printed or written: no print or write call takes it as an argument.
    source = open(os.path.abspath(__file__), encoding="utf-8").read()
    bad = ["print(" + "key", "write(" + "key", "print(" + "k)", "% key)"]
    check("the key is never an argument of print or write", not any(b in source.split("# 8.")[0] for b in bad))

    if failures:
        for name in failures:
            print("FAIL", name)
        return 1
    print("published-sync selftest: ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
