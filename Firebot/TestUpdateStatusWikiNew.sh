#!/bin/bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "$0")" && pwd)
repo_root=$(cd -- "$script_dir/../.." && pwd)

fds_revision=$(git -C "$repo_root/fds" describe --abbrev=7 --long --dirty)
smv_revision=$(git -C "$repo_root/smv" describe --abbrev=7 --long --dirty)

exec bash "$script_dir/UpdateStatusWiki.sh" success "$fds_revision" "$smv_revision"
