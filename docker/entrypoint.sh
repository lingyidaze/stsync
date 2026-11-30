#!/bin/sh
# SPDX-License-Identifier: AGPL-3.0-only
set -eu

BASE=${STSYNC_BASE:-/data}
WORKSPACE=${STSYNC_WORKSPACE:-$BASE/workspace}
PUBLIC_PORT=${STSYNC_PORT:-8443}
HOST=${STSYNC_HOST:-}
TAURITAVERN=${STSYNC_TAURITAVERN:-1}
LISTEN=0.0.0.0:8443
TTSYNC_LISTEN=127.0.0.1:18443
NODE=/opt/stsync/node/bin/node
ENGINE="$NODE /opt/stsync/engine/bin/stsync-engine.mjs --base $BASE"
TTSYNC=/opt/stsync/tt-sync/tt-sync
RUN=/run/stsync

log() { echo "[stsync] $*"; }
fail() { echo "[stsync] ✗ $*" >&2; exit 1; }

public_ip() {
    "$NODE" -e '
        const urls = ["https://api.ipify.org", "https://4.ipw.cn", "https://ifconfig.me/ip"];
        (async () => {
            for (const u of urls) {
                try {
                    const ip = (await (await fetch(u, { signal: AbortSignal.timeout(8000) })).text()).trim();
                    if (/^\d+\.\d+\.\d+\.\d+$/.test(ip)) { console.log(ip); return; }
                } catch {}
            }
            process.exit(1);
        })();'
}

if [ "$WORKSPACE" = "$BASE/workspace" ]; then
    EXTERNAL=0
    RUN_UID=${PUID:-1000}
    RUN_GID=${PGID:-1000}
else
    [ -f "$WORKSPACE/server.js" ] && [ -d "$WORKSPACE/data" ] \
        || fail "$WORKSPACE 不是 SillyTavern / Luker 的根目录（应包含 server.js 和 data/），请检查挂载"
    EXTERNAL=1
    RUN_UID=${PUID:-$(stat -c %u "$WORKSPACE/data")}
    RUN_GID=${PGID:-$(stat -c %g "$WORKSPACE/data")}
fi
getent group stsync >/dev/null || groupadd -o -g "$RUN_GID" stsync
getent passwd stsync >/dev/null || useradd -o -u "$RUN_UID" -g stsync -M -d "$BASE" -s /usr/sbin/nologin stsync
groupmod -o -g "$RUN_GID" stsync
usermod -o -u "$RUN_UID" -g stsync stsync
RUN_AS="stsync:stsync"

mkdir -p "$BASE/state" "$RUN"
[ "$EXTERNAL" = 1 ] || mkdir -p "$WORKSPACE/data/default-user"

if [ ! -f "$BASE/config.json" ]; then
    [ -n "$HOST" ] || HOST=$(public_ip) || fail "无法自动获取公网 IP，请用环境变量 STSYNC_HOST 指定服务器 IP 或域名"
    (cd "$BASE" && $ENGINE init --workspace "$WORKSPACE" --url "https://$HOST:$PUBLIC_PORT" --listen "$LISTEN" >/dev/null)
    FRESH=1
else
    FRESH=0
fi

"$NODE" -e '
    const fs = require("fs");
    const [f, ws, runAs, listen, host, port, tt, ttListen, base] = process.argv.slice(1);
    const c = JSON.parse(fs.readFileSync(f, "utf8"));
    c.workspace = ws; c.runAs = runAs; c.trash = true; c.listen = listen;
    if (host) c.url = `https://${host}:${port}`;
    else c.url = c.url.replace(/:\d+(\/|$)/, `:${port}$1`);
    if (tt === "1") {
        c.tauritavern = { enabled: true, binary: "/opt/stsync/tt-sync/tt-sync", stateDir: `${base}/tauritavern`,
            configFile: `${base}/tauritavern/config.toml`, upstream: `https://${ttListen}` };
    } else {
        c.tauritavern = { enabled: false };
    }
    fs.writeFileSync(f, JSON.stringify(c, null, 2));
' "$BASE/config.json" "$WORKSPACE" "$RUN_AS" "$LISTEN" "$HOST" "$PUBLIC_PORT" "$TAURITAVERN" "$TTSYNC_LISTEN" "$BASE"

if [ "$TAURITAVERN" = 1 ]; then
    mkdir -p "$BASE/tauritavern"
    chown -R "$RUN_AS" "$BASE/tauritavern"
    chmod 0700 "$BASE/tauritavern"
    if [ ! -f "$BASE/tauritavern/config.toml" ]; then
        url=$(sed -n 's/.*"url": *"\([^"]*\)".*/\1/p' "$BASE/config.json")
        runuser -u stsync -- "$TTSYNC" --quiet --state-dir "$BASE/tauritavern" --config-file "$BASE/tauritavern/config.toml" \
            init --path "$WORKSPACE" --layout silly-tavern --public-url "$url" --listen "$TTSYNC_LISTEN" >/dev/null
    fi
    sed -i "s#^workspace_path = .*#workspace_path = \"$WORKSPACE\"#" "$BASE/tauritavern/config.toml"
fi

chown -R "$RUN_AS" "$BASE/state"
[ "$EXTERNAL" = 1 ] || chown -R "$RUN_AS" "$WORKSPACE"
/usr/local/sbin/stsync key >/dev/null
chown "root:stsync" "$BASE/config.json" "$BASE/apikey"
chmod 0640 "$BASE/config.json" "$BASE/apikey"

if [ -f "$BASE/pairing.autolock" ]; then
    : > "$BASE/pairing.locked"
    rm -f "$BASE/pairing.autolock" "$BASE/pairing.autolock.pid"
    log "容器重启时自动关闭了限时开放的新设备接入"
fi

if [ "$FRESH" = 1 ]; then
    log "首次启动，已完成初始化"
fi
/usr/local/sbin/stsync key | sed 's/^/[stsync] /'
log "管理命令：docker exec -it <容器名> stsync"

[ "$EXTERNAL" = 1 ] && umask 0022 || umask 0077
PIDS=
stop() {
    for p in $PIDS; do kill "$p" 2>/dev/null || true; done
    wait 2>/dev/null || true
    exit "${1:-0}"
}
trap 'stop 0' INT TERM

if [ "$TAURITAVERN" = 1 ]; then
    setpriv --reuid=stsync --regid=stsync --init-groups "$TTSYNC" --state-dir "$BASE/tauritavern" --config-file "$BASE/tauritavern/config.toml" serve &
    echo $! > "$RUN/tauritavern.pid"
    PIDS="$PIDS $!"
fi
(cd "$BASE" && exec setpriv --reuid=stsync --regid=stsync --init-groups $ENGINE serve) &
echo $! > "$RUN/engine.pid"
PIDS="$PIDS $!"

while :; do
    for p in $PIDS; do
        if ! kill -0 "$p" 2>/dev/null; then
            log "进程 $p 已退出，停止容器（由 Docker 按重启策略拉起）"
            stop 1
        fi
    done
    sleep 5
done
