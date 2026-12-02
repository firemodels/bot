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
  awk -F ';' 'NF >= 8 {
    icon = ":green_circle:"
    if ($8 == "2") icon = ":purple_circle:"
    if ($8 == "3") icon = ":red_circle:"
    printf "%s **%s**\n\n", icon, $1
    printf "- [FDS Revision: %s](https://github.com/firemodels/fds/commit/%s)\n", $5, $4
    printf "- FDS Revision date: %s\n", $2
    if ($11 != "" && $12 != "")
      printf "- [SMV Revision: %s](https://github.com/firemodels/smv/commit/%s)\n", $12, $11
    if ($13 != "") printf "- SMV Revision date: %s\n", $13
    if ($9 != "") printf "- Total time: %s s\n", $9
    if ($10 != "") printf "- Host: %s\n", $10
    print ""
  }'
}

if [ ! -d "$historydir" ]; then
  printf 'History directory not found: %s\n' "$historydir" >&2
  exit 1
fi

history=$(read_history | sort -t ';' -k 7,7nr | head -n "$history_limit" | add_smv_dates)

if [ -z "$body_only" ]; then
  printf '## %s Summary\n\n---\n\n' "$title"
  printf '### Status - %s\n\n' "$(date)"
  printf '%s\n' "$history" | head -n 1 | format_status

  printf '### Time History\n\n'
  printf '| FDS revision | Total time (s) |\n| --- | ---: |\n'
  printf '%s\n' "$history" | awk -F ';' '$9 != "" {
    printf "| [%s](https://github.com/firemodels/fds/commit/%s) | %s |\n", $5, $4, $9
  }'

  cat <<'EOF'

### Nightly Bundles/Manuals

[Nightly Bundles/Manuals](https://github.com/firemodels/test_bundles/releases/tag/FDS_TEST)

### Status History

EOF
fi

printf '%s\n' "$history" | format_status
