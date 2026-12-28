#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
umask 077
source_dir="../../services/media"
for file in server.py adapters.py jobs.py catalog/{catalog,tmdb,discover,http}.cjs jellyfin/{service,http,cast,personal,uploads,batch,importer}.cjs; do
  [[ -f "$source_dir/$file" ]] || { echo "Hiányzó $file. A gyökérben futtasd: git submodule update --init --recursive" >&2; exit 1; }
done
[[ ${1:-} != check-source ]] || exit 0
[[ $(uname -s) == Linux && $(uname -m) == aarch64 && $EUID != 0 ]] || { echo "Jetsonon, normál felhasználóként indítsd."; exit 1; }
[[ ${1:-} == catalog || ${1:-} == jellyfin ]] || bash ../jetson-downloads/setup.sh check
dir="$HOME/.config/home-control"
dest="$HOME/.local/share/home-control/media"
install -d -m700 "$dir" "$dest"
case ${1:-} in
  jellyfin)
    /usr/bin/node -e 'if (+process.versions.node.split(".")[0] < 22) process.exit(1)'
    grep -q '^HC_MEDIA_TOKEN=.' "$dir/media.env" || { echo "Hiányzó Media kulcs."; exit 1; }
    grep '^HC_MEDIA_TOKEN=' "$dir/media.env" > "$dir/jellyfin-media.env"
    chmod 600 "$dir/jellyfin-media.env"
    install -d -m700 "$dest/jellyfin"
    install -m600 "$source_dir"/jellyfin/{service,http,cast,personal,uploads,batch,importer}.cjs "$dest/jellyfin/"
    install -Dm644 home-control-jellyfin.service "$HOME/.config/systemd/user/home-control-jellyfin.service"
    systemctl --user daemon-reload
    systemctl --user enable home-control-jellyfin.service
    systemctl --user restart home-control-jellyfin.service
    ;;
  catalog)
    /usr/bin/node -e 'if (+process.versions.node.split(".")[0] < 22) process.exit(1)'
    grep -q '^HC_MEDIA_TOKEN=.' "$dir/media.env" || { echo "Hiányzó Media kulcs."; exit 1; }
    grep -Eq '^(HC_TMDB_TOKEN|SEERR_API_KEY)=.+' "$dir/catalog.env" || { echo "Állítsd be a catalog.env fájlt."; exit 1; }
    grep '^HC_MEDIA_TOKEN=' "$dir/media.env" > "$dir/catalog-media.env"
    chmod 600 "$dir/catalog.env" "$dir/catalog-media.env"
    install -d -m700 "$dest/catalog"
    install -m600 "$source_dir"/catalog/{catalog,tmdb,discover,http}.cjs "$dest/catalog/"
    install -Dm644 home-control-catalog.service "$HOME/.config/systemd/user/home-control-catalog.service"
    systemctl --user daemon-reload
    systemctl --user enable home-control-catalog.service
    systemctl --user restart home-control-catalog.service
    ;;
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
  *) echo "Használat: bash setup.sh prepare | up | catalog | jellyfin"; exit 1 ;;
esac
