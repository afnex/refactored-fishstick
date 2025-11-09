#!/bin/bash
set -euo pipefail

: "${PORT:=8000}"   # default for local testing; Render will set $PORT automatically

# timezone (non-interactive)
export DEBIAN_FRONTEND=noninteractive
ln -fs /usr/share/zoneinfo/Asia/Kathmandu /etc/localtime
dpkg-reconfigure -f noninteractive tzdata || true

# ensure packages exist (no-op on most images since Dockerfile installed them)
# apt-get update && apt-get install -y tmate expect python3 || true

# Start tmate in background (socket & detached session)
tmate -S /tmp/tmate.sock new-session -d
tmate -S /tmp/tmate.sock wait tmate-ready || true

echo "SSH access:"
tmate -S /tmp/tmate.sock display -p '#{tmate_ssh}' || true
echo "Web access (read-write):"
tmate -S /tmp/tmate.sock display -p '#{tmate_web}' || true

# Keep tmate alive by sending a periodic keepalive in background
(
  while true; do
    tmate -S /tmp/tmate.sock send-keys "echo alive && date" C-m || true
    sleep 300
  done
) &

# Serve a small health/status page on $PORT (bind 0.0.0.0 so Render can reach it)
# Use python's http.server which stays in foreground
exec python3 -m http.server "${PORT}" --bind 0.0.0.0
