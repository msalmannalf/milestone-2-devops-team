#!/usr/bin/env bash
# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"
if command -v ufw >/dev/null 2>&1 && ufw status | grep -q "Status: active"; then
  ufw allow 80/tcp
  log "ufw: port 80 diizinkan."
fi
if command -v firewall-cmd >/dev/null 2>&1 && systemctl is-active --quiet firewalld; then
  firewall-cmd --permanent --add-service=http
  firewall-cmd --reload
  log "firewalld: service http diizinkan."
fi
if command -v getenforce >/dev/null 2>&1 && [ "$(getenforce)" = "Enforcing" ]; then
  setsebool -P httpd_can_network_connect 1
  log "SELinux: httpd_can_network_connect=1"
fi
if [ "$FAMILY" = "debian" ]; then
  command -v ufw >/dev/null 2>&1 || { apt-get update -y; apt-get install -y ufw; }
  ufw default deny incoming
  ufw default allow outgoing
  ufw allow 80/tcp
  ufw allow 443/tcp
  if [ -n "${ADMIN_IP:-}" ]; then
    ufw allow from "$ADMIN_IP" to any port 22 proto tcp
  else
    ufw limit 22/tcp
  fi
  if ufw --force enable; then
    log "ufw: aktif (deny incoming; 80/443 dibuka; SSH dibatasi)."
  else
    warn "ufw gagal diaktifkan (kemungkinan keterbatasan kernel/WSL)."
  fi
fi

ok "Konfigurasi keamanan selesai."
