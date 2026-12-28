#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
for file in infrastructure/jetson-*/*.sh; do bash -n "$file"; done
for service in api media monitor devices; do
  bash "infrastructure/jetson-$service/setup.sh" check-source
done
bash infrastructure/jetson-downloads/test.sh
if [[ ${1:-} == --scripts-only ]]; then exit 0; fi
# Render only, using synthetic mount and identity values. No container or disk access.
export MEDIA_UID=1000 MEDIA_GID=1000 MEDIA_UUID=test-disk MEDIA_MOUNT=/srv/test
for service in media downloads; do
  docker compose --env-file /dev/null -f "infrastructure/jetson-$service/compose.yaml" config --quiet
done
