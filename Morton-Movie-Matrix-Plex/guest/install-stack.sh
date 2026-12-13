#!/usr/bin/env bash
set -Eeuo pipefail
exec > >(tee -a /var/log/morton-movie-matrix.log) 2>&1
serial() { printf '%s\n' "$*" > /dev/ttyS0 2>/dev/null || true; }
trap 'serial "MMM:STACK_FAILED"; echo "Setup failed. Retry: sudo systemctl restart morton-movie-matrix"' ERR
admin=$1
# Only the public host-key fingerprint is written to the serial log.
serial "$(ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub 2>/dev/null || true)"
if [[ -f /var/lib/morton-movie-matrix/ready ]]; then
  serial "MMM:STACK_READY"
  exit 0
fi
. /etc/os-release
[[ "$ID" == ubuntu && "$VERSION_CODENAME" == noble && "$(dpkg --print-architecture)" == amd64 ]]
export DEBIAN_FRONTEND=noninteractive
apt_opts=(-o DPkg::Lock::Timeout=180 -o Acquire::Retries=4)
apt-get "${apt_opts[@]}" update
apt-get "${apt_opts[@]}" install -y ca-certificates curl
install -d -m 0755 /etc/apt/keyrings
curl -fsSL --retry 4 https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
chmod 0644 /etc/apt/keyrings/docker.asc
cat > /etc/apt/sources.list.d/docker.sources <<'APT'
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: noble
Components: stable
Architectures: amd64
Signed-By: /etc/apt/keyrings/docker.asc
APT
apt-get "${apt_opts[@]}" update
apt-get "${apt_opts[@]}" install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
systemctl enable --now docker
usermod -aG docker "$admin"
home=$(getent passwd "$admin" | cut -d: -f6)
install -d -m 0700 -o "$admin" -g "$(id -gn "$admin")" "$home/plex-deploy"
for f in compose.yaml bootstrap-guest.sh; do
  install -m 0600 -o "$admin" -g "$(id -gn "$admin")" "/opt/morton-movie-matrix/$f" "$home/plex-deploy/$f"
done
runuser -u "$admin" -- bash "$home/plex-deploy/bootstrap-guest.sh" "${2:-up}"
for i in {1..90}; do
  if curl -fsS --max-time 3 http://127.0.0.1:32400/identity >/dev/null; then
    install -d -m 0755 /var/lib/morton-movie-matrix
    touch /var/lib/morton-movie-matrix/ready
    serial "MMM:STACK_READY"
    exit 0
  fi
  sleep 3
done
serial "MMM:STACK_FAILED"
echo "Plex container did not answer /identity. Check the guest log and docker compose ps."
exit 1
