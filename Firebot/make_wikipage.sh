#!/bin/bash

historydir=~/.firebot/history
title=Firebot
body_only=
history_limit=180

while getopts 'bs' option; do
  case $option in
    b) body_only=1 ;;
    s)
      historydir=~/.smokebot/history
      title=Smokebot
      ;;
    *) exit 2 ;;
  esac
done

read_history() {
  local file
  for file in "$historydir"/*.txt; do
    [ -f "$file" ] || continue
    case ${file##*/} in
      *compiler*|*warning*|*error*) continue ;;
    esac
    head -n 10 "$file"
  done
}

add_smv_dates() {
  local smvrepo record smv_hash smv_date unused
  smvrepo="$(dirname -- "${BASH_SOURCE[0]}")/../../smv"

  while IFS= read -r record; do
    IFS=';' read -r unused unused unused unused unused unused unused unused unused unused smv_hash unused smv_date <<< "$record"
    if [[ -z "$smv_date" && "$smv_hash" =~ ^[0-9a-f]{40}$ ]]; then
      if smv_date=$(git -C "$smvrepo" log -1 --format=%cd --date=local "$smv_hash" 2>/dev/null); then
        record="${record%;};$smv_date"
      fi
    fi
    printf '%s\n' "$record"
  done
}

format_status() {
  awk -F ';' '
  function wiki_date(value) {
    sub(/^(Mon|Tue|Wed|Thu|Fri|Sat|Sun)[[:space:]]+/, "", value)
    if (match(value, /[0-9][0-9]:[0-9][0-9]:[0-9][0-9]/))
      value = substr(value, 1, RSTART + 4) substr(value, RSTART + RLENGTH)
    return value
  }

  NF >= 8 {
    icon = ":green_circle:"
    if ($8 == "2") icon = ":purple_circle:"
    if ($8 == "3") icon = ":red_circle:"
    status = $1
    sub(/^Build /, "", status)
    printf "%s **%s** [%s](https://github.com/firemodels/fds/commit/%s)/%s", icon, status, $5, $4, wiki_date($2)
    if ($11 != "" && $12 != "") {
      printf ", [%s](https://github.com/firemodels/smv/commit/%s)", $12, $11
      if ($13 != "") printf "/%s", wiki_date($13)
    }
    printf "\n\n"
    if ($9 != "") printf "- Total time: %s s\n", $9
    print ""
  }'
}

if [ ! -d "$historydir" ]; then
  printf 'History directory not found: %s\n' "$historydir" >&2
  exit 1
fi

history=$(read_history | sort -t ';' -k 7,7nr | head -n "$history_limit" | add_smv_dates)

if [ -z "$body_only" ]; then
  printf '### %s\n\n' "$(date "+%b %e %H:%M %Z %Y")"

  cat <<'EOF'

[Nightly Bundles/Manuals](https://github.com/firemodels/test_bundles/releases/tag/FDS_TEST)

### Status History

EOF
fi

printf '%s\n' "$history" | format_status
