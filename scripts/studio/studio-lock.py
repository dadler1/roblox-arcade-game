"""Studio lock: one session or agent at a time uses Roblox Studio.

    python scripts/studio/studio-lock.py status
    python scripts/studio/studio-lock.py acquire <owner> <purpose>
    python scripts/studio/studio-lock.py acquire <owner> --wait 600 <purpose>   # block until free (one call, no polling turns)
    python scripts/studio/studio-lock.py release <owner>

The lock is the file .studio.lock in the repo root (git-ignored by *.lock).
Every session shares that folder, so it works across sessions. A lock older
than STALE_MINUTES counts as free, in case its owner crashed.
Hold the lock for one stretch of at most HOLD_MINUTES (a check, a screenshot set), then release; never across a long
task. With --wait the script polls every 5 s inside one call, so a session spends one turn waiting, not dozens.

`status` shows the holder, the purpose, the age and the queue (sessions waiting with --wait, first come first served,
kept in .studio-queue.lock). A hold past HOLD_MINUTES is flagged OVERLONG (nothing is killed); past ALERT_MINUTES the
product owner tells Daniel (docs/product/README.md, Studio queue).
Exit codes: 0 ok, 1 held by someone else (after the wait, if one was given), 2 bad arguments.
"""

import json
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
LOCK = ROOT / ".studio.lock"
QUEUE = ROOT / ".studio-queue.lock"
STALE_MINUTES = 120
HOLD_MINUTES = 5
ALERT_MINUTES = 15
POLL_SECONDS = 5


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


def read_queue():
    """Waiting sessions, oldest first. An entry past its own `until` belongs to a crashed waiter and is dropped."""
    try:
        items = json.loads(QUEUE.read_text(encoding="utf-8"))
    except (OSError, ValueError):
        return []
    now = time.time()
    items = [i for i in items if isinstance(i, dict) and i.get("until", 0) > now]
    return sorted(items, key=lambda i: i.get("since", 0))


def write_queue(items):
    if items:
        QUEUE.write_text(json.dumps(items), encoding="utf-8")
    else:
        QUEUE.unlink(missing_ok=True)


def join_queue(owner, purpose, wait):
    items = [i for i in read_queue() if i.get("owner") != owner]
    items.append({"owner": owner, "purpose": purpose, "since": time.time(), "until": time.time() + wait + 60})
    write_queue(items)


def leave_queue(owner):
    write_queue([i for i in read_queue() if i.get("owner") != owner])


def describe(data):
    flag = ""
    if data["age"] >= ALERT_MINUTES:
        flag = f" [OVERLONG: past {ALERT_MINUTES} min, tell Daniel]"
    elif data["age"] >= HOLD_MINUTES:
        flag = f" [OVERLONG: past the {HOLD_MINUTES}-minute stretch]"
    return f"held by {data['owner']} for {data['age']} min: {data['purpose']}{flag}"


def status(holder):
    print(describe(holder) if holder else "free")
    queue = read_queue()
    if not queue:
        print("queue: empty")
        return
    print(f"queue: {len(queue)} waiting")
    now = time.time()
    for position, item in enumerate(queue, 1):
        print(f"  {position}. {item['owner']} waiting {round((now - item['since']) / 60)} min: {item['purpose']}")


def my_turn(owner):
    queue = read_queue()
    return not queue or queue[0].get("owner") == owner


def main(argv):
    command = argv[1] if len(argv) > 1 else "status"
    holder = read()
    if command == "status":
        status(holder)
        return 0
    owner = argv[2] if len(argv) > 2 else ""
    if not owner:
        print("owner required")
        return 2
    if command == "acquire":
        rest = argv[3:]
        wait = 0
        if "--wait" in rest:
            at = rest.index("--wait")
            try:
                wait = int(rest[at + 1])
            except (IndexError, ValueError):
                print("--wait needs a number of seconds")
                return 2
            rest = rest[:at] + rest[at + 2 :]
        purpose = " ".join(rest) or "unspecified"
        deadline = time.time() + wait
        if wait and holder and holder["owner"] != owner:
            join_queue(owner, purpose, wait)
        while True:
            holder = read()
            blocked = holder is not None and holder["owner"] != owner
            queued = not my_turn(owner)
            if not blocked and not queued:
                break
            if time.time() >= deadline:
                break
            time.sleep(POLL_SECONDS)
        if wait:
            leave_queue(owner)
        if blocked:
            print(describe(holder))
            return 1
        if queued:
            print(f"{read_queue()[0]['owner']} is next in the queue (use --wait to join it)")
            return 1
        LOCK.write_text(json.dumps({"owner": owner, "purpose": purpose, "started": time.time()}), encoding="utf-8")
        print(f"acquired by {owner}")
        return 0
    if command == "release":
        if holder and holder["owner"] != owner:
            print(describe(holder))
            return 1
        LOCK.unlink(missing_ok=True)
        leave_queue(owner)
        print("released")
        return 0
    print("unknown command")
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
