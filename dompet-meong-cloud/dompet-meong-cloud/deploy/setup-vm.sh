#!/usr/bin/env bash
# =========================================================
# Pasang Dompet Meong di satu VM Ubuntu (Azure).
# Jalankan di masing-masing VM:
#   VM 1:  sudo bash deploy/setup-vm.sh VM-1 "#e85d8f"
#   VM 2:  sudo bash deploy/setup-vm.sh VM-2 "#4a8fe7"
# Argumen 1 = nama yang tampil di aplikasi, argumen 2 = warna penanda.
# =========================================================
set -euo pipefail

VM_NAME="${1:-$(hostname)}"
COLOR="${2:-#e85d8f}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
WEB_DIR=/var/www/dompet-meong

if [ "$(id -u)" -ne 0 ]; then echo "Jalankan dengan sudo ya."; exit 1; fi

echo "==> Memasang nginx"
apt-get update -y
DEBIAN_FRONTEND=noninteractive apt-get install -y nginx curl

echo "==> Menyalin aplikasi ke $WEB_DIR"
mkdir -p "$WEB_DIR"
cp -r "$ROOT_DIR/app/." "$WEB_DIR/"

echo "==> Mengambil info VM dari Azure Instance Metadata"
META="$(curl -s -H Metadata:true --max-time 3 \
  'http://169.254.169.254/metadata/instance/compute?api-version=2021-02-01' || true)"
pick() { echo "$META" | grep -o "\"$1\":\"[^\"]*\"" | head -1 | cut -d'"' -f4; }
REGION="$(pick location)"; ZONE="$(pick zone)"; SIZE="$(pick vmSize)"
PRIV_IP="$(hostname -I | awk '{print $1}')"

cat > "$WEB_DIR/server-info.json" <<EOF
{
  "vm": "$VM_NAME",
  "hostname": "$(hostname)",
  "private_ip": "$PRIV_IP",
  "region": "${REGION:-}",
  "zone": "${ZONE:-}",
  "vm_size": "${SIZE:-}",
  "color": "$COLOR",
  "deployed_at": "$(date '+%Y-%m-%d %H:%M %Z')"
}
EOF

echo "==> Memasang konfigurasi nginx"
cp "$ROOT_DIR/deploy/nginx-dompet-meong.conf" /etc/nginx/sites-available/dompet-meong
ln -sf /etc/nginx/sites-available/dompet-meong /etc/nginx/sites-enabled/dompet-meong
rm -f /etc/nginx/sites-enabled/default
chown -R www-data:www-data "$WEB_DIR"
nginx -t
systemctl enable nginx
systemctl restart nginx

echo
echo "Selesai. Cek dari VM ini:"
curl -s http://localhost/server-info.json
echo
curl -s http://localhost/health
