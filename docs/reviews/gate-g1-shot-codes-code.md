## Code review: gate-g1-shot-codes, commit `2494f13` (review)

Lane: Standard · Risk: normal · Trends brief: current

**Verdict:** ready. There are 0 Blocker, 0 Major and 3 Minor findings.

**Checks**

| Command | Result |
| --- | --- |
| `lune run tests/run visualgate` | 37 checks, 0 failed |
| `python scripts/visual-gate.py selftest` | passed |
| `scripts/check.sh --summary` | 229512 checks, 0 failed, 199 spec files, all checks passed |
| Compare `tests/golden-shots.json` before and after | The shot ids and their order are the same. Only `code`, `group`, `groups` and `note` changed. |

I did not use Studio.

## Findings

| Severity | file:line | Problem | Failure scenario | Fix |
| --- | --- | --- | --- | --- |
| Minor | `scripts/visual-gate.py:395` | The selftest does not prove the order by code number. For the 5 picked shots, the order by id inside each group is the same as the order by number. | A change removes the number from the key at `scripts/visual-gate.py:206`. The selftest stays green. The page then shows `wheel-menu-land` (P3) after `shop-land` (P6). | Add `wheel-menu-land` to `picks` and expect P3 before P6. |
| Minor | `scripts/visual-gate.py:404` | The title check reads only the pictures in the contact sheet. It does not read the before, after and difference pictures (`scripts/visual-gate.py:255`). | A change gives the wrong id to a before or after picture. The viewer title shows the wrong code, and the selftest stays green. The current code is correct. | Add a diff fixture check for the `data-title` of those pictures. |
| Minor | `docs/cards/gate-g1-shot-codes.md` (Status, Test plan, Hand-off) | The pack does not record the build commit or the evidence paths. The 3 screenshots are in a session notes folder, not in the repo. | The session folder goes away. The verifier then has no evidence for A2 and A3. | Write `2494f13` and the evidence paths in the pack. Copy the screenshots to a durable place. |

## Acceptance criteria

| Criterion | Result | Where |
| --- | --- | --- |
| A1: a unique code and a group for each shot, ids do not change | met | `tests/golden-shots.json:10` and each shot line. `tests/specs/visualgate.spec.luau:45` finds a missing code, a double code, a missing group and a wrong letter. Line 81 pins each id to its code. |
| A2: the code is large on each picture, with the group and the device | met | `scripts/visual-gate.py:157` (30 px code), line 245 (`tab`). `sheet.png` shows 24 pictures with a code, a group and a device. `review.png` shows the same for the before, after and difference pictures. |
| A3: order by group, and the viewer title code matches the picture | met | `scripts/visual-gate.py:198` and the group headings. Line 249 makes the title from the id of the picture. `sheet.png` shows H, P, G, V in number order. `viewer.png` shows "P6 - Panels - phone landscape - Shop" on the Shop picture. |

The design note is correct in the screenshots. The yellow bar is above each picture and covers no pixels. The device label drops the text in parentheses. The viewer shows the raw picture, and the title gives the code.

**Missing or untestable criteria:** the rule "Never use a code again" has no direct check. The pinned table in the spec stops a change to a current code. This is sufficient now. A shot that is not in the list shows "?" and goes last. No criterion covers this behaviour, and the code handles it safely.

**Risk checks:** not applicable (risk normal).

**Missing tests:** the 2 selftest gaps in the findings table.

## Test plan

| Row | Layer | Exists | Passes |
| --- | --- | --- | --- |
| A1 | L1 | yes | yes |
| A2 | L4 | yes (selftest and screenshots) | yes |
| A3 | L4 | yes (screenshots) | yes, from the screenshots |

## Design review lens

The `frontend-design` skill was not available in this session. I used `docs/design-review-lens.md` on the 3 screenshots. The page is a review tool and not a game screen, so the venue palette and zone questions do not apply.

- Structure carries meaning: pass. The code and the group headings carry information.
- Copy: pass. The viewer title and the bar use the same code, group and device.
- Quality floor: pass at desktop width. Dark text on the yellow bar is easy to read. I saw no screenshot of the narrow page.

**Trends and lessons:** no trend changed what I checked. I applied the 2026-11-25 lesson (review each gate shot): the codes let a review name each picture.

## Outstanding items

| Item | Why not closed | Pack path | Check that closes it |
| --- | --- | --- | --- |
| Add the 2 selftest checks (number order, trio titles) | Minor, found in this review | `docs/cards/gate-g1-shot-codes.md` | `python scripts/visual-gate.py selftest` fails when the number leaves the sort key |
| Record the build commit and durable evidence paths | The pack is not filled | `docs/cards/gate-g1-shot-codes.md` | The pack shows `2494f13` and paths that open |

## Re-review (pass 1 of 2): fix diff of `scripts/visual-gate.py`, not committed

Lane: Standard · Risk: normal · Trends brief: current

**Verdict:** ready. There are 0 new findings.

**Checks:** `python scripts/visual-gate.py selftest` passed. `lune run tests/run visualgate` gave 37 checks, 0 failed. I did not run the full `scripts/check.sh` again, because the commit hook runs it.

| Previous finding | Result | file:line |
| --- | --- | --- |
| The selftest does not prove the order by code number | fixed. The picks include `wheel-menu-land`. By id it sorts after `shop-port`, and the check expects P3 before P6. | `scripts/visual-gate.py:397` |
| The title check does not read the before, after and difference pictures | fixed. The new check reads 3 titles and expects each to start with `H2`. | `scripts/visual-gate.py:393` |
| The pack has no build commit or evidence paths | not fixed. The builder will fill the pack after the commit. | `docs/cards/gate-g1-shot-codes.md` |
