#!/usr/bin/env bash
# Runs every offline check: type check, lint, formatting and tests.
#   scripts/check.sh          all checks
#   scripts/check.sh --fix    format the code with StyLua first
#   scripts/check.sh --summary  run everything, print only what failed (or one line if all passed)
# Exits non-zero if any check fails. Needs the tools from rokit.toml
# (run `rokit install` once).

set -u
cd "$(dirname "$0")/.."

if [ "${1:-}" = "--summary" ]; then
	if output=$(bash "$0" 2>&1); then
		printf '%s\n' "$output" | grep -E '^[0-9]+ checks,|^skipped:' || true
		echo "All checks passed."
		exit 0
	fi
	# Everything that explains a failure: type errors and lint lines (they name
	# a .luau file), failed specs, and the formatting hint.
	printf '%s\n' "$output" | grep -E 'TypeError|error\[|warning\[|\.luau|^FAIL |    x |need formatting|checks failed|checks,' | grep -v '^PASS' | awk '!seen[$0]++' | head -40
	echo "Some checks failed."
	exit 1
fi
export PATH="$HOME/.rokit/bin:$PATH"

failed=0
step() { printf '\n== %s\n' "$1"; }

# One-time downloads, kept out of git.
if [ ! -f .tooling/globalTypes.d.luau ]; then
	mkdir -p .tooling
	curl -sSfL -o .tooling/globalTypes.d.luau https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau
fi
if [ ! -f roblox.yml ]; then
	selene generate-roblox-std >/dev/null
fi

if [ "${1:-}" = "--fix" ]; then
	step "Formatting (StyLua)"
	stylua src tests tools
fi

step "Type check (luau-lsp: src, tests and tools)"
# tests/.luaurc and tools/rbxtest/.luaurc map @lune/* to analysis-only stubs and mute the style lints.
rojo sourcemap default.project.json -o sourcemap.json >/dev/null
if output=$(luau-lsp analyze --definitions=.tooling/globalTypes.d.luau --sourcemap=sourcemap.json src tests tools 2>&1); then
	echo "ok"
else
	failed=1
fi
printf '%s\n' "$output" | grep -v '^\[INFO\]\|^\[WARN\]' || true

step "Lint (selene)"
selene --display-style quiet src || failed=1

step "Formatting (StyLua)"
stylua --check src tests tools >/dev/null 2>&1 && echo "ok" || { echo "Some files need formatting: run scripts/check.sh --fix"; failed=1; }

step "Tests (Lune)"
lune run tests/run || failed=1

step "Judge v2 planted-defect check (Chrome, Node 22+)"
# R-0042: run.mjs must still report every planted defect (the all-defects page) and must not fail the known-good page. Two audits, a few
# seconds. The check is skipped (not failed) when Node or Chrome is missing (plant.mjs exits 2); one retry covers a Chrome start-up glitch.
if command -v node >/dev/null 2>&1; then
	plant_out="scripts/mockjudge/out/check-$$"
	node scripts/mockjudge/plant.mjs --quick --out "$plant_out"
	plant_code=$?
	if [ "$plant_code" -ne 0 ] && [ "$plant_code" -ne 2 ]; then
		node scripts/mockjudge/plant.mjs --quick --out "$plant_out"
		plant_code=$?
	fi
	rm -rf "$plant_out"
	if [ "$plant_code" -eq 2 ]; then
		echo "skipped: the audit could not run (no Chrome, or Node older than 22)"
	elif [ "$plant_code" -ne 0 ]; then
		failed=1
	fi
else
	echo "skipped: node not found"
fi

if [ "$failed" -ne 0 ]; then
	printf '\nSome checks failed.\n'
	exit 1
fi
printf '\nAll checks passed.\n'
