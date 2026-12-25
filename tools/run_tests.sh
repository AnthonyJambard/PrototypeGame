#!/usr/bin/env bash
# Run Godot unit tests headless. Each test file runs in its own process, in parallel.
# Usage: bash run_tests.sh <project> [tests/test_a.gd ...]     (no files: all tests)
# Environment: JOBS (default: CPU count), TEST_TIMEOUT (seconds per file, default 120)
# Exit: 0 all passed, 1 a test failed, 2 wrong use, 3 the project has no tests

source "$(dirname "${BASH_SOURCE[0]}")/lib/common.sh"

[[ $# -ge 1 && "$1" != -* ]] || usage
project="$(cd "$1" && pwd)"; shift
require_project "$project"
GODOT="$(godot_bin)"; export GODOT

files=()
if [[ $# -gt 0 ]]; then
  for file in "$@"; do
    file="${file#res://}"; file="${file#"$project"/}"
    [[ -f "$project/$file" ]] || die "No such test file: $file"
    files+=("$file")
  done
elif [[ -d "$project/tests" ]]; then
  mapfile -t files < <(cd "$project" && find tests -name 'test_*.gd' | sort)
fi
if [[ ${#files[@]} -eq 0 ]]; then log "NO TESTS: found no tests/**/test_*.gd"; exit 3; fi

work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
isolate_user_data "$work/import"
import_project "$project" "$work/import.log" || exit 1

run_file() {
  local file="$1" out status=0
  out="$WORK/${file//\//_}"
  export XDG_DATA_HOME="$out.user" XDG_CONFIG_HOME="$out.user" XDG_CACHE_HOME="$out.user"
  mkdir -p "$out.user"
  timeout "${TEST_TIMEOUT:-120}" "$GODOT" --headless --path "$PROJECT" \
    --script "$RUNNER" -- "res://$file" >"$out.log" 2>&1 || status=$?
  # The marker proves that the runner reached its end.
  if ((status == 0)) && grep -q '^TESTS_OK ' "$out.log"; then
    echo "PASS $file ($(sed -n 's/^TESTS_OK //p' "$out.log") tests)"
  else
    if ((status == 124)); then echo "Time limit exceeded" >>"$out.log"; fi
    # One write per file, so that parallel results do not mix.
    printf '%s\n' "FAIL $file (exit $status)"$'\n'"$(tail -n 40 "$out.log" | sed 's/^/    /')"
    touch "$out.failed"
  fi
}
export -f run_file
export WORK="$work" PROJECT="$project" RUNNER="$TOOLS_DIR/lib/test_runner.gd"
printf '%s\0' "${files[@]}" | xargs -0 -P "${JOBS:-$(nproc)}" -I{} bash -c 'run_file "$1"' _ {}

failed="$(find "$work" -maxdepth 1 -name '*.failed' | wc -l)"
echo "RESULT: $((${#files[@]} - failed)) of ${#files[@]} test files passed"
((failed == 0))
