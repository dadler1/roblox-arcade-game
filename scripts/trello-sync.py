"""One-way sync: requirements ledger (docs/product/ledger.json) -> Trello board. Never reads Trello back into the ledger.

    python scripts/trello-sync.py                     # dry run: prints the plan, writes nothing
    python scripts/trello-sync.py --apply             # performs the writes (create, move, retitle, re-describe, archive wontfix)
    python scripts/trello-sync.py --apply --create-lists    # also creates the missing target lists
    python scripts/trello-sync.py --only R-0043 --apply     # limit to some requirements (repeatable); a safe first write
    python scripts/trello-sync.py --adopt R-0043=<card short link or id>   # link an existing hand-made card (repeatable)
    python scripts/trello-sync.py --selftest          # pure-function checks, no network

One card per requirement, named "R-0043 <short words>", in the list for its status. The requirement id -> card id map is
docs/product/trello-map.json; a re-run changes only what differs. Hard rules: never touches a card labelled "Needs Human"
or "For Game Project" or any card not in the map; never deletes (wontfix cards are archived); never writes comments;
never fetches the whole board's cards (one request per mapped card, plus the Backlog list with names only).
Credentials: Windows user environment variables TRELLO_KEY and TRELLO_TOKEN_WRITE (reads use TRELLO_TOKEN_READ when set).
They go in an Authorization header and are never printed or stored. Without them the dry run is offline.
"""

import argparse
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LEDGER = ROOT / "docs" / "product" / "ledger.json"
MAP_FILE = ROOT / "docs" / "product" / "trello-map.json"

BOARD_ID = "6ae29cf4c78dfc73c3e11d9a"
BACKLOG_LIST_ID = "6ae29cf4c78dfc73c3e11d8d"
LABEL_FOR_GAME = "6af9984a0354804c010f621e"  # "For Game Project" (also found by name)
PROTECTED_LABEL_NAMES = ("needs human", "for game project")
API = "https://api.trello.com/1"

# requirement status -> list name; None means archive (wontfix only, and only if a card exists)
LIST_FOR_STATUS = {
	"new": "Requested",
	"clarified": "Requested",
	"ticketed": "Ticketed",
	"built": "Built, to verify",
	"verified": "Verified",
	"wontfix": None,
}
# Creation order, left to right on the board.
LIST_ORDER = ["Requested", "Ticketed", "Built, to verify", "Verified"]

DESC_MAX = 1500
NAME_WORDS_MAX = 60
MAX_RESPONSE = 300_000  # characters; a bigger response means a call returned far more than intended: stop
WRITE_PAUSE = 0.15  # Trello allows 100 requests per 10 seconds per token
FOOTER = "_Mirrored from docs/product/ledger.json by scripts/trello-sync.py. Edit the ledger, not this card._"
STOPWORDS = set("the a an and or of to in on for with is are be it its my me i we you this that from at as by not no do does so".split())


# ---------------------------------------------------------------- pure functions


def list_for_status(status):
	"""List name for a status; None = archive; KeyError for an unknown status."""
	return LIST_FOR_STATUS[status]


def clip(text, n):
	text = re.sub(r"\s+", " ", text or "").strip()
	if len(text) <= n:
		return text
	cut = text[: n - 1].rstrip()
	if " " in cut[n // 2 :]:
		cut = cut[: cut.rfind(" ")]
	return cut.rstrip(" ,;:-") + "…"


def short_words(words):
	"""A few words of Daniel's request for the card name: no wrapping quotes, first sentence, at most NAME_WORDS_MAX chars."""
	t = re.sub(r"\s+", " ", words or "").strip().strip("\"'‘’“”").strip()
	m = re.search(r"[.!?](\s|$)", t)
	if m and m.start() >= 12:
		t = t[: m.start()]
	t = clip(t, NAME_WORDS_MAX).rstrip(".")
	return t.replace('"', "") if t.count('"') % 2 else t


def card_name(req):
	return "%s %s" % (req["id"], short_words(req["words"]))


def first_sentence(text, n):
	t = re.sub(r"\s+", " ", text or "").strip()
	m = re.search(r"\.(\s|$)", t)
	if m:
		t = t[: m.start()]
	return clip(t, n)


def ticket_lines(req, tickets):
	lines = []
	for slug in req.get("tickets", []):
		t = tickets.get(slug)
		if not t:
			lines.append("- %s (not in the tickets table)" % slug)
			continue
		status = first_sentence(t.get("notes", ""), 70) or ("retrofit pack" if t.get("retrofit") else "no note")
		lines.append("- %s: `%s` (%s)" % (slug, t.get("pack", "?"), status))
	return lines


def build_desc(req, tickets, crit_len=110, words_len=300, notes_len=250, max_paths=3):
	head = "**%s** | lane %s | asked %s" % (req["status"], req.get("lane", "?"), req.get("date", "?"))
	if req.get("verifiedOn"):
		head += " | verified %s by %s" % (req["verifiedOn"], req.get("verifiedBy", "?"))
	parts = [head, "**Daniel:** " + clip(req["words"], words_len)]
	crit = ["- " + clip(c["text"], crit_len) for c in req.get("criteria", [])]
	if crit:
		parts.append("**Criteria**\n" + "\n".join(crit))
	tl = ticket_lines(req, tickets)
	if tl:
		parts.append("**Tickets**\n" + "\n".join(tl))
	ev = ["- " + clip(p, 90) for p in req.get("evidence", [])[:max_paths]]
	if len(req.get("evidence", [])) > max_paths:
		ev.append("- (+%d more in the ledger)" % (len(req["evidence"]) - max_paths))
	if ev:
		parts.append("**Evidence**\n" + "\n".join(ev))
	if req.get("notes"):
		parts.append("**Notes:** " + clip(req["notes"], notes_len))
	parts.append(FOOTER)
	return "\n\n".join(parts)


def card_desc(req, tickets):
	"""Description under DESC_MAX chars: shrink the long parts step by step, then hard-cut the body but keep the footer."""
	for crit_len, words_len, notes_len, max_paths in ((110, 300, 250, 3), (80, 220, 150, 2), (60, 160, 80, 1), (40, 120, 0, 1)):
		d = build_desc(req, tickets, crit_len, words_len, notes_len, max_paths)
		if len(d) <= DESC_MAX:
			return d
	body = d[: -len(FOOTER)].rstrip()
	return body[: DESC_MAX - len(FOOTER) - 4].rstrip() + "…\n\n" + FOOTER


def norm_desc(s):
	return (s or "").replace("\r\n", "\n").strip()


def tokens(text):
	return {w for w in re.findall(r"[a-z0-9]+", (text or "").lower()) if len(w) >= 3 and w not in STOPWORDS}


def title_matches(req, tickets, backlog, mapped_ids, protected_ids):
	"""Likely hand-made cards for a requirement: id in the title, a 'Backlog 263' style mention in notes, or a title overlap."""
	mine = tokens(short_words(req["words"]))
	notes = req.get("notes", "")
	for slug in req.get("tickets", []):
		mine |= {w for w in re.findall(r"[a-z0-9]+", slug.lower()) if len(w) >= 3 and w not in STOPWORDS}
		notes += " " + (tickets.get(slug) or {}).get("notes", "")
	mentioned = {int(n) for n in re.findall(r"(?:backlog|card|trello)\s*#?(\d{2,4})", notes, flags=re.I)}
	found = []
	for c in backlog:
		if c["id"] in mapped_ids or protected_ids & set(c.get("idLabels", [])):
			continue
		name = c.get("name", "")
		why = None
		if re.search(r"\b%s\b" % re.escape(req["id"]), name):
			why = "id in title"
		elif c.get("idShort") in mentioned:
			why = "named in the ledger notes"
		else:
			theirs = tokens(name)
			shared = mine & theirs
			if len(shared) >= 2 and len(shared) / max(1, min(len(mine), len(theirs))) >= 0.5:
				why = "title words: " + ", ".join(sorted(shared)[:4])
		if why:
			found.append((c, why))
	return found


def is_protected(card, protected_ids):
	return bool(protected_ids & set(card.get("idLabels", [])))


def parse_adopt(items):
	out = {}
	for item in items or []:
		m = re.fullmatch(r"(R-\d{4})=([A-Za-z0-9]{6,32})", item.strip())
		if not m:
			raise ValueError("--adopt wants R-0043=<card short link or id>, got %r" % item)
		out[m.group(1)] = m.group(2)
	return out


def build_plan(data, cmap, lists, cards, protected_ids, only=None):
	"""The plan as a dict. lists: {name: id} of open lists, or None offline. cards: {card id: card or None (not found)}, or None offline.
	cmap: {requirement id: {"card": id, ...}} (adopted entries already merged in)."""
	reqs = [r for r in data["requirements"] if not only or r["id"] in only]
	tickets = data["tickets"]
	need = []
	for r in reqs:
		ln = list_for_status(r["status"])
		if ln and ln not in need:
			need.append(ln)
	create_lists = [n for n in LIST_ORDER if n in need and lists is not None and n not in lists]
	if lists is None:
		create_lists = [n for n in LIST_ORDER if n in need]
	actions = []
	for r in reqs:
		rid, status = r["id"], r["status"]
		target = list_for_status(status)
		name, desc = card_name(r), card_desc(r, tickets)
		entry = cmap.get(rid)
		if not entry:
			if target is None:
				continue  # wontfix without a card: nothing to mirror
			actions.append({"rid": rid, "kind": "create", "list": target, "name": name, "desc": desc})
			continue
		if cards is None:
			actions.append({"rid": rid, "kind": "unchecked", "card": entry["card"], "reason": "offline: cannot compare with Trello"})
			continue
		card = cards.get(entry["card"])
		if card is None:
			actions.append({"rid": rid, "kind": "skip", "card": entry["card"], "reason": "mapped card not found: fix trello-map.json"})
			continue
		if is_protected(card, protected_ids):
			actions.append({"rid": rid, "kind": "skip", "card": entry["card"], "reason": "card carries Needs Human / For Game Project: never touched"})
			continue
		if target is None:
			if not card.get("closed"):
				actions.append({"rid": rid, "kind": "archive", "card": entry["card"], "changes": ["archive"]})
			continue
		if card.get("closed"):
			actions.append({"rid": rid, "kind": "skip", "card": entry["card"], "reason": "card is archived: unarchive it or remove it from the map"})
			continue
		changes, fields = [], {}
		if card.get("name") != name:
			changes.append("retitle")
			fields["name"] = name
		if norm_desc(card.get("desc")) != norm_desc(desc):
			changes.append("re-describe")
			fields["desc"] = desc
		have_list = next((n for n, i in (lists or {}).items() if i == card.get("idList")), None)
		if have_list != target:
			changes.append("move")
			fields["list"] = target
		if changes:
			actions.append({"rid": rid, "kind": "update", "card": entry["card"], "list": target, "changes": changes, "fields": fields, "was": card.get("name")})
	return {"create_lists": create_lists, "actions": actions}


def counts_per_list(plan):
	out = {}
	for a in plan["actions"]:
		if a["kind"] in ("create", "update"):
			key = a["list"]
			out.setdefault(key, {"create": 0, "update": 0})[a["kind"]] += 1
	return out


# ---------------------------------------------------------------- credentials and HTTP


def env_var(name):
	v = os.environ.get(name)
	if not v and sys.platform == "win32":
		try:
			import winreg

			with winreg.OpenKey(winreg.HKEY_CURRENT_USER, "Environment") as k:
				v = winreg.QueryValueEx(k, name)[0]
		except OSError:
			v = None
	return v or None


class Trello:
	def __init__(self, key, token):
		self._auth = 'OAuth oauth_consumer_key="%s", oauth_token="%s"' % (key, token)

	def call(self, method, path, params=None):
		url = API + path
		data = None
		if params:
			enc = urllib.parse.urlencode(params).encode("utf-8")
			if method == "GET":
				url += "?" + enc.decode("ascii")
			else:
				data = enc
		req = urllib.request.Request(url, data=data, method=method, headers={"Authorization": self._auth})
		try:
			with urllib.request.urlopen(req, timeout=20) as resp:
				raw = resp.read(MAX_RESPONSE + 1)
		except urllib.error.HTTPError as e:
			if e.code == 404:
				return None
			raise RuntimeError("Trello %s %s failed: HTTP %d %s" % (method, path, e.code, e.read(200).decode("utf-8", "replace"))) from None
		except urllib.error.URLError as e:
			raise RuntimeError("Trello %s %s unreachable: %s" % (method, path, e.reason)) from None
		if len(raw) > MAX_RESPONSE:
			raise RuntimeError("Trello %s %s returned more than %d characters; stopping" % (method, path, MAX_RESPONSE))
		if method != "GET":
			time.sleep(WRITE_PAUSE)
		return json.loads(raw.decode("utf-8"))


CARD_FIELDS = "name,desc,idList,idLabels,closed,shortLink,idShort"


def fetch_board_state(tr, cmap):
	"""Lists, protected label ids, the Backlog's card names and every mapped card, by small targeted calls."""
	lists = {l["name"]: l["id"] for l in tr.call("GET", "/boards/%s/lists" % BOARD_ID, {"filter": "open", "fields": "name"})}
	labels = tr.call("GET", "/boards/%s/labels" % BOARD_ID, {"fields": "name", "limit": 100}) or []
	protected = {LABEL_FOR_GAME} | {l["id"] for l in labels if (l.get("name") or "").strip().lower() in PROTECTED_LABEL_NAMES}
	backlog = tr.call("GET", "/lists/%s/cards" % BACKLOG_LIST_ID, {"fields": "name,idLabels,shortLink,idShort"}) or []
	cards = {e["card"]: tr.call("GET", "/cards/%s" % e["card"], {"fields": CARD_FIELDS}) for e in cmap.values()}
	return lists, protected, backlog, cards


# ---------------------------------------------------------------- map file


def load_map():
	if not MAP_FILE.exists():
		return {"schema": 1, "board": BOARD_ID, "cards": {}}
	return json.loads(MAP_FILE.read_text(encoding="utf-8"))


def save_map(m):
	MAP_FILE.write_text(json.dumps(m, indent="\t", sort_keys=True, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")


# ---------------------------------------------------------------- run


def print_plan(plan, matches, adopted, offline_note, applying, board=None):
	if offline_note:
		print(offline_note)
	if board:
		print("Board read: lists %s; Backlog %d cards; %d protected label(s) found." % (", ".join(sorted(board["lists"])), board["backlog"], board["protected"]))
	print("Plan (%s):" % ("APPLY" if applying else "dry run, nothing is written"))
	for n in plan["create_lists"]:
		print("  create list %r (needs --create-lists)" % n)
	for rid, card in adopted.items():
		print("  adopt %s <- card %s (%r)" % (rid, card.get("shortLink", "?"), card.get("name", "?")))
	for a in plan["actions"]:
		if a["kind"] == "create":
			print("  create  [%s] %s" % (a["list"], a["name"]))
		elif a["kind"] == "update":
			print("  update  %s %s -> %s%s" % (a["rid"], "+".join(a["changes"]), a["list"], "" if "retitle" not in a["changes"] else " | " + a["fields"]["name"]))
		elif a["kind"] == "archive":
			print("  archive %s (wontfix)" % a["rid"])
		else:
			print("  %-7s %s: %s" % (a["kind"], a["rid"], a["reason"]))
	counts = counts_per_list(plan)
	print("Per list:", "; ".join("%s: %d to create, %d to change" % (n, counts[n]["create"], counts[n]["update"]) for n in LIST_ORDER if n in counts) or "nothing to do")
	skipped = sum(1 for a in plan["actions"] if a["kind"] == "skip")
	if skipped:
		print("Skipped: %d (see above)" % skipped)
	if matches:
		print("Likely matches with existing Backlog cards: %d requirements, %d cards (many are per-task Build/Verify cards that only cite the id; adopt only a card that IS the request). Not adopted; use --adopt R-0043=<short link>:" % (len(matches), len({c["id"] for f in matches.values() for c, _ in f})))
		for rid, found in matches.items():
			for c, why in found[:2]:
				print("  %s ~ #%s %r (%s) [%s]" % (rid, c.get("idShort"), clip(c["name"], 70), c.get("shortLink"), why))


def parse_args(argv):
	p = argparse.ArgumentParser(description="One-way ledger -> Trello sync (dry run by default)")
	p.add_argument("--apply", action="store_true", help="perform the writes")
	p.add_argument("--create-lists", action="store_true", help="with --apply: create the missing target lists")
	p.add_argument("--only", action="append", default=[], metavar="R-0043", help="limit to these requirement ids (repeatable)")
	p.add_argument("--adopt", action="append", default=[], metavar="R-0043=<short link>", help="link an existing card to a requirement")
	p.add_argument("--selftest", action="store_true", help="pure-function checks, no network")
	return p.parse_args(argv)


def run(args):
	data = json.loads(LEDGER.read_text(encoding="utf-8"))
	known = {r["id"] for r in data["requirements"]}
	adopt = parse_adopt(args.adopt)
	bad = [i for i in list(adopt) + list(args.only) if i not in known]
	if bad:
		print("unknown requirement id:", " ".join(bad))
		return 1
	only = set(args.only) or None
	m = load_map()
	cmap = dict(m["cards"])
	key = env_var("TRELLO_KEY")
	write_token = env_var("TRELLO_TOKEN_WRITE")
	read_token = env_var("TRELLO_TOKEN_READ") or write_token
	applying = args.apply
	note = None
	if not key or not read_token:
		note = "TRELLO_KEY / TRELLO_TOKEN_WRITE are not set in the Windows user environment: offline dry run only (cannot compare with Trello)."
		if applying:
			print(note)
			print("Refusing --apply without credentials.")
			return 1
	elif applying and not write_token:
		print("--apply needs TRELLO_TOKEN_WRITE (only a read token is set). Refusing.")
		return 1

	lists = cards = protected = None
	backlog = []
	protected = {LABEL_FOR_GAME}
	adopted = {}
	try:
		if key and read_token:
			tr = Trello(key, write_token if applying else read_token)
			for rid, ref in adopt.items():
				card = tr.call("GET", "/cards/%s" % ref, {"fields": CARD_FIELDS})
				if not card:
					print("--adopt %s: card %s not found" % (rid, ref))
					return 1
				adopted[rid] = card
				cmap[rid] = {"card": card["id"], "short": card.get("shortLink", ref)}
			lists, protected, backlog, cards = fetch_board_state(tr, cmap)
			for rid, card in adopted.items():
				cards[card["id"]] = card
				if is_protected(card, protected):
					print("--adopt %s: card %s carries Needs Human / For Game Project; never adopted" % (rid, card.get("shortLink", "?")))
					return 1
		elif adopt:
			print("--adopt needs Trello access (credentials missing).")
			return 1
	except RuntimeError as e:
		print(str(e))
		return 1

	plan = build_plan(data, cmap, lists, cards, protected, only)
	matches = {}
	if backlog:
		mapped_ids = {e["card"] for e in cmap.values()}
		by_id = {r["id"]: r for r in data["requirements"]}
		for a in plan["actions"]:
			if a["kind"] == "create":
				found = title_matches(by_id[a["rid"]], data["tickets"], backlog, mapped_ids, protected)
				if found:
					matches[a["rid"]] = found
	board = {"lists": lists, "backlog": len(backlog), "protected": len(protected)} if lists is not None else None
	print_plan(plan, matches, adopted, note, applying, board)
	if not applying:
		print("\nDry run only. To write: python scripts/trello-sync.py --apply [--create-lists] [--only R-0043]")
		return 0
	return apply_plan(tr, plan, lists, cmap, m, adopted, args.create_lists)


def apply_plan(tr, plan, lists, cmap, m, adopted, create_lists):
	lists = dict(lists)
	for rid, card in adopted.items():
		m["cards"][rid] = {"card": card["id"], "short": card.get("shortLink", "")}
	if adopted:
		save_map(m)
	missing = plan["create_lists"]
	if missing and not create_lists:
		print("Missing lists %s: cards that need them are skipped. Re-run with --create-lists." % ", ".join(repr(n) for n in missing))
	elif missing:
		for n in reversed(missing):  # pos=top in reverse order leaves them left to right ahead of Backlog
			made = tr.call("POST", "/lists", {"name": n, "idBoard": BOARD_ID, "pos": "top"})
			lists[n] = made["id"]
			print("created list", n)
	done = 0
	for a in plan["actions"]:
		if a["kind"] == "create":
			if a["list"] not in lists:
				print("skip %s: list %r does not exist" % (a["rid"], a["list"]))
				continue
			c = tr.call("POST", "/cards", {"idList": lists[a["list"]], "name": a["name"], "desc": a["desc"]})
			m["cards"][a["rid"]] = {"card": c["id"], "short": c.get("shortLink", "")}
			save_map(m)  # after every card, so an interruption cannot cause a duplicate
			done += 1
		elif a["kind"] == "update":
			f = {}
			if "name" in a["fields"]:
				f["name"] = a["fields"]["name"]
			if "desc" in a["fields"]:
				f["desc"] = a["fields"]["desc"]
			if "list" in a["fields"]:
				if a["fields"]["list"] not in lists:
					print("skip move of %s: list %r does not exist" % (a["rid"], a["fields"]["list"]))
					f.pop("list", None)
				else:
					f["idList"] = lists[a["fields"]["list"]]
			if f:
				tr.call("PUT", "/cards/%s" % a["card"], f)
				done += 1
		elif a["kind"] == "archive":
			tr.call("PUT", "/cards/%s" % a["card"], {"closed": "true"})
			done += 1
	print("Applied %d card writes. Map: %s" % (done, MAP_FILE.relative_to(ROOT)))
	return 0


# ---------------------------------------------------------------- selftest


def selftest():
	fails = []

	def check(cond, label):
		if not cond:
			fails.append(label)

	check(list_for_status("new") == "Requested" and list_for_status("clarified") == "Requested", "new/clarified -> Requested")
	check(list_for_status("ticketed") == "Ticketed", "ticketed")
	check(list_for_status("built") == "Built, to verify", "built")
	check(list_for_status("verified") == "Verified", "verified")
	check(list_for_status("wontfix") is None, "wontfix archives")
	check(short_words("'help me brainstorm a system. Another sentence' and more") == "help me brainstorm a system", "quotes and first sentence")
	check(short_words("Rename mog to aura; the game is \"The Aura Arcade\"") .startswith("Rename mog to aura"), "plain words")
	check(len(short_words("word " * 100)) <= NAME_WORDS_MAX, "name cap")

	tickets = {"t-one": {"pack": "docs/cards/t-one.md", "requirements": ["R-0001"], "notes": "Slice A. More text. Backlog 263."}}
	long_req = {
		"id": "R-0900", "date": "2026-11-01", "words": "x " * 800, "lane": "economy", "status": "verified",
		"criteria": [{"text": "criterion " * 60, "check": "c"} for _ in range(8)],
		"tickets": ["t-one", "t-two"], "evidence": ["docs/reviews/" + "e" * 80 + "%d.md" % i for i in range(6)],
		"verifiedOn": "2026-11-10", "verifiedBy": "verifier", "notes": "note " * 400,
	}
	d = card_desc(long_req, tickets)
	check(len(d) <= DESC_MAX, "description cap (%d)" % len(d))
	check(d.endswith(FOOTER), "footer kept under the cap")
	check("t-one" in d and "`docs/cards/t-one.md` (Slice A)" in d, "ticket line with pack path and one-line status")
	check("not in the tickets table" in d, "unknown ticket flagged")
	check(norm_desc("a\r\nb \n") == "a\nb", "norm_desc")

	protected = {"LBL_NH", LABEL_FOR_GAME}
	check(is_protected({"idLabels": ["LBL_NH"]}, protected) and not is_protected({"idLabels": ["other"]}, protected), "protected labels")
	check(parse_adopt(["R-0043=abcDEF12"]) == {"R-0043": "abcDEF12"}, "parse_adopt")
	try:
		parse_adopt(["R-43=x"])
		check(False, "parse_adopt rejects bad input")
	except ValueError:
		pass

	def req(rid, status, words="Fix the thing", **kw):
		return dict({"id": rid, "date": "2026-11-01", "words": words, "lane": "ui", "status": status, "criteria": [], "tickets": [], "evidence": [], "notes": ""}, **kw)

	data = {"requirements": [req("R-0001", "new"), req("R-0002", "built"), req("R-0003", "verified"), req("R-0004", "wontfix"), req("R-0005", "wontfix"), req("R-0006", "ticketed")], "tickets": {}}
	lists = {"Backlog": "L0", "Built, to verify": "L3", "Verified": "L4"}
	cmap = {"R-0002": {"card": "C2"}, "R-0003": {"card": "C3"}, "R-0005": {"card": "C5"}, "R-0006": {"card": "C6"}}
	names = {r["id"]: card_name(r) for r in data["requirements"]}
	descs = {r["id"]: card_desc(r, {}) for r in data["requirements"]}
	cards = {
		"C2": {"name": names["R-0002"], "desc": descs["R-0002"], "idList": "L3", "idLabels": [], "closed": False},  # up to date
		"C3": {"name": "old title", "desc": "old", "idList": "L4", "idLabels": [], "closed": False},  # retitle, redescribe, move
		"C5": {"name": "x", "desc": "", "idList": "L0", "idLabels": [], "closed": False},  # wontfix: archive
		"C6": {"name": "hand made", "desc": "mine", "idList": "L0", "idLabels": ["LBL_NH"], "closed": False},  # protected
	}
	plan = build_plan(data, cmap, lists, cards, protected)
	by = {a["rid"]: a for a in plan["actions"]}
	check(by["R-0001"]["kind"] == "create" and by["R-0001"]["list"] == "Requested", "new -> create in Requested")
	check("R-0002" not in by, "idempotent: nothing for an up-to-date card")
	check(by["R-0003"]["kind"] == "update" and set(by["R-0003"]["changes"]) == {"retitle", "re-describe"}, "retitle and re-describe only (list already right)")
	check("R-0004" not in by, "wontfix without a card is ignored")
	check(by["R-0005"]["kind"] == "archive", "wontfix with a card is archived, not deleted")
	check(by["R-0006"]["kind"] == "skip", "protected label card is skipped")
	check(plan["create_lists"] == ["Requested", "Ticketed"], "missing lists are listed: %r" % plan["create_lists"])
	check(all(a["kind"] != "delete" for a in plan["actions"]), "never delete")
	check({a["card"] for a in plan["actions"] if "card" in a} <= {"C2", "C3", "C5", "C6"}, "only mapped cards are touched")
	check(build_plan(data, cmap, lists, cards, protected, only={"R-0001"})["actions"][0]["rid"] == "R-0001", "--only filter")
	moved = build_plan(data, {"R-0002": {"card": "C2"}}, lists, {"C2": dict(cards["C2"], idList="L0")}, protected)
	check([x["changes"] for x in moved["actions"] if x["rid"] == "R-0002"] == [["move"]], "move when the status changed the list")
	offline = build_plan(data, cmap, None, None, protected)
	check(sum(1 for a in offline["actions"] if a["kind"] == "create") == 1 and offline["create_lists"][0] == "Requested", "offline plan")

	backlog = [
		{"id": "B1", "name": "263 Earned card hidden over battles", "idLabels": [], "idShort": 263},
		{"id": "B2", "name": "Unrelated chores", "idLabels": [], "idShort": 300},
		{"id": "B3", "name": "Earned card over battles (human)", "idLabels": ["LBL_NH"], "idShort": 301},
		{"id": "B4", "name": "R-0043 already tagged", "idLabels": [], "idShort": 302},
		{"id": "B5", "name": "Misc", "idLabels": [], "idShort": 266},
	]
	r43 = req("R-0043", "built", "Earned card keeps showing over the battles", tickets=["fix-earned-card-over-battles"], notes="see Backlog 266")
	found = {c["id"]: why for c, why in title_matches(r43, {}, backlog, set(), protected)}
	check("B1" in found and "B4" in found and "B5" in found and "B2" not in found and "B3" not in found, "title matches skip labelled cards: %r" % found)

	# real ledger: every requirement maps to a name with its id and a description under the cap
	if LEDGER.exists():
		real = json.loads(LEDGER.read_text(encoding="utf-8"))
		for r in real["requirements"]:
			n, dd = card_name(r), card_desc(r, real["tickets"])
			check(n.startswith(r["id"] + " ") and len(n) > 8, "real name %s" % r["id"])
			check(len(dd) <= DESC_MAX, "real description %s is %d chars" % (r["id"], len(dd)))
			check(r["status"] in LIST_FOR_STATUS, "known status %s" % r["id"])
	for f in fails:
		print("FAIL", f)
	print("selftest: %s" % ("all passed" if not fails else "%d failed" % len(fails)))
	return 1 if fails else 0


def main(argv):
	args = parse_args(argv)
	if args.selftest:
		return selftest()
	return run(args)


if __name__ == "__main__":
	sys.stdout.reconfigure(encoding="utf-8")
	sys.exit(main(sys.argv[1:]))
