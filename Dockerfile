# SPDX-License-Identifier: AGPL-3.0-only
FROM debian:bookworm-slim AS ttsync
ARG APT_MIRROR=
COPY install.sh /tmp/install.sh
RUN { [ -z "$APT_MIRROR" ] || sed -i "s#deb.debian.org#$APT_MIRROR#g" /etc/apt/sources.list.d/debian.sources; }     && apt-get update -qq && apt-get install -y -qq --no-install-recommends curl ca-certificates >/dev/null \
    && case "$(dpkg --print-architecture)" in amd64) ARCH=x64 ;; arm64) ARCH=arm64 ;; *) echo "不支持的 CPU 架构：$(dpkg --print-architecture)" >&2; exit 1 ;; esac \
    && VERSION=$(sed -n 's/^TTSYNC_VERSION=//p' /tmp/install.sh) \
    && SUM=$(sed -n "s/^TTSYNC_SHA256_$ARCH=//p" /tmp/install.sh) \
    && URL="https://github.com/Darkatse/TT-Sync/releases/download/$VERSION/tt-sync-linux-$ARCH" \
    && for p in "" https://ghfast.top/ https://gh-proxy.com/ https://ghproxy.net/; do \
           curl -fsSL --connect-timeout 8 --speed-limit 8192 --speed-time 20 "$p$URL" -o /tt-sync && echo "$SUM  /tt-sync" | sha256sum -c - && break; \
       done \
    && echo "$SUM  /tt-sync" | sha256sum -c - \
    && chmod 0755 /tt-sync

FROM node:24-bookworm-slim
ARG APT_MIRROR=
RUN { [ -z "$APT_MIRROR" ] || sed -i "s#deb.debian.org#$APT_MIRROR#g" /etc/apt/sources.list.d/debian.sources; }     && apt-get update -qq && apt-get install -y -qq --no-install-recommends openssl ca-certificates tini >/dev/null \
    && rm -rf /var/lib/apt/lists/* \
    && mkdir -p /opt/stsync/node/bin /opt/stsync/tt-sync \
    && ln -s /usr/local/bin/node /opt/stsync/node/bin/node
COPY --from=ttsync /tt-sync /opt/stsync/tt-sync/tt-sync
COPY engine /opt/stsync/engine
COPY server/stsync /usr/local/sbin/stsync
COPY docker/entrypoint.sh /usr/local/bin/stsync-entrypoint
RUN chmod 0755 /usr/local/sbin/stsync /usr/local/bin/stsync-entrypoint
ENV STSYNC_CONTAINER=1 STSYNC_BASE=/data
VOLUME /data
EXPOSE 8443
ENTRYPOINT ["tini", "--", "stsync-entrypoint"]
