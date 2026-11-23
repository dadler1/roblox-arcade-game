"""Drafts the close-out Backlog cards for a verifier report. Prints; never calls Trello and never writes a file.

    python scripts/po/closeout-drafts.py docs/reviews/<wave>-verify.md
    python scripts/po/closeout-drafts.py <report> --trello-map docs/product/trello-map.json
    python scripts/po/closeout-drafts.py selftest            (uses tests/fixtures/closeout/*.md)

Reads the report's "Outstanding items" bullets (and its findings table: a finding that no bullet names as
"finding N" gets a draft of its own), docs/product/trello-map.json (requirement card links) and prints one
draft per item, following the Close-out rule in docs/workflow.md and .claude/skills/po-closeout/SKILL.md:

  - a short card name (a human-only task gets the label `Needs Human` and a plain title, no `Daniel:` prefix);
  - a description: steps, "Done when", the report path, the requirement ids;
  - builder / verifier / human-only (a guess from the wording: the PO confirms);
  - for every existing Backlog card the item names ("Backlog 300"), a suggested `[Game]` comment, because the
    rule is to comment on an existing card instead of duplicating it.

The PO confirms each draft, checks the board (trelloSearch, or list_by_list on the Backlog with a small limit;
never list_by_board) and posts. Exit 0; 2 when the report has no "Outstanding items" section; 64 usage.
"""

import json
import os
import re
import sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
DEFAULT_MAP = os.path.join(ROOT, "docs", "product", "trello-map.json")
MAX_TITLE = 60
GENERIC = {"finding", "findings", "rehearsal", "stretch", "console", "studio", "report", "phase", "client", "server", "second", "needed", "prepare", "tournament"}

# Decision (2026-11-23): human-only detection stays a wording heuristic. The PO confirms every draft, so a
# wrong guess costs one edit. A name at the start, or in a closing "(Daniel)" or "(human)", counts as human-only.
HUMAN_START = re.compile(r"^(optional:\s*)?(daniel|brandon)\b|^real (keyboard|gamepad|touch)|\((daniel|brandon)\)\s*\.?$", re.I)
HUMAN_CUE = re.compile(r"\bhuman\)|\ba human\b|\bdaniel (saves|publishes|walks|looks|decides)\b", re.I)
BUILDER_CUE = re.compile(r"\b(fix|make|investigate|move|release|block|stand|give|add|cover|replace|cite|spec|clean ?up|filter|polish)\b", re.I)
VERIFIER_CUE = re.compile(r"\b(re-?run|verify|verifier|check in studio|re-?check)\b", re.I)


def read(path):
    with open(path, encoding="utf-8") as handle:
        return handle.read().replace("\r\n", "\n")


def section(text, heading_start):
    """The body of the first '## <heading_start>...' section, up to the next '## '."""
    match = re.search(r"(?m)^## " + re.escape(heading_start) + r"[^\n]*\n(.*?)(?=^## |\Z)", text, re.S)
    return match.group(1) if match else None


def bullets(body):
    """Top-level bullets of a section; indented continuation lines are joined to their bullet."""
    items = []
    for line in body.split("\n"):
        if re.match(r"^[-*] ", line):
            items.append(line[2:].strip())
        elif items and line.startswith("  ") and line.strip():
            items[-1] += " " + line.strip()
    return items


def table_rows(body):
    """[(header cells, row cells)] for every pipe-table data row of a section."""
    rows = []
    header = None
    for line in body.split("\n"):
        if not line.startswith("|"):
            header = None
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if header is None:
            header = cells
        elif not all(re.fullmatch(r":?-+:?", c) for c in cells):
            rows.append((header, cells))
    return rows


def clean(text):
    return re.sub(r"\s+", " ", text.replace("`", "").replace("**", "")).strip()


def short_title(text):
    t = clean(text).rstrip(".")
    t = re.sub(r"^Optional:\s*", "", t, flags=re.I)
    cut = re.split(r":|;| \(", t, maxsplit=1)[0]
    if len(cut) > MAX_TITLE:
        commas = [m.start() for m in re.finditer(",", cut) if 20 <= m.start() <= MAX_TITLE]
        cut = cut[: commas[0]] if commas else cut[: MAX_TITLE + 1].rsplit(" ", 1)[0]
    cut = re.sub(r"(\s+(and|or|the|a|of|to|so))+$", "", cut.strip(" ,"))
    cut = cut[:1].upper() + cut[1:]
    return cut or t[:MAX_TITLE]


def classify(text):
    t = clean(text)
    if HUMAN_START.search(t) or HUMAN_CUE.search(t):
        return "human-only"
    if BUILDER_CUE.search(t):
        return "builder"
    if VERIFIER_CUE.search(t):
        return "verifier"
    return "builder"


def done_when(text, kind):
    t = clean(text).lower()
    if "compare-hashes" in t or "0 differ" in t:
        return "compare-hashes.py reports 0 differ against the published place (the human publishes, then a verifier re-checks)."
    if kind == "human-only":
        return "the person has done it and said so on this card ([Game] comments only from this project); a verifier cites any evidence."
    if re.search(r"\bspec\b", t):
        return "a spec that covers it passes (lune run tests/run <name>) and the engine check named in the item passes."
    if re.search(r"rehearsal|row|stretch|phase", t):
        return "the rehearsal row or phase named in the item passes in a verifier run."
    if "test tab" in t or "two real" in t:
        return "a run on the Studio Test tab is reported on the card."
    return "TODO the PO names the closing check (a spec, an audit script, a rehearsal row, a reviewer rubric line or the Studio steps)."


def steps(text):
    pieces = [clean(p).rstrip(".") for p in re.split(r";\s+(?![^(]*\))", clean(text)) if clean(p)]
    return pieces or [clean(text)]


def req_map(text):
    """Backlog number -> requirement ids, from the Result table rows that name that Backlog number."""
    mapping = {}
    body = section(text, "Result") or ""
    for _header, cells in table_rows(body):
        row = " ".join(cells)
        ids = re.findall(r"R-\d{4}", cells[0] if cells else "")
        for number in re.findall(r"Backlog (\d+)", row):
            for rid in ids:
                mapping.setdefault(number, [])
                if rid not in mapping[number]:
                    mapping[number].append(rid)
    return mapping


def result_rows(text):
    """[(requirement ids of the row's first cell, set of lowercase words of the row)] from the Result table."""
    rows = []
    for _header, cells in table_rows(section(text, "Result") or ""):
        ids = re.findall(r"R-\d{4}", cells[0] if cells else "")
        if ids:
            rows.append((ids, set(re.findall(r"[a-z][a-z0-9_]{5,}", " ".join(cells).lower().replace("`", "")))))
    return rows


def infer_ids(raw, rows):
    """Requirement ids for an item that names none: the one Result row that holds a word of the item that no other row holds."""
    words = set(re.findall(r"[a-z][a-z0-9_]{5,}", raw.lower().replace("`", "")))
    hits = []
    for ids, row_words in rows:
        others = set().union(*[w for i, w in rows if i != ids]) if len(rows) > 1 else set()
        shared = ((words & row_words) - others) - GENERIC
        if len(shared) >= 2 or any("_" in w for w in shared):
            hits.extend(i for i in ids if i not in hits)
    return hits if len(hits) == 1 else []


def build_drafts(text, report_path, trello_map):
    """Pure: the report text -> a list of draft dicts, or None when there is no Outstanding items section."""
    body = section(text, "Outstanding items")
    if body is None:
        return None
    report_ids = sorted(set(re.findall(r"R-\d{4}", text)))
    by_backlog = req_map(text)
    rows = result_rows(text)
    cards = (trello_map or {}).get("cards", {})
    drafts = []
    named_findings = set()

    def make(origin, raw):
        kind = classify(raw)
        ids = sorted(set(re.findall(r"R-\d{4}", raw)))
        for number in re.findall(r"Backlog (\d+)", raw):
            for rid in by_backlog.get(number, []):
                if rid not in ids:
                    ids.append(rid)
        guessed = False
        if not ids:
            ids = infer_ids(raw, rows)
            guessed = bool(ids)
        if not ids and len(report_ids) == 1:
            ids, guessed = report_ids, True
        existing = sorted(set(re.findall(r"Backlog (\d+)", raw)), key=int)
        return {
            "origin": origin,
            "text": clean(raw),
            "kind": kind,
            "title": short_title(raw),
            "label": "Needs Human" if kind == "human-only" else None,
            "steps": steps(raw),
            "done_when": done_when(raw, kind),
            "report": report_path,
            "reqs": ids,
            "reqs_guessed": guessed,
            "report_reqs": report_ids,
            "req_cards": {rid: "https://trello.com/c/" + cards[rid]["short"] for rid in ids if rid in cards and cards[rid].get("short")},
            "existing": existing,
            "findings": sorted(set(int(n) for n in re.findall(r"finding (\d+)", raw, re.I))),
        }

    for n, raw in enumerate(bullets(body), 1):
        draft = make("Outstanding items #%d" % n, raw)
        named_findings.update(draft["findings"])
        drafts.append(draft)

    findings = section(text, "Findings")
    if findings:
        for header, cells in table_rows(findings):
            if not cells or not re.fullmatch(r"\d+", cells[0]):
                continue
            number = int(cells[0])
            if number in named_findings:
                continue
            lowered = [h.lower() for h in header]
            seen = cells[lowered.index("what was seen")] if "what was seen" in lowered else max(cells, key=len)
            where = cells[lowered.index("where")] if "where" in lowered else ""
            draft = make("Findings table #%d (no Outstanding items bullet names it: check it is not covered above)" % number, seen)
            if "req" in lowered and re.search(r"R-\d{4}", cells[lowered.index("req")]):
                for rid in re.findall(r"R-\d{4}", cells[lowered.index("req")]):
                    if rid not in draft["reqs"]:
                        draft["reqs"].append(rid)
                        draft["reqs_guessed"] = False
            if where:
                draft["text"] += " Where: " + clean(where)
            drafts.append(draft)
    return drafts


def comment_text(draft):
    body = draft["text"]
    if len(body) > 220:
        body = body[:217].rsplit(" ", 1)[0] + "..."
    ids = (" Requirements: " + ", ".join(draft["reqs"]) + ".") if draft["reqs"] and not draft["reqs_guessed"] else ""
    return '[Game] The verifier report %s lists this as outstanding: "%s".%s See the report for the evidence. (Comment only; no duplicate card made.)' % (draft["report"], body, ids)


def render(drafts, report_path):
    out = []
    out.append("Close-out drafts for %s: %d item%s. DRAFTS ONLY: nothing was posted to Trello and nothing was written." % (report_path, len(drafts), "" if len(drafts) == 1 else "s"))
    out.append("Before posting: trelloSearch / list_by_list (small limit) for an existing card; comment on it instead of duplicating.")
    for n, d in enumerate(drafts, 1):
        out.append("")
        out.append("=== Draft %d: %s [%s]" % (n, d["title"], d["kind"]))
        out.append("From: %s" % d["origin"])
        if d["existing"]:
            out.append("Action: COMMENT on existing Backlog card %s (create a card only for any part of the item that is not on it)" % ", ".join(d["existing"]))
        else:
            out.append("Action: CREATE a Backlog card (no existing card number in the item; search first)")
        out.append("Label: %s" % (d["label"] or "(none) - a builder or verifier item"))
        if d["kind"] == "human-only":
            out.append("Title: %s   (plain title, no `Daniel:` prefix; steps in the description before the label goes on)" % d["title"])
        else:
            out.append("Title: %s" % d["title"])
        out.append("Description:")
        for i, step in enumerate(d["steps"], 1):
            out.append("  %d. %s" % (i, step))
        out.append("  Done when: %s" % d["done_when"])
        out.append("  Report: %s" % d["report"])
        if d["reqs"]:
            suffix = " (not named in the item: inferred from the report's Result table, confirm)" if d["reqs_guessed"] else ""
            cards = "".join("; requirement card %s: %s" % (rid, link) for rid, link in d["req_cards"].items())
            out.append("  Requirements: %s%s%s" % (", ".join(d["reqs"]), suffix, cards))
        else:
            out.append("  Requirements: none named in the item (the report covers %s): add the right id" % (", ".join(d["report_reqs"]) or "none"))
        for number in d["existing"]:
            out.append("Suggested comment for card %s:" % number)
            out.append("  " + comment_text(d))
    return "\n".join(out)


def main(argv):
    if len(argv) >= 2 and argv[1] == "selftest":
        return selftest()
    args = argv[1:]
    trello_map_path = DEFAULT_MAP
    if "--trello-map" in args:
        i = args.index("--trello-map")
        if i + 1 >= len(args):
            sys.stderr.write(__doc__)
            return 64
        trello_map_path = args[i + 1]
        del args[i : i + 2]
    if len(args) != 1 or args[0].startswith("-"):
        sys.stderr.write(__doc__)
        return 64
    try:
        text = read(args[0])
    except OSError as e:
        sys.stderr.write("cannot read %s: %s\n" % (args[0], e))
        return 64
    try:
        trello_map = json.loads(read(trello_map_path))
    except (OSError, ValueError):
        trello_map = {}
    path = os.path.relpath(os.path.abspath(args[0]), ROOT).replace("\\", "/")
    if path.startswith(".."):
        path = args[0].replace("\\", "/")
    drafts = build_drafts(text, path, trello_map)
    if drafts is None:
        sys.stderr.write('%s has no "Outstanding items" section; nothing to draft.\n' % args[0])
        return 2
    print(render(drafts, path))
    return 0


# ---------------------------------------------------------------------------------------------
# Selftest on fixtures copied from docs/reviews/1118-rerun-verify.md and bumper-fixes-verify.md.


def selftest():
    failures = []

    def check(label, ok):
        if not ok:
            failures.append(label)

    fixtures = os.path.join(ROOT, "tests", "fixtures", "closeout")
    trello_map = {"cards": {"R-0044": {"card": "x", "short": "TcJU8qMZ"}}}

    rerun = build_drafts(read(os.path.join(fixtures, "1118-rerun-verify.md")), "docs/reviews/1118-rerun-verify.md", trello_map)
    check("rerun: 8 outstanding bullets + 1 uncovered finding = 9 drafts", rerun is not None and len(rerun) == 9)
    if rerun and len(rerun) == 9:
        check("rerun #1 is a human-only publish task naming card 300 and R-0026", rerun[0]["kind"] == "human-only" and rerun[0]["existing"] == ["300"] and rerun[0]["reqs"] == ["R-0026"] and rerun[0]["label"] == "Needs Human")
        check("rerun #1 done-when is the hash check", "0 differ" in rerun[0]["done_when"])
        check("rerun #2 comments on 282 and 298 and gets R-0026 and R-0051 from the Result rows", rerun[1]["existing"] == ["282", "298"] and rerun[1]["reqs"] == ["R-0026", "R-0051"])
        check("rerun #3 (bounce finding) is a builder item that names finding 1", rerun[2]["kind"] == "builder" and rerun[2]["findings"] == [1] and rerun[2]["label"] is None)
        check("rerun #7 (real input) is human-only", rerun[6]["kind"] == "human-only")
        check("rerun #3 to #5 are inferred as R-0044 from the Result table; process items #6 and #9 are left without an id", all(rerun[i]["reqs"] == ["R-0044"] and rerun[i]["reqs_guessed"] for i in (2, 3, 4)) and rerun[5]["reqs"] == [] and rerun[8]["reqs"] == [])
        check("rerun #8 (flash-safety source) names R-0051", rerun[7]["reqs"] == ["R-0051"])
        check("rerun: the one uncovered finding (#5, the stretch length) becomes draft 9", "Findings table #5" in rerun[8]["origin"])
        check("titles are short", all(0 < len(d["title"]) <= MAX_TITLE for d in rerun))
        check("a human-only title has no Daniel: prefix", all(not d["title"].lower().startswith("daniel:") for d in rerun))

    bumper = build_drafts(read(os.path.join(fixtures, "bumper-fixes-verify.md")), "docs/reviews/bumper-fixes-verify.md", trello_map)
    check("bumper: 6 bullets + 3 findings none of them names = 9 drafts", bumper is not None and len(bumper) == 9)
    if bumper and len(bumper) == 9:
        check("bumper #1 is human-only and R-0044 has its requirement card link", bumper[0]["kind"] == "human-only" and bumper[0]["req_cards"] == {"R-0044": "https://trello.com/c/TcJU8qMZ"})
        check("bumper #3 and #4 are human-only", bumper[2]["kind"] == "human-only" and bumper[3]["kind"] == "human-only")
        check("bumper #5 names 317 and 318 and is a builder item", bumper[4]["existing"] == ["317", "318"] and bumper[4]["kind"] == "builder")
        check("bumper #5's requirement defaults to the report's only id", bumper[4]["reqs"] == ["R-0044"] and bumper[4]["reqs_guessed"])
    text = render(bumper or [], "docs/reviews/bumper-fixes-verify.md")
    check("render says drafts only and prints the [Game] comment for card 317", "DRAFTS ONLY" in text and "Suggested comment for card 317:" in text and "  [Game] The verifier report docs/reviews/bumper-fixes-verify.md" in text)
    check("render never claims to have posted", "posted to Trello" in text and "was posted" not in text.replace("nothing was posted", ""))

    check("no Outstanding items section: None", build_drafts("# t\n\n## Result\n\n| a |\n|---|\n| b |\n", "x.md", {}) is None)
    check("title cut", short_title("Daniel publishes the place so published equals git, then `compare-hashes.py` 0 differ (R-0026 AC15; Backlog 300).") == "Daniel publishes the place so published equals git")
    check("classify: spec work is builder, a re-run is verifier", classify("Add a spec for it") == "builder" and classify("Re-run the phase in a fresh stretch") == "verifier")

    check("classify: a closing (Daniel) or (human) marks a human-only item", classify("Publish the place (Daniel)") == "human-only" and classify("Publish the place") == "builder")

    print("selftest FAILED: " + ", ".join(failures) if failures else "selftest passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
