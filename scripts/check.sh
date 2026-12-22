#!/usr/bin/env bash
# Imports the project, then runs the unit tests and one whole delivery side by
# side. Needs no display. Set GODOT to use a specific Godot binary.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
godot="${GODOT:-godot}"
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT

# run <name> <time limit> <text that must appear, or ""> <godot arguments...>
run() {
	local name="$1" limit="$2" expected="$3" status=0 problem=""
	local log="$logs/$1.log"
	shift 3
	timeout --kill-after=5 "$limit" "$godot" --headless --path "$root" "$@" >"$log" 2>&1 || status=$?
	# Godot exits 0 after script errors, so look for them.
	if [ "$status" -ne 0 ]; then
		problem="exited with status $status"
	elif grep -E "SCRIPT ERROR|ERROR:|Parse Error" "$log" >/dev/null; then
		problem="printed errors"
	elif [ -n "$expected" ] && ! grep -F "$expected" "$log" >/dev/null; then
		problem="never printed \"$expected\""
	fi
	if [ -n "$problem" ]; then
		echo "== $name"
		cat "$log"
		echo "FAILED: $name $problem"
		return 1
	fi
	echo "== $name: ok"
	grep -E "^(TESTS|SMOKE|ok|ORDER|BOXED|ARRIVED|CRASH|  )" "$log" || true
}

run import 120 "" --import

failed=0
run tests 60 "TESTS OK" --script tests/run_tests.gd >"$logs/tests.out" &
tests=$!
run smoke 120 "SMOKE OK" --fixed-fps 60 --script tests/smoke.gd >"$logs/smoke.out" &
smoke=$!
wait "$tests" || failed=1
wait "$smoke" || failed=1
cat "$logs/tests.out" "$logs/smoke.out"
[ "$failed" -eq 0 ] || exit 1
echo "All checks passed."
