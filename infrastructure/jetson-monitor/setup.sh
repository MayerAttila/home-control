#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ ${1:-} != mobile ]]; then
  source_dir="../../services/monitor"
  for file in monitor.py; do
    [[ -f "$source_dir/$file" ]] || { echo "Hiányzó $file. A gyökérben futtasd: git submodule update --init --recursive" >&2; exit 1; }
  done
  [[ ${1:-} != check-source ]] || exit 0
fi
[[ $(uname -s) == Linux && $(uname -m) == aarch64 && $EUID != 0 ]] || { echo "Jetsonon, normál felhasználóként indítsd."; exit 1; }
case ${1:-} in
  monitor)
    test -x /usr/bin/python3
    install -Dm644 "$source_dir/monitor.py" "$HOME/.local/share/home-control/monitor.py"
    install -Dm644 home-control-monitor.service "$HOME/.config/systemd/user/home-control-monitor.service"
    if test -f ../jetson-downloads/.env; then
      install -d -m700 "$HOME/.config/home-control"
      grep -E '^MEDIA_(UUID|MOUNT)=[a-zA-Z0-9_./-]+$' ../jetson-downloads/.env > "$HOME/.config/home-control/volume.env"
    fi
    systemctl --user daemon-reload
    systemctl --user enable home-control-monitor.service
    systemctl --user restart home-control-monitor.service
    ;;
  mobile)
    command -v tailscale >/dev/null
    curl -fsS --max-time 4 http://127.0.0.1:8096/System/Info/Public | python3 -c 'import json,sys; sys.exit(0 if json.load(sys.stdin).get("Id") else 1)'
    tailscale status --json | python3 -c 'import json,sys; sys.exit(0 if json.load(sys.stdin).get("BackendState")=="Running" else "Előbb jelentkezz be a Tailscale-be.")'
    sudo tailscale serve status --json | python3 -c 'import json,sys; cfg=json.load(sys.stdin) or {}; sys.exit("Már van Serve vagy Funnel konfiguráció, ellenőrizd kézzel." if any(cfg.values()) else 0)'
    sudo tailscale serve --bg --https=443 http://127.0.0.1:8096
    tailscale serve status
    ;;
  *) echo "Használat: bash setup.sh monitor | mobile"; exit 1 ;;
esac
