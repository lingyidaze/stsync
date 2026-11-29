#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu
TAG=$1
OUT=$(mkdir -p "$2" && cd "$2" && pwd)
cd "$(dirname "$0")/.."
value() { sed -n "s/^$1=//p" install.sh; }
NODE_VERSION=$(value NODE_VERSION)
TTSYNC_VERSION=$(value TTSYNC_VERSION)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

for ARCH in x64 arm64; do
    NAME="stsync-$TAG-linux-$ARCH"
    DIR="$WORK/$NAME"
    mkdir -p "$DIR/offline"
    git archive HEAD | tar -x -C "$DIR"

    T="node-$NODE_VERSION-linux-$ARCH.tar.xz"
    curl -fsSL "https://nodejs.org/dist/$NODE_VERSION/$T" -o "$DIR/offline/$T"
    echo "$(value "NODE_SHA256_$ARCH")  $DIR/offline/$T" | sha256sum -c -

    B="tt-sync-linux-$ARCH"
    curl -fsSL "https://github.com/Darkatse/TT-Sync/releases/download/$TTSYNC_VERSION/$B" -o "$DIR/offline/$B"
    echo "$(value "TTSYNC_SHA256_$ARCH")  $DIR/offline/$B" | sha256sum -c -

    tar -czf "$OUT/$NAME.tar.gz" -C "$WORK" "$NAME"
done
(cd "$OUT" && sha256sum stsync-*.tar.gz > SHA256SUMS.txt)
