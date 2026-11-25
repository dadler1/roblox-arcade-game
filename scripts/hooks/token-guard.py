#!/usr/bin/env python3
"""Stop hook: stop a runaway session before it burns tokens (token guardrail).

Claude Code runs this hook when a turn ends and sends a JSON object on stdin
(session_id, transcript_path, cwd, stop_hook_active). The hook reads the
transcript, and when the session is too long it does two things:
  1. writes a handover note to ~/.claude/token-guard/<session>.md, and
  2. prints {"continue": false, "stopReason": "..."} so the turn ends.

A session is too long when ONE of these is true:
  - the context is at least MAX_TOKENS (default 250000), or
  - MAX_TURNS (default 60) user turns passed since the last commit
    (a user turn is a typed message or a /goal continuation), or
  - the transcript file is at least MAX_BYTES (default 6000000), used only
    when the transcript has no token data (fail-safe size check).

Fail safe: any error, any missing file or any unknown format ends in exit 0
with no output. The hook never blocks work because of its own fault. After a
trip it stays quiet for COOLDOWN more turns, so Daniel can still talk to the
session and start a fresh one.

Trial (3 turns): set TOKEN_GUARD_MAX_TURNS=3 and TOKEN_GUARD_DRY_RUN=0 in the
environment of one test session, run a 3-turn /goal, and see whether the
loop ends. TOKEN_GUARD_DRY_RUN=1 only writes the note and the log line and
prints nothing, so the hook can be tested with no effect on the session.
Wired in .claude/settings.json (Stop) on 2026-11-24. A live run on a real
transcript with TOKEN_GUARD_MAX_TURNS=1 printed the stop and wrote the note.
Not confirmed yet: that "continue": false ends a /goal loop (first real run).

Self-test: python scripts/hooks/token-guard.py --selftest
"""
import json
import os
import sys
import tempfile
import time

DEFAULT_MAX_TOKENS = 250000
DEFAULT_MAX_TURNS = 60
DEFAULT_MAX_BYTES = 6000000
DEFAULT_COOLDOWN = 15
COMMIT_MARKERS = ("git commit", "commit-lock.py run")


def env_int(name, default):
    try:
        return int(os.environ.get(name, "") or default)
    except ValueError:
        return default


def limits():
    return {
        "tokens": env_int("TOKEN_GUARD_MAX_TOKENS", DEFAULT_MAX_TOKENS),
        "turns": env_int("TOKEN_GUARD_MAX_TURNS", DEFAULT_MAX_TURNS),
        "bytes": env_int("TOKEN_GUARD_MAX_BYTES", DEFAULT_MAX_BYTES),
        "cooldown": env_int("TOKEN_GUARD_COOLDOWN", DEFAULT_COOLDOWN),
    }


def is_typed_user_row(row):
    """True for a real user message, false for a tool result."""
    if row.get("type") != "user" or row.get("isSidechain"):
        return False
    content = (row.get("message") or {}).get("content")
    if isinstance(content, list):
        for block in content:
            if isinstance(block, dict) and block.get("type") == "tool_result":
                return False
    return True


def has_commit(row):
    """True when an assistant row runs a git commit (Bash or PowerShell)."""
    if row.get("type") != "assistant":
        return False
    content = (row.get("message") or {}).get("content")
    if not isinstance(content, list):
        return False
    for block in content:
        if isinstance(block, dict) and block.get("type") == "tool_use":
            command = (block.get("input") or {}).get("command")
            if isinstance(command, str) and any(m in command for m in COMMIT_MARKERS):
                return True
    return False


def context_tokens(usage):
    total = 0
    for key in ("input_tokens", "cache_read_input_tokens", "cache_creation_input_tokens"):
        value = usage.get(key)
        if isinstance(value, int):
            total += value
    return total


def measure(path):
    """Return (context tokens or None, turns since last commit, file bytes, last text)."""
    tokens = None
    turns = 0
    last_text = ""
    with open(path, encoding="utf-8") as fh:
        for raw in fh:
            try:
                row = json.loads(raw)
            except ValueError:
                continue
            if not isinstance(row, dict) or row.get("isSidechain"):
                continue
            if is_typed_user_row(row):
                turns += 1
            elif has_commit(row):
                turns = 0
            if row.get("type") == "assistant":
                message = row.get("message") or {}
                usage = message.get("usage")
                if isinstance(usage, dict):
                    sample = context_tokens(usage)
                    if sample > 0:
                        tokens = sample
                content = message.get("content")
                if isinstance(content, list):
                    for block in content:
                        if isinstance(block, dict) and block.get("type") == "text":
                            if block.get("text", "").strip():
                                last_text = block["text"]
    return tokens, turns, os.path.getsize(path), last_text


def decide(tokens, turns, size, lim):
    """Return the reason to stop, or an empty string."""
    if tokens is not None:
        if tokens >= lim["tokens"]:
            return "context is %d tokens (limit %d)" % (tokens, lim["tokens"])
    elif size >= lim["bytes"]:
        return "transcript is %d bytes and has no token data (limit %d)" % (size, lim["bytes"])
    if turns >= lim["turns"]:
        return "%d turns since the last commit (limit %d)" % (turns, lim["turns"])
    return ""


def state_dir():
    base = os.environ.get("TOKEN_GUARD_DIR") or os.path.join(os.path.expanduser("~"), ".claude", "token-guard")
    os.makedirs(base, exist_ok=True)
    return base


def in_cooldown(folder, session, turns, lim):
    """True when the guard tripped lately. Turns are counted since the last commit."""
    path = os.path.join(folder, session + ".trip")
    try:
        with open(path, encoding="utf-8") as fh:
            tripped_at = int(fh.read().strip())
    except (OSError, ValueError):
        return False
    return 0 <= turns - tripped_at < lim["cooldown"]


def write_note(folder, session, reason, tokens, turns, cwd, last_text):
    path = os.path.join(folder, session + ".md")
    lines = [
        "# Token guard handover (%s)" % time.strftime("%Y-%m-%d %H:%M"),
        "",
        "Result: session `%s` was stopped: %s." % (session, reason),
        "",
        "- Context: %s tokens." % (tokens if tokens is not None else "unknown"),
        "- Turns since the last commit: %d." % turns,
        "- Folder: `%s`." % cwd,
        "",
        "## Next step",
        "1. Run `git status --short` and `git log --oneline -5` in the folder.",
        "2. Start a fresh session. Give it this note and the card pack of the open card.",
        "3. Do not continue in the stopped session.",
        "",
        "## Last reply of the stopped session",
        "",
        (last_text or "(none)")[:3000],
        "",
    ]
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines))
    return path


def run(data, lim, dry_run):
    """Return the hook output dict, or None. Raises on error (the caller fails safe)."""
    path = data.get("transcript_path")
    session = str(data.get("session_id") or "unknown")
    if not path or not os.path.isfile(path):
        return None
    tokens, turns, size, last_text = measure(path)
    reason = decide(tokens, turns, size, lim)
    if not reason:
        return None
    folder = state_dir()
    if in_cooldown(folder, session, turns, lim):
        return None
    note = write_note(folder, session, reason, tokens, turns, data.get("cwd") or "", last_text)
    with open(os.path.join(folder, session + ".trip"), "w", encoding="utf-8") as fh:
        fh.write(str(turns))
    with open(os.path.join(folder, "log.txt"), "a", encoding="utf-8") as fh:
        fh.write("%s %s %s dry_run=%s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), session, reason, dry_run))
    if dry_run:
        return None
    return {
        "continue": False,
        "stopReason": "Token guard: %s. Handover note: %s. Start a fresh session." % (reason, note),
    }


def main():
    try:
        data = json.load(sys.stdin)
        if not isinstance(data, dict):
            return 0
        out = run(data, limits(), os.environ.get("TOKEN_GUARD_DRY_RUN") == "1")
        if out:
            sys.stdout.write(json.dumps(out))
    except Exception:  # fail safe: never block work because of this hook
        return 0
    return 0


def selftest():
    failures = []

    def check(name, cond):
        if not cond:
            failures.append(name)

    def asst(tokens=None, command=None, text="ok"):
        content = [{"type": "text", "text": text}]
        if command:
            content.append({"type": "tool_use", "input": {"command": command}})
        message = {"content": content}
        if tokens is not None:
            message["usage"] = {"input_tokens": 2, "cache_read_input_tokens": tokens, "cache_creation_input_tokens": 0}
        return {"type": "assistant", "message": message}

    def user(text="go"):
        return {"type": "user", "message": {"content": text}}

    def result():
        return {"type": "user", "message": {"content": [{"type": "tool_result", "content": "x"}]}}

    lim = {"tokens": 1000, "turns": 3, "bytes": 5000, "cooldown": 2}
    tmp = tempfile.mkdtemp(prefix="token-guard-test-")
    os.environ["TOKEN_GUARD_DIR"] = os.path.join(tmp, "state")

    def write(rows, name="t.jsonl", junk=False):
        path = os.path.join(tmp, name)
        with open(path, "w", encoding="utf-8") as fh:
            for r in rows:
                fh.write(json.dumps(r) + "\n")
            if junk:
                fh.write("not json\n")
        return path

    def go(rows, session="s1", junk=False):
        path = write(rows, session + ".jsonl", junk)
        return run({"transcript_path": path, "session_id": session, "cwd": tmp}, lim, False)

    # 1. A short session passes.
    check("short passes", go([user(), asst(100), result(), asst(120)], "a") is None)
    # 2. Tokens over the limit stop the turn and write a note.
    out = go([user(), asst(1500)], "b")
    check("tokens trip", bool(out) and out["continue"] is False)
    check("note written", os.path.isfile(os.path.join(tmp, "state", "b.md")))
    # 3. Turns without a commit trip; tool results do not count as turns.
    rows = [user(), asst(10), result(), result(), user(), asst(10), user(), asst(10)]
    check("turns trip", bool(go(rows, "c")))
    rows = [user(), asst(10), user(), asst(10), result(), result(), result(), asst(10)]
    check("tool results are not turns", go(rows, "d") is None)
    # 4. A commit resets the turn count.
    rows = [user(), user(), asst(10, command="python scripts/commit-lock.py run po -- -m x"), user(), asst(10)]
    check("commit resets", go(rows, "e") is None)
    # 5. No token data: the size check is the fallback.
    big = [user(), asst(None, text="x" * 6000)]
    check("size fallback trips", bool(go(big, "f")))
    check("size fallback quiet when small", go([user(), asst(None)], "g") is None)
    # 6. Cooldown: a second call right after a trip stays quiet.
    rows = [user(), asst(1500)]
    first = go(rows, "h")
    second = go(rows, "h")
    check("first trips", bool(first))
    check("cooldown quiet", second is None)
    # 7. Fail safe: missing file, junk lines, bad input.
    check("missing file", run({"transcript_path": os.path.join(tmp, "none.jsonl")}, lim, False) is None)
    check("junk line ignored", go([user(), asst(10)], "i", junk=True) is None)
    # 8. Dry run writes the note but prints nothing.
    path = write([user(), asst(1500)], "j.jsonl")
    check("dry run silent", run({"transcript_path": path, "session_id": "j"}, lim, True) is None)
    check("dry run note", os.path.isfile(os.path.join(tmp, "state", "j.md")))

    if failures:
        print("token-guard selftest FAILED: " + ", ".join(failures))
        return 1
    print("token-guard selftest passed")
    return 0


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--selftest":
        sys.exit(selftest())
    sys.exit(main())
