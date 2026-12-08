#!/usr/bin/env bash
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Jalankan: sudo bash $0"
  exit 1
fi

echo "[INFO] Memulai security hardening pada VM lab"

# Nonaktifkan hanya socket/service legacy yang benar-benar ada.
for svc in telnet.socket rsh.socket rexec.socket tftp.socket avahi-daemon.service; do
  if systemctl list-unit-files "$svc" --no-legend 2>/dev/null | grep -q "$svc"; then
    if systemctl is-active --quiet "$svc"; then
      systemctl stop "$svc"
    fi
    systemctl disable "$svc" 2>/dev/null || true
    echo "[INFO] Dinonaktifkan: $svc"
  else
    echo "[INFO] Tidak ditemukan, dilewati: $svc"
  fi
done

echo "[INFO] Menegakkan permission file sensitif"
for f in /etc/shadow /etc/gshadow; do
  if [[ -f "$f" ]]; then chmod 0600 "$f"; fi
done
for f in /etc/passwd /etc/group; do
  if [[ -f "$f" ]]; then chmod 0644 "$f"; fi
done
if [[ -f /etc/sudoers ]]; then chmod 0440 /etc/sudoers; fi

echo "[INFO] Memeriksa permission"
stat -c '%a %n' /etc/shadow /etc/gshadow /etc/passwd /etc/group /etc/sudoers

echo "[INFO] Hardening selesai"
