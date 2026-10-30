#!/usr/bin/env bash
# Claude Code PreToolUse hook: runs scripts/check.sh before any `git commit`
# and blocks the commit (exit 2) if a check fails. Wired up in
# .claude/settings.json. Reads the tool call as JSON on stdin.

input=$(cat)
# The settings `if` filter already limits this to git commit; check again
# because that filter is best-effort.
if ! printf '%s' "$input" | grep -q 'git commit'; then
	exit 0
fi

cd "$(dirname "$0")/../.." || exit 0
if output=$(bash scripts/check.sh 2>&1); then
	exit 0
fi

{
	echo "Commit blocked: scripts/check.sh failed. Fix these first:"
	printf '%s\n' "$output" | grep -E '^(FAIL |    x |== )|[1-9][0-9]* errors|Diff in|checks failed' | head -40
} >&2
exit 2
