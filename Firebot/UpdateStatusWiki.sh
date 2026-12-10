#!/bin/bash
set -e

if [ "$#" -lt 3 ] || [ "$#" -gt 4 ]; then
  printf 'Usage: %s success|failure FDS_REVISION SMV_REVISION [WIKI_REPO]\n' "${0##*/}" >&2
  exit 2
fi

status=$1
fds_revision=$2
smv_revision=$3
wiki_repo=${4:-}
wiki_branch=master
commit=1
page=Firebot-Status.md
page_title="### Status - $(LC_ALL=C date '+%a %b %-d %I:%M:%S %p %Z %Y')"

case "$status" in
  success) icon=:green_circle: ;;
  failure) icon=:red_circle: ;;
  *) printf 'Invalid Firebot status: %s\n' "$status" >&2; exit 2 ;;
esac

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(cd -- "$script_dir/../.." && pwd)
wiki_repo=${4:-"$repo_root/wikis"}
if [ "$(git -C "$wiki_repo" rev-parse --is-inside-work-tree --show-prefix 2>/dev/null)" != true ]; then
  printf 'Wiki checkout not found: %s\n' "$wiki_repo" >&2
  exit 1
fi

revision_date() {
  local checkout=$1 revision=$2 ref timestamp
  ref=${revision%-dirty}
  if [[ "$ref" =~ -g([[:xdigit:]]+)$ ]]; then
    ref=${BASH_REMATCH[1]}
  fi
  if ! timestamp=$(git -C "$checkout" show -s --format=%ct --end-of-options "${ref}^{commit}" --); then
    printf 'Cannot resolve revision %s in %s\n' "$revision" "$checkout" >&2
    return 1
  fi
  LC_ALL=C date -d "@$timestamp" '+%b %-d %H:%M %Y'
}

fds_date=$(revision_date "$repo_root/fds" "$fds_revision")
smv_date=$(revision_date "$repo_root/smv" "$smv_revision")
entry="**$status** $fds_revision/$fds_date, $smv_revision/$smv_date"
row="$icon $entry<br>"

current_branch=$(git -C "$wiki_repo" symbolic-ref --quiet --short HEAD || :)
if [ "$current_branch" != "$wiki_branch" ]; then
  printf '***warning: found branch %s, was expecting branch %s. Firebot status page not updated.\n' "${current_branch:-"(detached HEAD)"}" "$wiki_branch" >&2
  exit 1
fi
if [ -n "$(git -C "$wiki_repo" status --porcelain -- "$page")" ]; then
  printf '***warning: local changes found in Firebot status page. Status page not updated.\n' >&2
  exit 1
fi

if [ "$commit" == "1" ]; then
  git -C "$wiki_repo" fetch origin
  git -C "$wiki_repo" merge --ff-only "origin/$wiki_branch"
  other_changes=$(git -C "$wiki_repo" log -m --full-history --format= --name-only "origin/$wiki_branch..HEAD" -- . ":(exclude)$page")
  if [ -n "$other_changes" ]; then
    printf '***warning: local commits include files other than %s. Firebot status page not updated.\n' "$page" >&2
    exit 1
  fi
fi

page_path="$wiki_repo/$page"
newpage=$(mktemp -- "$wiki_repo/.$page.XXXXXX")
trap 'rm -f -- "$newpage"' EXIT

if [ -f "$page_path" ]; then
  result=0
  awk -v entry="$entry" -v row="$row" -v page_title="$page_title" '
    {
      lines[NR] = $0
      if (!heading && /^#+[[:space:]]+Status History[[:space:]]*$/) heading = NR
      if (heading && NR > heading) {
        existing = $0
        sub(/^:(green|purple|red)_circle:[[:space:]]+/, "", existing)
        sub(/[[:space:]]+$/, "", existing)
        sub(/<br[[:space:]]*\/?>$/, "", existing)
        sub(/[[:space:]]+$/, "", existing)
        if (existing == entry) duplicate = 1
      }
    }
    END {
      if (duplicate) exit 3
      old_title = lines[1] ~ /^### Status - / ||
                  lines[1] ~ /^### (Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)[[:space:]]+[0-9]+[[:space:]]+[0-9][0-9]:[0-9][0-9]/
      print page_title
      if (!old_title && NR) print ""
      first_entry = heading + 1
      while (first_entry <= NR && lines[first_entry] ~ /^[[:space:]]*$/) first_entry++
      for (i = old_title ? 2 : 1; i <= NR; i++) {
        if (heading && i > heading && i < first_entry) continue
        print lines[i]
        if (i == heading) {
          print ""
          print row
        }
      }
      if (!heading) {
        if (NR) print ""
        print "### Status History"
        print ""
        print row
      }
    }
  ' "$page_path" > "$newpage" || result=$?
  if [ "$result" -eq 3 ]; then
    exit 0
  fi
  if [ "$result" -ne 0 ]; then
    exit "$result"
  fi
else
  printf '%s\n' "$page_title" '' '[Nightly Bundles/Manuals](https://github.com/firemodels/test_bundles/releases/tag/FDS_TEST)' '' \
    '### Status History' '' "$row" > "$newpage"
fi

chmod 644 -- "$newpage"
mv -f -- "$newpage" "$page_path"
if [ "$commit" == "1" ]; then
  git -C "$wiki_repo" add -- "$page"
  git -C "$wiki_repo" commit --only -m 'firebot: update status history' -- "$page"
  git -C "$wiki_repo" push origin "$wiki_branch"
fi
