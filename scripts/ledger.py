"""Reads the requirements ledger (docs/product/ledger.json). Read-only; edit the JSON with the Edit tool.

    python scripts/ledger.py summary          # counts by status and lane, next id
    python scripts/ledger.py sweep            # every requirement not yet verified, with what is missing
    python scripts/ledger.py show R-0001 ...  # one entry in full
    python scripts/ledger.py wave R-0001 ...  # one line per requirement, for a digest or a brief
The `lune run tests/run ledger` spec checks the schema; this script only prints.
"""

import json
import sys
from datetime import date
from pathlib import Path

STALE_DAYS = 3  # a requirement still new or clarified after this many days is flagged by `sweep`
ROOT = Path(__file__).resolve().parents[1]
LEDGER = ROOT / "docs" / "product" / "ledger.json"
ORDER = ["new", "clarified", "ticketed", "built", "verified", "wontfix"]


def load():
    return json.loads(LEDGER.read_text(encoding="utf-8"))


def summary(data):
    reqs = data["requirements"]
    print("requirements:", len(reqs), "| next id:", "R-%04d" % data["nextId"], "| tickets:", len(data["tickets"]))
    for status in ORDER:
        ids = [r["id"] for r in reqs if r["status"] == status]
        if ids:
            print("%-9s %2d  %s" % (status, len(ids), " ".join(ids)))
    print("by lane:", ", ".join("%s %d" % (lane, sum(1 for r in reqs if r["lane"] == lane)) for lane in data["lanes"]))


def sweep(data):
    open_reqs = [r for r in data["requirements"] if r["status"] not in ("verified", "wontfix")]
    print(len(open_reqs), "requirements are not verified (no evidence from the verifier lane):")
    stale = []
    for r in open_reqs:
        gaps = []
        if not r["criteria"]:
            gaps.append("no acceptance criteria")
        if not r["tickets"]:
            gaps.append("no ticket")
        if r["status"] == "built":
            gaps.append("built, waiting for the verifier")
        age = age_days(r)
        if r["status"] in ("new", "clarified") and age is not None and age > STALE_DAYS:
            gaps.append("STALE: %d days without a ticket" % age)
            stale.append(r["id"])
        print("%s %-9s %-11s %s" % (r["id"], r["status"], r["lane"], "; ".join(gaps) or "in flight"))
    if stale:
        print("\nSTALE (new or clarified for more than %d days, so Daniel's request has no ticket): %s" % (STALE_DAYS, " ".join(stale)))
        print("Ticket each one, or ask Daniel to park or drop it, before the next wave.")


def age_days(r):
    try:
        return (date.today() - date.fromisoformat(r["date"])).days
    except (KeyError, ValueError):
        return None


def line(r):
    return "%s [%s, %s] %s | tickets: %s" % (r["id"], r["status"], r["lane"], r["words"][:70].replace("\n", " "), ", ".join(r["tickets"]) or "-")


def main(argv):
    if not argv:
        print(__doc__)
        return 2
    data = load()
    by_id = {r["id"]: r for r in data["requirements"]}
    cmd, rest = argv[0], argv[1:]
    if cmd == "summary":
        summary(data)
    elif cmd == "sweep":
        sweep(data)
    elif cmd in ("show", "wave"):
        for rid in rest:
            if rid not in by_id:
                print("unknown id", rid)
                return 1
            print(json.dumps(by_id[rid], indent=2, ensure_ascii=False) if cmd == "show" else line(by_id[rid]))
    else:
        print(__doc__)
        return 2
    return 0


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    sys.exit(main(sys.argv[1:]))
