#!/usr/bin/env bash
set -euo pipefail
umask 077
cd "$(dirname "$0")"
src=../../services/api
for file in main.py models.py weather.py sessions.py requirements.txt; do
  [[ -f "$src/$file" ]] || { echo "Futtasd a parentben: git submodule update --init --recursive" >&2; exit 1; }
done
[[ ${1:-} != check-source ]] || exit 0
[[ ${1:-} == up && $(uname -s) == Linux && $EUID != 0 ]] || { echo "Linuxon normál felhasználóként: bash setup.sh up"; exit 1; }
python=${PYTHON:-python3}
"$python" -c 'import sys; sys.exit(0 if sys.version_info >= (3,11) else "Python 3.11+ szükséges")'
conf="$HOME/.config/home-control"
dest="$HOME/.local/share/home-control/api"
install -d -m700 "$conf" "$dest"
grep -q '^HC_MEDIA_TOKEN=.' "$conf/media.env" || { echo "Állítsd be előbb a Media szolgáltatást."; exit 1; }
"$python" -m venv "$dest/venv"
"$dest/venv/bin/python" -m pip install -r "$src/requirements.txt"
install -m600 "$src/main.py" "$src/models.py" "$src/weather.py" "$src/sessions.py" "$dest/"
if [[ ! -e "$conf/api.env" ]]; then
  "$python" -c 'import secrets; print("HC_API_TOKEN="+secrets.token_hex(32))' > "$conf/api.env"
fi
grep '^HC_MEDIA_TOKEN=' "$conf/media.env" > "$conf/api-media.env"
chmod 600 "$conf/api.env" "$conf/api-media.env"
install -Dm644 home-control-api.service "$HOME/.config/systemd/user/home-control-api.service"
systemctl --user daemon-reload
systemctl --user enable home-control-api.service
systemctl --user restart home-control-api.service
curl -fsS --retry 8 --retry-delay 1 --retry-connrefused http://127.0.0.1:8780/health/live
