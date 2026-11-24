#!/usr/bin/env python3
"""SessionStart hook: tell every session which product-owner (PO) session is active.

Reads docs/product/active-po.json and prints one line into the new session's
context. Any error prints nothing (fail safe). Daniel's rule (2026-11-24): all
process decisions go to the active PO session, not to Daniel.

Test: python -I scripts/hooks/active-po.py --selftest
"""
import json
import os
import sys
import tempfile


def line_for(path):
    with open(path, encoding="utf-8") as fh:
        data = json.load(fh)
    sid = str(data.get("session_id") or "").strip()
    if not sid.startswith("local_"):
        return ""
    name = str(data.get("name") or "").strip()
    return (
        "Active product-owner session: %s (%s). Send process decisions to it with "
        "SendMessage (to = %s), not to Daniel. Ask Daniel only for a push, a publish, "
        "a live venue design edit, spend outside the plan, or a product choice only he can make. "
        "If you ARE that PO session, ignore this line." % (sid, name or "no name", sid)
    )


def main():
    try:
        root = os.environ.get("CLAUDE_PROJECT_DIR") or os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
        text = line_for(os.path.join(root, "docs", "product", "active-po.json"))
        if text:
            sys.stdout.write(text + "\n")
    except Exception:
        pass
    return 0


def selftest():
    tmp = tempfile.mkdtemp(prefix="active-po-")
    good = os.path.join(tmp, "good.json")
    bad = os.path.join(tmp, "bad.json")
    with open(good, "w", encoding="utf-8") as fh:
        json.dump({"session_id": "local_abc", "name": "PO"}, fh)
    with open(bad, "w", encoding="utf-8") as fh:
        json.dump({"session_id": "nope"}, fh)
    ok = "local_abc" in line_for(good) and line_for(bad) == ""
    print("active-po selftest " + ("passed" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    if len(sys.argv) > 1 and sys.argv[1] == "--selftest":
        sys.exit(selftest())
    sys.exit(main())
