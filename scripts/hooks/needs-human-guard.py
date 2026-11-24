#!/usr/bin/env python3
"""PreToolUse hook: keep decision and say-go cards off the Needs Human label.

Claude Code runs this hook before each tool call and sends a JSON object on
stdin (tool_name, tool_input, session_id). It acts only on the Trello write
tool (a tool name that ends with __trelloWriteCard).

Rule A (create or update): a card whose name starts with a decision or
say-go word (decide, approve, choose, pick, say if, say whether, confirm,
start the, review and approve), with an optional "Daniel:" prefix, is blocked.
Such a card is a decision for Claude, or a question for Daniel in chat.

Rule B (attach_label): the first attach_label call for a card in a session is
blocked with a checklist. The second identical call in the same session
passes, so Claude can repeat the call after it checks the list. The label id
is not read: the message tells Claude to repeat the call if the label is not
Needs Human. State is kept in <temp>/needs-human-guard.json, or in the file
named by the NEEDS_HUMAN_GUARD_STATE environment variable.

A block prints a PreToolUse deny decision and exits 0. Fail safe: any error or
unknown input prints nothing and exits 0.

Self-test: python -I scripts/hooks/needs-human-guard.py --selftest
"""

import json
import os
import re
import sys
import tempfile

TOOL_SUFFIX = "__trelloWriteCard"
NAME_RE = re.compile(
    r"^\s*(?:daniel:\s*)?"
    r"(?:decide|approve|choose|pick|say\s+if|say\s+whether|confirm|start\s+the"
    r"|review\s+and\s+approve)\b",
    re.IGNORECASE,
)
STATE_KEEP = 200

MSG_A = (
    "Needs Human guard: this card looks like a decision or a say-go. "
    "Do not make it a Needs Human card. Ask Daniel in chat, or decide it under "
    "the autonomy rule (docs/product/preferences/process.md). Only tasks Claude "
    "cannot do even when told to get the label."
)
MSG_B = (
    "Needs Human guard: before you attach the Needs Human label, check: can "
    "Claude do this task if Daniel says do it? If yes (a decision, an approval, "
    "a say-go, a build, a test Claude can run), do not attach it. Keep the label "
    "only for his account or Creator Hub, a publish, a group upload, a second "
    "real client, money or signing. If it passes, repeat the same call."
)


def deny(reason):
    return {
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": reason,
        }
    }


def state_path():
    return os.environ.get("NEEDS_HUMAN_GUARD_STATE") or os.path.join(
        tempfile.gettempdir(), "needs-human-guard.json"
    )


def load_state(path):
    try:
        with open(path, encoding="utf-8") as f:
            data = json.load(f)
        if isinstance(data, dict) and isinstance(data.get("blocked"), list):
            return data
    except (OSError, ValueError):
        pass
    return {"blocked": []}


def check_attach(event, tool_input):
    path = state_path()
    key = f"{event.get('session_id', '')}|{tool_input.get('cardId', '')}"
    state = load_state(path)
    if key in state["blocked"]:
        return None
    state["blocked"] = (state["blocked"] + [key])[-STATE_KEEP:]
    # Write first: if the state cannot be saved, the call passes (fail safe)
    # rather than blocking again on every repeat.
    with open(path, "w", encoding="utf-8") as f:
        json.dump(state, f)
    return deny(MSG_B)


def evaluate(raw):
    """Return the deny object to print, or None to pass silently."""
    try:
        event = json.loads(raw)
        if not isinstance(event, dict):
            return None
        tool = event.get("tool_name")
        if not isinstance(tool, str) or not tool.endswith(TOOL_SUFFIX):
            return None
        tool_input = event.get("tool_input")
        if not isinstance(tool_input, dict):
            return None
        action = tool_input.get("action")
        if action in ("create", "update"):
            name = tool_input.get("name")
            if isinstance(name, str) and NAME_RE.match(name):
                return deny(MSG_A)
            return None
        if action == "attach_label":
            return check_attach(event, tool_input)
        return None
    except Exception:
        return None


def selftest():
    fd, path = tempfile.mkstemp(prefix="nh-guard-selftest-", suffix=".json")
    os.close(fd)
    os.remove(path)  # start with no state file
    os.environ["NEEDS_HUMAN_GUARD_STATE"] = path
    tool = "mcp__test__trelloWriteCard"

    def ev(name, tool_input, session="s1"):
        return json.dumps(
            {"tool_name": name, "tool_input": tool_input, "session_id": session}
        )

    try:
        checks = {
            "rule A blocks 'Decide the tie rule'": evaluate(
                ev(tool, {"action": "create", "name": "Decide the tie rule"})
            )
            is not None,
            "rule A blocks 'Daniel: Approve the wheel'": evaluate(
                ev(tool, {"action": "update", "name": "Daniel: Approve the wheel"})
            )
            is not None,
            "rule A passes 'Upload the 16 stickers'": evaluate(
                ev(tool, {"action": "create", "name": "Upload the 16 stickers"})
            )
            is None,
            "rule B first attach_label blocks": evaluate(
                ev(tool, {"action": "attach_label", "cardId": "c1", "labelId": "l1"})
            )
            is not None,
            "rule B second identical attach_label passes": evaluate(
                ev(tool, {"action": "attach_label", "cardId": "c1", "labelId": "l1"})
            )
            is None,
            "non-Trello tool passes": evaluate(
                ev("Bash", {"command": "ls"})
            )
            is None,
            "bad JSON passes": evaluate("{not json") is None,
        }
    finally:
        if os.path.exists(path):
            os.remove(path)
    failed = [label for label, ok in checks.items() if not ok]
    if failed:
        for label in failed:
            sys.stderr.write(f"FAILED: {label}\n")
        return 1
    print("needs-human-guard selftest passed")
    return 0


def main():
    if "--selftest" in sys.argv[1:]:
        return selftest()
    try:
        raw = sys.stdin.read()
    except Exception:
        return 0
    out = evaluate(raw)
    if out is not None:
        sys.stdout.write(json.dumps(out) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
