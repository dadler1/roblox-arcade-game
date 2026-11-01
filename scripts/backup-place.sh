#!/usr/bin/env bash
# Files a place or venue export that Studio saved into backups/ with today's
# date, and keeps the newest 10 of each kind. The venue lives only in the
# saved place, not in git, so run this after every Studio session that
# changed the venue. Studio does the saving (see docs in CLAUDE.md):
#   scripts/backup-place.sh place "C:/path/Arcade Cafe.rbxl"
#   scripts/backup-place.sh venue "C:/path/Venue.rbxm"
# backups/ is git-ignored (*.rbxl and *.rbxm already are).

set -eu
cd "$(dirname "$0")/.."

kind="${1:-}"
src="${2:-}"
case "$kind" in
	place | venue) ;;
	*) echo "usage: $0 place|venue <file saved from Studio>" >&2; exit 2 ;;
esac
if [ -z "$src" ] || [ ! -s "$src" ]; then
	echo "no such file, or empty: $src" >&2
	exit 2
fi

ext="${src##*.}"
mkdir -p backups
dest="backups/${kind}-$(date +%Y-%m-%d-%H%M%S).${ext}"
cp "$src" "$dest"
echo "saved $dest ($(wc -c <"$dest") bytes)"

# Keep the 10 newest of this kind.
ls -1t backups/${kind}-* 2>/dev/null | tail -n +11 | while read -r old; do
	rm -- "$old"
	echo "pruned $old"
done
