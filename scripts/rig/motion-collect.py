"""Collects a motion recording's frames (rig phase P1) without the receiver running.

    python scripts/rig/motion-collect.py <run> <beat> "<header line of motion.luau's MODE read answer>"

The header looks like
    # motion shop | t0=1794964261165 (epoch ms) | seconds=5.11 | requested=76 | frames=76 | fps=15.1 | ... | firstId=305 | lastId=380 | ...
Copies the engine's capture PNGs to reports/<date>/<run>/motion/<beat>/frame-NNNN.png and writes frames.json there.
Same code as the receiver's /motion/finish route (tools/rbxtest/python/report-receiver.py).
It accepts up to MAX_SKIPPED_NUMBERS skipped capture file numbers and ignores a capture taken after the recording ends (the selftest of
the receiver covers both: `python tools/rbxtest/python/report-receiver.py selftest`).
"""

import importlib.util
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def load_receiver():
    spec = importlib.util.spec_from_file_location("report_receiver", os.path.join(ROOT, "tools", "rbxtest", "python", "report-receiver.py"))
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def parse_header(text):
    def num(key, kind=int):
        m = re.search(r"%s=(-?[\d.]+)" % key, text)
        if not m:
            sys.exit("header has no %s=" % key)
        return kind(m.group(1))

    return {
        "t0_ms": num("t0"),
        "seconds": num("seconds", float),
        "frames": num("frames"),
        "first_id": num("firstId"),
        "last_id": num("lastId"),
    }


def main():
    if len(sys.argv) != 4:
        sys.exit(__doc__)
    run, beat, header = sys.argv[1:4]
    receiver = load_receiver()
    if not receiver.safe_name(run) or not receiver.safe_name(beat):
        sys.exit("run and beat must be plain names")
    try:
        print(receiver.collect_motion(run, beat, **parse_header(header)))
    except ValueError as e:
        sys.exit("motion collect failed: %s" % e)


if __name__ == "__main__":
    main()
