#!/usr/bin/env bash
set -euo pipefail
umask 077
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
mode="${1:-check}"
case "$mode" in check|up|organizers) ;; *) echo "Usage: bash bootstrap-guest.sh [check|up|organizers]" >&2; exit 2 ;; esac
if (( EUID == 0 )); then echo 'Use your regular guest account with Docker access, not root.' >&2; exit 2; fi
command -v docker >/dev/null || { echo 'Install Docker Engine and the Compose plugin first.' >&2; exit 1; }
engine="$(docker version --format '{{.Server.Version}}')"
major="${engine%%.*}"
[[ "$major" =~ ^[0-9]+$ ]] && (( major >= 28 )) || {
  echo 'Use Docker Engine 28+ for loopback-only port publishing.' >&2; exit 1;
}
docker compose version >/dev/null
mkdir -p appdata/{plex,radarr,sonarr} transcode
if [[ ! -f .env ]]; then
  root="${MEDIA_ROOT:-$HOME/plex-media}"
  [[ "$root" =~ ^/[a-zA-Z0-9_/.-]+$ ]] || { echo 'Use an absolute media path with no spaces.' >&2; exit 2; }
  if [[ "$root" != "$HOME/plex-media" && ! -d "$root" ]]; then
    echo 'Mount or create your custom MEDIA_ROOT first; no fallback directory was created.' >&2
    exit 2
  fi
  mkdir -p -- "$root/library/"{movies,tv}
  (set -o noclobber; printf "MEDIA_UID=%s\nMEDIA_GID=%s\nMEDIA_ROOT=%s\nTZ=America/New_York\n" "$(id -u)" "$(id -g)" "$root" > .env)
fi
docker compose --profile organizers config --quiet
case "$mode" in
  check) printf 'Compose configuration passed. No services started.\n' ;;
  up) docker compose up -d plex; docker compose ps ;;
  organizers) docker compose up -d plex radarr sonarr; docker compose --profile organizers ps ;;
esac

