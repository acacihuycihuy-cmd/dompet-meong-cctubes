#!/usr/bin/env bash
# Perbarui file aplikasi di VM tanpa mengubah server-info.json.
# Pakai setelah git pull:  sudo bash deploy/update-app.sh
set -euo pipefail
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WEB_DIR=/var/www/dompet-meong
cp /var/www/dompet-meong/server-info.json /tmp/server-info.json
cp -r "$ROOT_DIR/app/." "$WEB_DIR/"
cp /tmp/server-info.json "$WEB_DIR/server-info.json"
chown -R www-data:www-data "$WEB_DIR"
systemctl reload nginx
echo "Aplikasi diperbarui di $(hostname)."
