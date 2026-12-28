#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
umask 077
source_dir="../../services/media"
for file in server.py adapters.py jobs.py; do
  [[ -f "$source_dir/$file" ]] || { echo "Hiányzó $file. A gyökérben futtasd: git submodule update --init --recursive" >&2; exit 1; }
done
[[ ${1:-} != check-source ]] || exit 0
[[ $(uname -s) == Linux && $(uname -m) == aarch64 && $EUID != 0 ]] || { echo "Jetsonon, normál felhasználóként indítsd."; exit 1; }
bash ../jetson-downloads/setup.sh check
dir="$HOME/.config/home-control"
dest="$HOME/.local/share/home-control/media"
install -d -m700 "$dir" "$dest"
case ${1:-} in
  prepare)
    if [[ ! -e "$dir/media.env" ]]; then
      python3 -c 'from pathlib import Path;import secrets;print(Path("media.env.example").read_text().replace("HC_MEDIA_TOKEN=", "HC_MEDIA_TOKEN="+secrets.token_urlsafe(36)))' > "$dir/media.env"
    fi
    mkdir -p state/prowlarr state/jellyfin
    docker compose --env-file ../jetson-downloads/.env config --quiet
    docker compose --env-file ../jetson-downloads/.env up -d
    echo "Állítsd be a helyi kezelőfelületeket és a ~/.config/home-control/media.env fájlt."
    ;;
  up)
    test -s "$dir/media.env"
    for key in HC_MEDIA_TOKEN INDEXER_ID PROWLARR_KEY QB_USER QB_PASSWORD JELLYFIN_KEY; do
      grep -q "^$key=." "$dir/media.env" || { echo "Hiányzó mező: $key"; exit 1; }
    done
    chmod 600 "$dir/media.env"
    grep -E '^MEDIA_(UUID|MOUNT)=[a-zA-Z0-9_/-]+$' ../jetson-downloads/.env > "$dir/media-volume.env"
    install -m600 "$source_dir/server.py" "$source_dir/adapters.py" "$source_dir/jobs.py" "$dest/"
    install -Dm644 home-control-media.service "$HOME/.config/systemd/user/home-control-media.service"
    systemctl --user daemon-reload
    systemctl --user enable home-control-media.service
    systemctl --user restart home-control-media.service
    ;;
  *) echo "Használat: bash setup.sh prepare | up"; exit 1 ;;
esac
