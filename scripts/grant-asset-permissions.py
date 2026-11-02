"""Grants this experience permission to use the generated cosmetic assets (meshes, textures and the published models).

Why: Studio's generate_mesh uploads under Daniel's user (10596657806), but the place belongs to the group Aether
Sim Studio (59372278). A user-owned private asset may not load for other players in a group-owned experience.
Fetching these assets without logging in gives 401, so they are not public. Granting the universe `Use` on each
one lets the experience load them.

Usage (an API key with the `asset-permissions:write` scope, made by the asset owner at
https://create.roblox.com/dashboard/credentials, with the key's owner being the user that owns the assets):

    set ROBLOX_API_KEY=...            (PowerShell: $env:ROBLOX_API_KEY = "...")
    python scripts/grant-asset-permissions.py             # dry run: lists what it would send
    python scripts/grant-asset-permissions.py --apply     # sends it, 50 ids per request

The key is read from the environment and never written anywhere. The subject type and action names
("Universe", "Use") were accepted by the API on the first real run (2026-11-02). Running it again is safe: it
only re-grants. Read each batch's response: a green result is HTTP 200 with an empty "errors" list.
Ids come from scripts/cosmetic-asset-ids.json (every Catalog model's mesh, texture and published model id).
Re-export that file from Studio when items are added.
"""

import json
import os
import sys
import time
import urllib.error
import urllib.request

UNIVERSE_ID = "10352178433"  # game.GameId of "The Mog Arcade" (place 138310403112781)
URL = "https://apis.roblox.com/asset-permissions-api/v1/assets/permissions"
BATCH = 50  # the API refuses more than 50 assets in one request


def asset_ids():
    here = os.path.dirname(os.path.abspath(__file__))
    ids = []
    for item in json.load(open(os.path.join(here, "cosmetic-asset-ids.json"), encoding="utf-8")):
        for key in ("published", "mesh", "texture"):
            if item.get(key):
                ids.append(item[key])
        for mesh, texture in item.get("extra", []):
            ids.extend(i for i in (mesh, texture) if i)
    return sorted(set(ids))


def send(key, batch):
    body = {
        "subjectType": "Universe",
        "subjectId": UNIVERSE_ID,
        "action": "Use",
        "requests": [{"assetId": i, "grantToDependencies": True} for i in batch],
    }
    request = urllib.request.Request(
        URL,
        data=json.dumps(body).encode("utf-8"),
        method="PATCH",
        headers={"x-api-key": key, "Content-Type": "application/json-patch+json"},
    )
    try:
        with urllib.request.urlopen(request, timeout=60) as response:
            return response.status, response.read().decode("utf-8")
    except urllib.error.HTTPError as error:
        return error.code, error.read().decode("utf-8", "replace")


def main():
    apply = "--apply" in sys.argv[1:]
    ids = asset_ids()
    print("%d assets, universe %s, action Use, %d per request" % (len(ids), UNIVERSE_ID, BATCH))
    if not apply:
        print("dry run: nothing sent. First batch:", ids[:BATCH][:5], "...")
        print("run again with --apply and ROBLOX_API_KEY set to send it")
        return
    key = os.environ.get("ROBLOX_API_KEY")
    if not key:
        sys.exit("set ROBLOX_API_KEY first")
    failed = 0
    for start in range(0, len(ids), BATCH):
        batch = ids[start : start + BATCH]
        status, text = send(key, batch)
        print("batch %d-%d: HTTP %d %s" % (start, start + len(batch), status, text[:600]))
        if status != 200:
            failed += 1
        elif '"errors":[{' in text.replace(" ", ""):
            failed += 1
        time.sleep(1)
    print("done;", "all batches ok" if not failed else "%d batch(es) had errors: read them above" % failed)


if __name__ == "__main__":
    main()
