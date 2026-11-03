"""Writes the per-agent slices of the two big shared docs, so an agent reads only its own part (token care, 2026-11-03).

    python scripts/split-agent-docs.py          # rewrite docs/quality-lessons/<agent>.md and docs/trends/<agent>.md
    python scripts/split-agent-docs.py --check  # exit 1 if a slice is out of date (the agentdocs spec does the same in Lune)

Masters (edit these, never the slices):
  docs/quality-lessons.md  a table; the "Applies to" column names the agents a row is for ("every agent" = all of them)
  docs/trends.md           its header and the "## Guidance per agent" block (one "**agent** - text" paragraph each)
Run it after adding a lessons row or after market-researcher rewrites the trends brief.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
AGENTS = ["game-designer", "ui-designer", "economy-analyst", "ui-reviewer", "playtester", "code-reviewer", "market-researcher", "card-pipeline"]


def read(path):
    return (ROOT / path).read_text(encoding="utf-8").replace("\r\n", "\n")


def lessons():
    text = read("docs/quality-lessons.md")
    lines = text.split("\n")
    rows = [l for l in lines if re.match(r"\| \d{4}-\d{2}-\d{2} \|", l)]
    head = next(l for l in lines if l.startswith("| Date |"))
    sep = lines[lines.index(head) + 1]
    out = {}
    for agent in AGENTS:
        mine = []
        for row in rows:
            cells = [c.strip() for c in row.strip().strip("|").split(" | ")]
            applies = cells[-2].lower() if len(cells) >= 2 else ""
            if "every agent" in applies or f"`{agent}`" in applies or agent in applies:
                mine.append(row)
        body = (
            f"# Quality lessons for {agent}\n\n"
            "Generated from `docs/quality-lessons.md` by `python scripts/split-agent-docs.py`: do not edit here. "
            "Only the rows that name you (or every agent) are listed; the master has all of them.\n\n"
            f"{head}\n{sep}\n" + "\n".join(mine) + "\n"
        )
        out[f"docs/quality-lessons/{agent}.md"] = body
    return out


def trends():
    text = read("docs/trends.md")
    lines = text.split("\n")
    header = []
    for l in lines[1:]:
        if l.startswith("## "):
            break
        header.append(l)
    title = lines[0]
    block = text.split("## Guidance per agent\n", 1)[1].split("\n## ", 1)[0]
    paras = [p for p in block.split("\n") if p.startswith("**")]
    out = {}
    for agent in AGENTS:
        mine = [p for p in paras if p.startswith(f"**{agent}**")]
        body = (
            f"{title} (for {agent})\n"
            + "\n".join(header).rstrip()
            + "\n\nGenerated from `docs/trends.md` by `python scripts/split-agent-docs.py`: do not edit here. "
            "The full brief (trends, rejected trends, policy watch, the cosmetics and pets block, sources) is `docs/trends.md`; "
            "read a section of it only when your task needs it.\n\n## Your guidance\n"
            + ("\n".join(mine) if mine else "(none for this agent: read `docs/trends.md` header only)")
            + "\n"
        )
        out[f"docs/trends/{agent}.md"] = body
    return out


def main(argv):
    wanted = {**lessons(), **trends()}
    stale = []
    for rel, body in wanted.items():
        path = ROOT / rel
        current = path.read_text(encoding="utf-8").replace("\r\n", "\n") if path.exists() else None
        if current != body:
            stale.append(rel)
            if "--check" not in argv:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(body, encoding="utf-8", newline="\n")
    if "--check" in argv:
        for rel in stale:
            print("out of date:", rel)
        return 1 if stale else 0
    print(f"wrote {len(stale)} of {len(wanted)} slices")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
