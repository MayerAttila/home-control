#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
umask 077
unset MEDIA_MOUNT MEDIA_UUID MEDIA_UID MEDIA_GID
die() { echo "$*" >&2; exit 1; }

# Only read literal values we generate. Never execute an env file.
value() { sed -n "s/^$1=//p" .env; }
check_disk() {
  [[ $mount =~ ^/[a-zA-Z0-9_/-]+$ && $mount != / && $(realpath -e "$mount") == "$mount" ]] || die "Hibás csatolási pont."
  [[ $uuid =~ ^[a-zA-Z0-9-]+$ ]] || die "Hibás UUID."
  mountpoint -q "$mount" || die "A lemez nincs csatolva."
  [[ $(findmnt -rn -M "$mount" -o UUID) == "$uuid" ]] || die "Eltérő lemezazonosító."
  [[ $(stat -c %d "$mount") != "$(stat -c %d /)" ]] || die "A rendszerlemez nem használható."
  data="$mount/home-control"
  for dir in "$data" "$data/incomplete" "$data/movies" "$data/series" "$data/.home-control-volume"; do
    [[ ! -L $dir ]] || die "Szimbolikus link: $dir"
    if [[ -e $dir ]]; then
      [[ $(stat -c %d "$dir") == "$(stat -c %d "$mount")" ]] || die "Másik kötet: $dir"
    fi
  done
  df -h "$mount"
}
check_host() {
  [[ $(uname -s) == Linux && $(uname -m) == aarch64 ]] || die "ARM64 Linux szükséges."
  (( EUID != 0 )) || die "Normál felhasználóval futtasd."
  docker compose version
  [[ $(docker info --format '{{.Architecture}}') == aarch64 || $(docker info --format '{{.Architecture}}') == arm64 ]] || die "ARM64 Docker szükséges."
}
fetch_ui() {
  local sum=64ddd8d8fcce502abcfe1449749725a80990fc33fafdc1faac64524b60e5ab75
  if [[ -s state/vuetorrent/index.html || -s state/vuetorrent/public/index.html ]]; then return; fi
  [[ ! -e state/vuetorrent ]] || die "Ellenőrizd a state/vuetorrent mappát."
  local tmp
  tmp=$(mktemp -d state/vue.XXXXXXXX)
  curl -fsSL --proto '=https' --proto-redir '=https' --max-time 120 \
    https://github.com/VueTorrent/VueTorrent/releases/download/v2.41.0/vuetorrent.zip -o "$tmp/ui.zip"
  echo "$sum  $tmp/ui.zip" | sha256sum -c -
  unzip -q "$tmp/ui.zip" -d "$tmp/files"
  local ui="$tmp/files/vuetorrent"
  if [[ -s $tmp/files/index.html ]]; then ui="$tmp/files"; fi
  [[ -s $ui/index.html || -s $ui/public/index.html ]] || die "Ismeretlen VueTorrent csomagformátum."
  mv "$ui" state/vuetorrent
  rm -f "$tmp/ui.zip"
  rmdir "$tmp/files" "$tmp" 2>/dev/null || true
}
main() {
case "${1:-}" in
  prepare)
    [[ $# == 3 ]] || die "Használat: bash setup.sh prepare /csatolás UUID"
    check_host
    mount=$2
    uuid=$3
    check_disk
    [[ ! -e .env && ! -L .env ]] || die "Már van .env. Használd a check parancsot."
    [[ ! -e $data || -f $data/.home-control-volume && $(cat "$data/.home-control-volume") == "$uuid" ]] || die "Ismeretlen meglévő médiamappa."
    for dep in curl unzip sha256sum; do command -v "$dep" >/dev/null || die "Hiányzik: $dep"; done
    for dir in state state/config state/config/qBittorrent state/vuetorrent state/config/qBittorrent/qBittorrent.conf; do [[ ! -L $dir ]] || die "Szimbolikus link: $dir"; done
    mkdir -p state/config/qBittorrent
    fetch_ui
    mkdir -p "$data"/{incomplete,movies,series}
    for d in "$data"/{incomplete,movies,series}; do [[ -w $d ]] || die "Nem írható: $d"; done
    if [[ ! -f $data/.home-control-volume ]]; then printf '%s\n' "$uuid" > "$data/.home-control-volume"; fi
    conf=state/config/qBittorrent/qBittorrent.conf
    if [[ ! -e $conf ]]; then
      echo "A qBittorrent megosztja a letöltött adatokat más résztvevőkkel. A tartalmakért te felelsz."
      read -r -p "Elfogadod a qBittorrent jogi figyelmeztetését? [igen/N] " answer
      [[ $answer == igen ]] || die "Megszakítva."
      cat qBittorrent.conf.example > "$conf"
      printf '\n[LegalNotice]\nAccepted=true\n' >> "$conf"
    fi
    printf 'MEDIA_MOUNT=%s\nMEDIA_UUID=%s\nMEDIA_UID=%s\nMEDIA_GID=%s\n' "$mount" "$uuid" "$(id -u)" "$(id -g)" > .env
    docker compose config --quiet
    ;;
  check|up)
    check_host
    [[ -f .env ]] || die "Előbb futtasd a prepare parancsot."
    mount=$(value MEDIA_MOUNT)
    uuid=$(value MEDIA_UUID)
    check_disk
    [[ $(cat "$data/.home-control-volume") == "$uuid" ]] || die "Hiányzó lemezjelölő."
    [[ $(value MEDIA_UID) == "$(id -u)" && $(value MEDIA_GID) == "$(id -g)" ]] || die "Eltérő felhasználó."
    for dir in "$data"/{incomplete,movies,series}; do [[ -d $dir && -w $dir ]] || die "Hiányzó vagy nem írható: $dir"; done
    [[ ( -s state/vuetorrent/index.html || -s state/vuetorrent/public/index.html ) && -s state/config/qBittorrent/qBittorrent.conf ]] || die "Hiányos konfiguráció."
    docker compose config --quiet
    if [[ $1 == up ]]; then docker compose up -d; fi
    ;;
  *) die "Használat: bash setup.sh prepare /csatolás UUID | check | up" ;;
esac
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
