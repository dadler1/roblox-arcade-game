"""Compares Studio's script hashes with the repo's src/.

1. Run studio-hashes.luau with execute_luau (datamodel_type "Edit") and save its
   output to a text file.
2. python scripts/studio/compare-hashes.py <that file>

Prints each script that differs (name, Studio hash, repo hash) and a count.
Zero differing means the playtest will run the code in the repo.
"""

import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def repo_hash(path):
    data = open(path, "rb").read().replace(b"\r\n", b"\n")
    h = 0
    for b in data:
        h = (h * 31 + b) % 2147483629
    return "%d:%d" % (h, len(data))


def parse(text):
    """Turns the studio-hashes.luau output ("<root>/<path> <hash>:<length>" per line) into {name: value}."""
    studio = {}
    for line in text.splitlines():
        line = line.strip()
        if " " in line:
            name, value = line.rsplit(" ", 1)
            studio[name] = value
    return studio


def differences(studio):
    """The scripts whose Studio hash is not the repo's: a sorted list of (name, studio hash or None, repo hash)."""
    differ = []
    for root in ("shared", "server", "client"):
        base = os.path.join(ROOT, "src", root)
        for dirpath, _dirs, files in os.walk(base):
            for f in files:
                if not f.endswith(".luau"):
                    continue
                full = os.path.join(dirpath, f)
                rel = os.path.relpath(full, os.path.join(ROOT, "src")).replace("\\", "/")
                name = re.sub(r"\.(server|client)\.luau$|\.luau$", "", rel)
                mine = repo_hash(full)
                if studio.get(name) != mine:
                    differ.append((name, studio.get(name), mine))
    return sorted(differ)


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    studio = parse(open(sys.argv[1], encoding="utf-8").read())
    differ = differences(studio)
    for item in differ:
        print(item)
    print(len(differ), "differ")


if __name__ == "__main__":
    main()
