#!/usr/bin/env bash
# Configure VM-side socket proxies without changing Plex or organizer libraries.
set -euo pipefail
[[ ${EUID} == 0 ]] || { echo 'Run with sudo.' >&2; exit 1; }
[[ $# == 2 && ( $2 == all || $2 == plex ) ]] || { echo 'Usage: configure-local-access.sh GUEST_IPV4 {all|plex}' >&2; exit 2; }
guest_ip=$1
if ! ip -4 -o addr show scope global | awk -v address="$guest_ip" '
  { split($4,a,"/"); if (a[1] == address) found=1 } END { exit !found }
'; then
  echo 'The requested IP is not assigned to this guest.' >&2; exit 1
fi
proxy=/usr/lib/systemd/systemd-socket-proxyd
[[ -x $proxy ]] || { echo "Cannot find $proxy." >&2; exit 1; }
apps=(plex)
[[ $2 == plex ]] || apps+=(radarr sonarr)
for app in "${apps[@]}"; do
  [[ $(docker inspect --format '{{.State.Running}}' "plex-home-lab-$app-1") == true ]] ||
    { echo "Start $app through the project Compose file first." >&2; exit 1; }
done
systemctl enable docker.service
for app in "${apps[@]}"; do
  case "$app" in
    plex) loop=32400; listen=32401; route=/identity ;;
    radarr) loop=7878; listen=17878; route=/ ;;
    sonarr) loop=8989; listen=18989; route=/ ;;
  esac
  docker update --restart unless-stopped "plex-home-lab-$app-1" >/dev/null
  unit="matrix-$app-local"
  umask 022
  cat >"/etc/systemd/system/$unit.socket" <<UNIT
[Unit]
Description=Morton Movie Matrix $app local listener
[Socket]
ListenStream=$guest_ip:$listen
FreeBind=yes
[Install]
WantedBy=sockets.target
UNIT
  cat >"/etc/systemd/system/$unit.service" <<UNIT
[Unit]
Description=Morton Movie Matrix $app loopback proxy
[Service]
ExecStart=$proxy 127.0.0.1:$loop
DynamicUser=yes
UNIT
  systemctl daemon-reload
  systemctl stop "$unit.service"
  systemctl enable "$unit.socket"
  systemctl restart "$unit.socket"
  curl -fsS --max-time 10 -o /dev/null "http://$guest_ip:$listen$route"
  printf '%s answered through its guest proxy.\n' "$app"
done
