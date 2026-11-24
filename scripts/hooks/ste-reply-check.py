#!/usr/bin/env python3
"""Stop hook: lint Claude's reply against docs/ste-style.md (ASD-STE100 style).

Claude Code runs this hook when a turn ends and sends a JSON object on stdin.
The hook reads the reply text, runs the checks of scripts/ste-lint.py, and
asks Claude to rewrite the reply when the lint finds flags.

Exit 0 and no output: the reply passes, or the hook cannot read it.
Exit 0 and a JSON "block" decision: Claude must fix the flags first.
The hook blocks only once for each turn (stop_hook_active), so it cannot loop.
"""
import importlib.util
import json
import os
import sys

MAX_SHOWN = 10


def load_lint():
    here = os.path.dirname(os.path.abspath(__file__))
    path = os.path.join(here, "..", "ste-lint.py")
    spec = importlib.util.spec_from_file_location("ste_lint", path)
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    return mod


def text_of(content):
    if isinstance(content, str):
        return content
    parts = []
    for block in content or []:
        if isinstance(block, dict) and block.get("type") == "text":
            parts.append(block.get("text", ""))
    return "\n\n".join(parts)


def reply_from_transcript(path):
    """Text of the assistant messages after the last real user message."""
    texts = []
    try:
        with open(path, encoding="utf-8") as fh:
            for raw in fh:
                try:
                    row = json.loads(raw)
                except ValueError:
                    continue
                kind = row.get("type")
                msg = row.get("message") or {}
                if kind == "user":
                    content = msg.get("content")
                    is_result = isinstance(content, list) and any(
                        isinstance(b, dict) and b.get("type") == "tool_result" for b in content
                    )
                    if not is_result:
                        texts = []
                elif kind == "assistant":
                    t = text_of(msg.get("content"))
                    if t.strip():
                        texts.append(t)
    except OSError:
        return ""
    return "\n\n".join(texts)


def main():
    try:
        data = json.load(sys.stdin)
    except ValueError:
        return 0
    if data.get("stop_hook_active"):
        return 0
    text = data.get("last_assistant_message") or ""
    if not text and data.get("transcript_path"):
        text = reply_from_transcript(data["transcript_path"])
    if not text.strip():
        return 0
    lint = load_lint()
    flags = lint.lint_text(text, "reply")
    if not flags:
        return 0
    shown = flags[:MAX_SHOWN]
    more = len(flags) - len(shown)
    lines = ["Your last reply broke the STE rules (docs/ste-style.md). Rewrite it in STE now."]
    lines += shown
    if more > 0:
        lines.append(f"... and {more} more flag(s).")
    lines.append("Keep code, paths, ids and quotes exact. Do not mention this check unless Daniel asks.")
    print(json.dumps({"decision": "block", "reason": "\n".join(lines)}))
    return 0


if __name__ == "__main__":
    sys.exit(main())
