# Writing for Daniel: ASD-STE100 style

Daniel asked on 2026-11-23 for all updates to him in Simplified Technical English (ASD-STE100). This file is the one source of the rules. `CLAUDE.md`, the output style `STE` (`.claude/output-styles/ste.md`) and the memory entry point here.

**Limit.** We do not have the licensed ASD-STE100 dictionary. These rules come from the published writing rules, from memory. No tool certifies the result. `scripts/ste-lint.py` checks only the rules that a program can check.

## Where the rules apply

- Chat messages to Daniel and the digest.
- The final report of every session. The PO relays it to Daniel.
- Trello card names, descriptions and comments.
- The prose in `docs/reviews/`, `docs/product/progress.md` and card packs that Daniel reads.

The rules do not apply to these items: code, commands, file paths, identifiers, requirement ids, commit hashes and numbers in data tables. They also do not apply to quotes from a tool or a source. Put those items in code spans or quotes.

## The rules

1. Write one idea in each sentence. A step has at most 20 words. Any other sentence has at most 25 words.
2. A paragraph has at most 6 sentences and one topic. The first sentence gives the topic.
3. Use the active voice. Name who does the action. Write "The verifier pushes the scripts", not "The scripts are pushed". <!-- ste-ignore -->
4. Use only the simple present, simple past and simple future. Do not use the progressive ("is running") or the perfect ("has run"). <!-- ste-ignore -->
5. Write instructions in the imperative. Give one action in each sentence. Use numbered steps. Put a warning before the step it belongs to.
6. Do not drop articles. Write "the", "a" and "an".
7. Use "can" for an ability, "must" for a requirement and "will" for the future. Do not use "should", "may", "might", "could", "would" or "shall". <!-- ste-ignore -->
8. Write "do not" for a prohibition. Do not use contractions.
9. Do not use a verb ending in "-ing" as a noun, and do not join clauses with it ("by pushing"). Write the action as a verb.
10. Use one word for one meaning, and keep it. Write "verifier" every time. Do not change to "tester". Keep project terms and technical names exactly as they are.
11. Use short common words (the table below).
12. Do not use "e.g.", "i.e.", "etc.", "&", slang or idioms. Do not use semicolons. <!-- ste-ignore -->
13. Put the result first. Say what is true or what changed, then give the detail.
14. Give numbers and units. Do not write "a few", "soon" or "very".

## Word choices (best effort)

| Write | Do not write |
| --- | --- |
| use | utilize |
| start | initiate, commence |
| stop, end | terminate |
| about | approximately |
| need | require |
| make sure | ensure, verify (as a plain word; "verifier" is a role name and stays) |
| change | modify |
| show | display, indicate |
| fix | remediate, resolve |
| help | assist |
| before, after | prior to, subsequent to |
| because | due to the fact that |

## Example

Before: "The verifier was blocked because Studio is lagging git, so it's asking whether it may push the scripts." <!-- ste-ignore -->

After: "The verifier stopped. Studio is behind git. The verifier asks: can it push the scripts?"

## Check a report

Run `python scripts/ste-lint.py <file.md>` on a report before you commit it. Fix each flag, or add `ste-ignore` to a line that must keep its wording. The linter checks sentence length, paragraph length, modal words, contractions, Latin abbreviations, semicolons, and likely passive and progressive forms. It also flags two ideas in one sentence: a comma, then "and", "but" or "so", then a new subject such as "it" or "you". It skips text in code spans and in double quotes. It does not check the dictionary or the meaning.
