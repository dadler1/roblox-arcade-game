"""Studio lock: one session or agent at a time uses Roblox Studio.

    python scripts/studio/studio-lock.py status
    python scripts/studio/studio-lock.py acquire <owner> <purpose>
    python scripts/studio/studio-lock.py release <owner>

The lock is the file .studio.lock in the repo root (git-ignored by *.lock).
Every session shares that folder, so it works across sessions. A lock older
than STALE_MINUTES counts as free, in case its owner crashed.
Exit codes: 0 ok, 1 held by someone else.
"""

import json
import sys
import time
from pathlib import Path

LOCK = Path(__file__).resolve().parents[2] / ".studio.lock"
STALE_MINUTES = 120


def read():
    try:
        data = json.loads(LOCK.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return None
    age = (time.time() - data.get("started", 0)) / 60
    if age > STALE_MINUTES:
        return None
    data["age"] = round(age)
    return data


def describe(data):
    return f"held by {data['owner']} for {data['age']} min: {data['purpose']}"


def main(argv):
    command = argv[1] if len(argv) > 1 else "status"
    holder = read()
    if command == "status":
        print(describe(holder) if holder else "free")
        return 0
    owner = argv[2] if len(argv) > 2 else ""
    if not owner:
        print("owner required")
        return 2
    if command == "acquire":
        if holder and holder["owner"] != owner:
            print(describe(holder))
            return 1
        purpose = " ".join(argv[3:]) or "unspecified"
        LOCK.write_text(json.dumps({"owner": owner, "purpose": purpose, "started": time.time()}), encoding="utf-8")
        print(f"acquired by {owner}")
        return 0
    if command == "release":
        if holder and holder["owner"] != owner:
            print(describe(holder))
            return 1
        LOCK.unlink(missing_ok=True)
        print("released")
        return 0
    print("unknown command")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
