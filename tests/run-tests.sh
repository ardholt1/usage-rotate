#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/.." && pwd)
# shellcheck source=../lib/rotate.sh
source "$repo_root/lib/rotate.sh"

work_dir=$(mktemp -d)
cleanup() {
  rm -rf "$work_dir"
}
trap cleanup EXIT

passed=0
failed=0

pass() {
  passed=$((passed + 1))
}

fail() {
  failed=$((failed + 1))
  printf 'FAIL %s\n' "$1" >&2
}

assert_eq() {
  local expected=$1 actual=$2 label=$3
  if [ "$expected" = "$actual" ]; then
    pass
  else
    fail "$label: expected [$expected] got [$actual]"
  fi
}

assert_file() {
  local path=$1 label=$2
  if [ -f "$path" ]; then
    pass
  else
    fail "$label: missing $path"
  fi
}

assert_absent() {
  local path=$1 label=$2
  if [ ! -e "$path" ]; then
    pass
  else
    fail "$label: unexpected $path"
  fi
}

config_file="$work_dir/usage-rotate.yml"
cat > "$config_file" <<'YAML'
log_dir: ./logs
archive_dir: ./archive
file_pattern: usage-*.log
retention_count: 3
dry_run: false
YAML

assert_eq "./logs" "$(config_get log_dir "$config_file")" "config log_dir"
assert_eq "usage-*.log" "$(config_get file_pattern "$config_file")" "config pattern"
assert_eq "3" "$(config_get retention_count "$config_file")" "config retention"

if is_month "2024-02"; then pass; else fail "valid month rejected"; fi
if is_month "2024-13"; then fail "invalid month accepted"; else pass; fi

mkdir -p "$work_dir/logs" "$work_dir/archive"
printf 'tokens=42\n' > "$work_dir/logs/usage-2024-01.log"
printf 'tokens=7\n' > "$work_dir/logs/usage-2024-02.log"
printf 'tokens=9\n' > "$work_dir/logs/usage-2024-03.log"
rotate_usage_logs "$work_dir/logs" "$work_dir/archive" "2024-02" 12 false "usage-*.log" >/dev/null
assert_file "$work_dir/archive/usage-2024-01.log.gz" "january archive"
assert_file "$work_dir/archive/usage-2024-02.log.gz" "february archive"
assert_absent "$work_dir/logs/usage-2024-01.log" "january source removed"
assert_absent "$work_dir/logs/usage-2024-02.log" "february source removed"
assert_file "$work_dir/logs/usage-2024-03.log" "march source retained"
if gzip -t "$work_dir/archive/usage-2024-01.log.gz"; then pass; else fail "archive gzip invalid"; fi

mkdir -p "$work_dir/drylogs" "$work_dir/dryarchive"
printf 'tokens=1\n' > "$work_dir/drylogs/usage-2024-01.log"
rotate_usage_logs "$work_dir/drylogs" "$work_dir/dryarchive" "2024-01" 12 true "usage-*.log" >/dev/null
assert_file "$work_dir/drylogs/usage-2024-01.log" "dry run source retained"
assert_absent "$work_dir/dryarchive/usage-2024-01.log.gz" "dry run archive absent"

mkdir -p "$work_dir/prune"
for month in 01 02 03; do
  printf 'x\n' | gzip -c > "$work_dir/prune/usage-2024-$month.log.gz"
done
prune_archives "$work_dir/prune" 2 false
assert_absent "$work_dir/prune/usage-2024-01.log.gz" "old archive pruned"
assert_file "$work_dir/prune/usage-2024-02.log.gz" "newer archive kept"
assert_file "$work_dir/prune/usage-2024-03.log.gz" "newest archive kept"

printf 'tests passed=%d failed=%d\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
