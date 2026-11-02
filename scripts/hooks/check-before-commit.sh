#!/usr/bin/env bash
# Claude Code PreToolUse hook: runs scripts/check.sh before any `git commit`
# and blocks the commit (exit 2) if a check fails. Wired up in
# .claude/settings.json. Reads the tool call as JSON on stdin.
#
# Coordination notices (see docs/agent-coordination.md) go to stderr and never
# change the exit code: staged files that another agent has claimed, a commit
# lock held by someone else, and, when the check fails, which failing files
# are claimed by another agent (their work in progress).

input=$(cat)
# The settings `if` filter already limits this to git commit; check again
# because that filter is best-effort.
if ! printf '%s' "$input" | grep -q 'git commit'; then
	exit 0
fi

cd "$(dirname "$0")/../.." || exit 0

# Runs a coordination script with whichever python works; prints nothing on any failure.
pyrun() {
	local py
	for py in python python3 py; do
		command -v "$py" >/dev/null 2>&1 || continue
		"$py" "$@" 2>/dev/null && return 0
	done
	return 0
}
claims() { pyrun scripts/agent-claims.py "$@"; }

notices() {
	local staged held files
	staged=$(git diff --cached --name-only 2>/dev/null)
	if [ -n "$staged" ]; then
		mapfile -t files <<<"$staged"
		held=$(claims who "${files[@]}")
		if [ -n "$held" ]; then
			echo "Note: staged files claimed by an agent (check they are yours to commit):" >&2
			printf '%s\n' "$held" | sed 's/^/  /' >&2
		fi
	fi
	if [ -f .commit-lock ]; then
		held=$(pyrun scripts/commit-lock.py status)
		case "$held" in
		"" | free) ;;
		*) echo "Note: commit lock $held (python scripts/commit-lock.py status). Two checks at once slow each other down." >&2 ;;
		esac
	fi
}
notices || true

if output=$(bash scripts/check.sh --summary 2>&1); then
	exit 0
fi

{
	echo "Commit blocked: scripts/check.sh failed. Fix these first:"
	printf '%s\n' "$output"
	# Which failing files belong to another agent? Paths come from the failing
	# lines; the formatting check names no files, so ask StyLua for them.
	scan_text=$output
	if printf '%s' "$output" | grep -q 'need formatting'; then
		scan_text="$scan_text
$(PATH="$HOME/.rokit/bin:$PATH" stylua --check src tests tools 2>&1 | grep -a '^Diff in' || true)"
	fi
	owners=$(printf '%s\n' "$scan_text" | claims scan)
	if [ -n "$owners" ]; then
		echo
		echo "Failing files claimed by another agent (their work in progress: wait for them, do not edit their files):"
		printf '%s\n' "$owners" | sed 's/^/  /'
		echo "Check again in a minute; python scripts/agent-claims.py status shows who holds what."
	fi
} >&2
exit 2
