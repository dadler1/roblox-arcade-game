#!/usr/bin/env python3
"""Lint prose against the checkable rules of docs/ste-style.md (ASD-STE100 style).

Usage: python scripts/ste-lint.py <file.md> [...]    ("-" reads stdin)
       python scripts/ste-lint.py --selftest
Exit 0: no flags. Exit 1: flags found (printed as path:line: message).
It checks sentence length, paragraph length, modal words, contractions, Latin
abbreviations, semicolons, likely passive and progressive forms, and two clauses
joined by a comma and "and", "but" or "so". Text in code spans and double quotes
is exempt. It does not check the dictionary or the meaning. A line with
"ste-ignore" is skipped.
"""
import re
import sys

MAX_STEP = 20
MAX_SENTENCE = 25
MAX_PARAGRAPH = 6

MODALS = re.compile(r"\b(should|may|might|could|would|shall)\b", re.I)
CONTRACTION = re.compile(r"\b\w+(n't|'re|'ve|'ll|'d|'m)\b", re.I)
LATIN = re.compile(r"(\be\.g\.|\bi\.e\.|\betc\.|\bet al\.|&)", re.I)
PROGRESSIVE = re.compile(r"\b(is|are|was|were|am|been|being)\s+\w+ing\b", re.I)
PASSIVE = re.compile(
    r"\b(is|are|was|were|been|being|be)\s+"
    r"(\w+ed|done|made|run|given|shown|seen|written|taken|built|set|held|kept|"
    r"sent|found|left|put|read|chosen|known|gone)\b",
    re.I,
)
TWO_IDEAS = re.compile(
    r",\s+(and|but|so)\s+(it|you|i|we|they|he|she|this|that|there)\b",
    re.I,
)
WORD = re.compile(r"[A-Za-z0-9_'’-]+")


def clean(text):
    """Remove spans the rules do not cover: code, quotes, links, URLs, emphasis marks."""
    text = re.sub(r"`[^`]*`", "X", text)
    text = re.sub(r"\"[^\"\n]*\"|“[^”\n]*”", "X", text)
    text = re.sub(r"\[([^\]]*)\]\([^)]*\)", r"\1", text)
    text = re.sub(r"https?://\S+", "X", text)
    text = re.sub(r"[*_]{1,3}", "", text)
    return text


def blocks(lines):
    """Yield (first_line_number, is_step, text) for each paragraph or list item."""
    in_fence = False
    in_front = False
    cur = None
    out = []

    def flush():
        nonlocal cur
        if cur:
            out.append(cur)
        cur = None

    for i, raw in enumerate(lines, 1):
        line = raw.rstrip("\n")
        if i == 1 and line.strip() == "---":
            in_front = True
            continue
        if in_front:
            if line.strip() == "---":
                in_front = False
            continue
        if line.strip().startswith("```"):
            in_fence = not in_fence
            flush()
            continue
        if in_fence or "ste-ignore" in line:
            flush()
            continue
        s = line.strip()
        if not s or s.startswith("|") or s.startswith("#") or s == "---":
            flush()
            continue
        item = re.match(r"^(\d+[.)]|[-*+])\s+(.*)$", s)
        if item:
            flush()
            cur = [i, bool(re.match(r"\d", item.group(1))), item.group(2)]
            continue
        if cur:
            cur[2] += " " + s
        else:
            cur = [i, False, s]
    flush()
    return out


def lint_text(text, name="<text>"):
    flags = []
    for first, is_step, para in blocks(text.splitlines()):
        body = clean(para)
        sentences = [x for x in re.split(r"(?<=[.!?])\s+", body) if x.strip()]
        if len(sentences) > MAX_PARAGRAPH:
            flags.append((first, f"paragraph has {len(sentences)} sentences (max {MAX_PARAGRAPH})"))
        limit = MAX_STEP if is_step else MAX_SENTENCE
        for sent in sentences:
            n = len(WORD.findall(sent))
            if n > limit:
                flags.append((first, f"sentence has {n} words (max {limit}): {sent[:50]}..."))
        for rx, msg in (
            (MODALS, "modal word (use can, must or will)"),
            (CONTRACTION, "contraction (write the full words)"),
            (LATIN, "Latin abbreviation or ampersand"),
            (PROGRESSIVE, "progressive form (use the simple tense)"),
            (PASSIVE, "likely passive voice (name who does the action)"),
            (TWO_IDEAS, "two ideas in one sentence (make two sentences)"),
        ):
            for m in rx.finditer(body):
                flags.append((first, f"{msg}: '{m.group(0)}'"))
        if ";" in body:
            flags.append((first, "semicolon (use two sentences)"))
    return [f"{name}:{ln}: {msg}" for ln, msg in sorted(flags)]


def selftest():
    bad = "The scripts were pushed; we don't know e.g. what we should do. The tool is running now.\n"
    got = lint_text(bad)
    need = ["passive", "semicolon", "contraction", "Latin", "modal", "progressive"]
    for key in need:
        assert any(key in g for g in got), f"missing flag: {key}: {got}"
    long = "1. " + " ".join(["word"] * 21) + ".\n"
    assert any("max 20" in g for g in lint_text(long)), "step length"
    para = "Topic. " + " ".join(f"Sentence {x}." for x in "abcdef") + "\n"
    assert any("paragraph" in g for g in lint_text(para)), "paragraph length"
    good = "The verifier stops. Studio is behind git. The verifier asks the PO.\n"
    assert lint_text(good) == [], lint_text(good)
    skip = "We don't mind here. ste-ignore\n"
    assert lint_text(skip) == [], "ste-ignore"
    code = "Run `python don't.py` now.\n"
    assert lint_text(code) == [], lint_text(code)
    for two in (
        "It uses the Windows voice, so it costs nothing.\n",
        "Windows changes your speech into text, and you send it.\n",
        "It needs a key, but it has no context.\n",
    ):
        assert any("two ideas" in g for g in lint_text(two)), f"two ideas: {two}"
    one = "The hook checks words, length and the passive voice.\n"
    assert lint_text(one) == [], lint_text(one)
    quoted = 'Daniel wrote "you should do it now" in chat.\n'
    assert lint_text(quoted) == [], lint_text(quoted)
    curly = "The old reply said “we should wait” here.\n"
    assert lint_text(curly) == [], lint_text(curly)
    print("selftest ok")


def main(argv):
    if argv and argv[0] == "--selftest":
        selftest()
        return 0
    if not argv:
        print(__doc__)
        return 2
    total = 0
    for path in argv:
        if path == "-":
            text, name = sys.stdin.read(), "<stdin>"
        else:
            with open(path, encoding="utf-8") as fh:
                text, name = fh.read(), path
        found = lint_text(text, name)
        for line in found:
            print(line)
        total += len(found)
    print(f"{total} flag(s)")
    return 1 if total else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
