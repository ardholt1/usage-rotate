# shellcheck shell=bash

trim() {
  local value=$1
  value=${value#"${value%%[![:space:]]*}"}
  value=${value%"${value##*[![:space:]]}"}
  printf '%s' "$value"
}

config_get() {
  local key=$1 file=$2 line value
  [ -f "$file" ] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    line=${line%%#*}
    line=$(trim "$line")
    [ -n "$line" ] || continue
    case $line in
      "$key":*)
        value=${line#*:}
        value=$(trim "$value")
        value=${value#\"}
        value=${value%\"}
        value=${value#\'}
        value=${value%\'}
        printf '%s\n' "$value"
        return 0
        ;;
    esac
  done < "$file"
  return 1
}

is_month() {
  [[ $1 =~ ^[0-9]{4}-(0[1-9]|1[0-2])$ ]]
}

is_count() {
  [[ $1 =~ ^[0-9]+$ ]]
}

previous_month() {
  local month=${1:-}
  if [ -n "$month" ]; then
    date -d "$month-01 -1 month" +%Y-%m
  else
    date -d "last month" +%Y-%m
  fi
}

config_bool() {
  case $(printf '%s' "$1" | tr '[:upper:]' '[:lower:]') in
    true|yes|1) printf 'true' ;;
    *) printf 'false' ;;
  esac
}

rotate_usage_logs() {
  local log_dir=$1 archive_dir=$2 cutoff_month=$3 retention=$4 dry_run=$5 pattern=${6:-usage-*.log}
  local file base month target rotated=0 skipped=0
  if [ ! -d "$log_dir" ]; then
    printf 'log directory not found: %s\n' "$log_dir" >&2
    return 2
  fi
  if ! is_month "$cutoff_month"; then
    printf 'invalid cutoff month: %s\n' "$cutoff_month" >&2
    return 2
  fi
  if [ "$dry_run" != true ]; then
    mkdir -p "$archive_dir"
  fi
  shopt -s nullglob
  for file in "$log_dir"/$pattern; do
    [ -f "$file" ] || continue
    base=$(basename "$file" .log)
    month=${base#usage-}
    if ! is_month "$month"; then
      printf 'skip unrecognised log: %s\n' "$file" >&2
      skipped=$((skipped + 1))
      continue
    fi
    if [[ $month > $cutoff_month ]]; then
      continue
    fi
    target="$archive_dir/$base.log.gz"
    if [ -e "$target" ]; then
      printf 'archive exists: %s\n' "$target" >&2
      skipped=$((skipped + 1))
      continue
    fi
    if [ "$dry_run" = true ]; then
      printf 'would rotate %s -> %s\n' "$file" "$target"
    else
      gzip -c "$file" > "$target"
      rm -f "$file"
    fi
    rotated=$((rotated + 1))
  done
  shopt -u nullglob
  if [ "$dry_run" != true ] && [ "$retention" -gt 0 ]; then
    prune_archives "$archive_dir" "$retention" "$dry_run"
  fi
  printf 'rotated=%d skipped=%d cutoff=%s\n' "$rotated" "$skipped" "$cutoff_month"
}

prune_archives() {
  local archive_dir=$1 retention=$2 dry_run=${3:-false}
  local -a archives=()
  local file index remove_count
  shopt -s nullglob
  archives=("$archive_dir"/usage-*.log.gz)
  shopt -u nullglob
  if [ "${#archives[@]}" -le "$retention" ]; then
    return 0
  fi
  mapfile -t archives < <(printf '%s\n' "${archives[@]}" | sort)
  remove_count=$((${#archives[@]} - retention))
  for ((index = 0; index < remove_count; index++)); do
    file=${archives[index]}
    if [ "$dry_run" = true ]; then
      printf 'would prune %s\n' "$file"
    else
      rm -f "$file"
    fi
  done
}
