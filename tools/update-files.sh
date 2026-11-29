#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
cd "$(dirname "$0")/.."
git ls-files engine server/stsync uninstall.sh | LC_ALL=C sort | while read -r f; do
    printf '%s  %s\n' "$(git show ":$f" | sha256sum | cut -d' ' -f1)" "$f"
done > server/files.sha256
