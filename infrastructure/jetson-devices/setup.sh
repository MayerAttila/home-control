#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
src=../../services/devices
for file in package.json package-lock.json server.cjs tv.cjs remote.cjs media.cjs jellyfin.cjs power.cjs status.cjs discovery.cjs; do
  [[ -f "$src/$file" ]] || { echo "Hiányzó Devices modul. Futtasd a git submodule update --init --recursive parancsot."; exit 1; }
done
[[ ${1:-} != check-source ]] || exit 0
[[ ${1:-} == up && $(uname -s) == Linux && $EUID != 0 ]] || exit 1
/usr/bin/node -e 'const [major,minor]=process.versions.node.split(".").map(Number);if(major<22||(major===22&&minor<12))process.exit(1)'
conf="$HOME/.config/home-control"
dest="$HOME/.local/share/home-control/devices"
install -d -m700 "$conf" "$dest" "$HOME/.config/systemd/user"
grep '^HC_MEDIA_TOKEN=.' "$conf/media.env" > "$conf/devices-media.env"
if [[ ! -e "$conf/devices.env" ]]; then
  /usr/bin/node -e 'console.log("HC_DEVICES_TOKEN="+require("node:crypto").randomBytes(32).toString("hex"))' > "$conf/devices.env"
fi
chmod 600 "$conf/devices.env" "$conf/devices-media.env"
install -m600 "$src"/*.cjs "$src"/package*.json "$dest/"
(cd "$dest" && npm ci --omit=dev --ignore-scripts --no-audit --no-fund)
install -m644 home-control-devices.service "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable home-control-devices.service
systemctl --user restart home-control-devices.service
if systemctl --user is-active --quiet home-control-api.service; then
  systemctl --user restart home-control-api.service
fi
