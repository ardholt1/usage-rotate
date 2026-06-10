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
