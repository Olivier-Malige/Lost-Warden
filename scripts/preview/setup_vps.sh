#!/usr/bin/env bash
# Prepares a Debian/Ubuntu VPS to receive the web preview: a dedicated user whose SSH key can only write
# into the preview folder. The web server is configured separately (see README.md).
# Usage: sudo bash setup_vps.sh <preview domain> [ssh port]
set -euo pipefail

domain=${1:?Usage: sudo bash setup_vps.sh <preview domain> [ssh port]}
port=${2:-22}
user=lost-warden-preview
web_root=/var/www/lost-warden-preview
ssh_dir=/home/$user/.ssh

[[ $EUID -eq 0 ]] || { echo "Run this script with sudo." >&2; exit 1; }
command -v rsync > /dev/null || { apt-get update && apt-get install -y rsync; }
rrsync=$(command -v rrsync) || { echo "rrsync not found: this needs Debian 12, Ubuntu 22.04 or newer." >&2; exit 1; }

id "$user" > /dev/null 2>&1 || useradd --create-home --shell /bin/sh "$user"
install -d -o "$user" -g "$user" -m 755 "$web_root"
install -d -o "$user" -g "$user" -m 700 "$ssh_dir"

# Running the script again replaces the key, which also revokes the previous one.
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ssh-keygen -q -t ed25519 -N "" -C "github-actions-preview" -f "$tmp/key"
echo "restrict,command=\"$rrsync -wo $web_root\" $(cat "$tmp/key.pub")" > "$ssh_dir/authorized_keys"
chown "$user:$user" "$ssh_dir/authorized_keys"
chmod 600 "$ssh_dir/authorized_keys"

host=$domain
[[ "$port" == 22 ]] || host="[$domain]:$port"

cat <<INFO

Add these in GitHub: Settings > Secrets and variables > Actions.

Variable PREVIEW_HOST:
$domain

Variable PREVIEW_SSH_PORT (only if it is not 22):
$port

Secret PREVIEW_KNOWN_HOSTS:
$host $(cut -d' ' -f1,2 /etc/ssh/ssh_host_ed25519_key.pub)

Secret PREVIEW_SSH_KEY (private: paste it in GitHub only, it is not kept on this server):
$(cat "$tmp/key")
INFO
