#!/bin/bash
set -e

wiki_repo=${1:-}
wiki_branch=master
page=Firebot-Status.md

if [ -z "$wiki_repo" ] || [ "$#" -gt 1 ]; then
  printf 'Usage: %s WIKI_REPO\n' "${0##*/}" >&2
  exit 2
fi

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
cd -- "$wiki_repo"
if [ "$(git rev-parse --show-prefix)" != "" ] ||
   [ "$(git rev-parse --is-inside-work-tree)" != true ]; then
  printf 'Expected the root of a wiki checkout: %s\n' "$wiki_repo" >&2
  exit 1
fi

current_branch=$(git symbolic-ref --quiet --short HEAD)
if [ -n "$wiki_branch" ] && [ "$current_branch" != "$wiki_branch" ]; then
  printf 'Expected branch %s in %s, found %s\n' "$wiki_branch" "$wiki_repo" "$current_branch" >&2
  exit 1
fi

if [ -n "$(git status --porcelain -- "$page")" ]; then
  printf 'Commit or set aside local changes to %s before updating it.\n' "$page" >&2
  exit 1
fi

newpage=$(mktemp)
trap 'rm -f -- "$newpage"' EXIT
"$script_dir/make_wikipage.sh" > "$newpage"

# Ignore the generated status timestamp when checking for content changes.
if [ -f "$page" ] && cmp -s \
  <(sed '/^### Status - /d' "$page") \
  <(sed '/^### Status - /d' "$newpage"); then
  chmod 644 -- "$page"
  exit 0
fi

cp -- "$newpage" "$page"
chmod 644 -- "$page"
git remote update 
git merge origin/master
git add -- "$page"
git commit --only -m "firebot: update firebot status wiki page $(date)" -- "$page"
git push origin $wiki_branch
