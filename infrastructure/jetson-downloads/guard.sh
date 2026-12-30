#!/bin/sh
set -eu
# Docker restarts containers without running the host setup script.
test -n "$MEDIA_UUID"
test "$(cat /data/.home-control-volume)" = "$MEDIA_UUID" || exit 1
for d in incomplete movies series; do
  test -d "/data/$d" && test ! -L "/data/$d" || exit 1
done
test -s /config/qBittorrent/qBittorrent.conf
test -s /vuetorrent/index.html || test -s /vuetorrent/public/index.html
exec /init
