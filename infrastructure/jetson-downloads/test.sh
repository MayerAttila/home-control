#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "$0")/setup.sh"
# No Docker, network, device access or file writes.
mount=/srv/jetson-test
uuid=disk-01
realpath(){ echo "$2"; }
mountpoint(){ [[ $scenario != missing ]]; }
findmnt(){ if [[ $scenario == wrong ]]; then echo disk-02; else echo disk-01; fi; }
stat(){ if [[ $3 == / || $scenario == system ]]; then echo 1; else echo 2; fi; }
df(){ :; }
for scenario in missing wrong system; do
  if (check_disk) 2>/dev/null; then echo "Unsafe mount accepted: $scenario"; exit 1; fi
done
scenario=valid
check_disk
[[ $data == /srv/jetson-test/home-control ]]
echo "Mount checks OK"
