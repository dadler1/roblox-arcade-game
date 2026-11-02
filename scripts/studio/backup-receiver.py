"""Files venue exports that Studio POSTs into backups/, and serves them back.

This is now the venue part of the general receiver in tools/rbxtest/python/report-receiver.py (which also
serves the rehearsal's scripts and files its reports); this file only starts that one, so the commands
in scripts/studio/README.md keep working:

    python scripts/studio/backup-receiver.py            # port 34891, until stopped
    python scripts/studio/backup-receiver.py --once     # exit after one finished upload

    GET  /ping                 -> "ok"
    POST /venue?run=R&i=1&n=1  -> one part of an export; the last part writes backups/venue-<time>.json
    GET  /venue/latest         -> the newest backups/venue-*.json
    GET  /venue/<file name>    -> that backup
    GET  /script/<name>.luau   -> scripts/studio/<name>.luau (so Studio can load it)

Only listens on 127.0.0.1. Keeps the newest 10 venue-*.json. backups/ is git-ignored.
"""

import os
import runpy

runpy.run_path(
    os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "tools", "rbxtest", "python", "report-receiver.py"),
    run_name="__main__",
)
