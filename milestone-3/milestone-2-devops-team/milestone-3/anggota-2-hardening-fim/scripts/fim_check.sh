#!/usr/bin/env bash
set -euo pipefail

BASELINE="/var/lib/uk5-fim/sys_baseline.sha256"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Jalankan dengan sudo"
  exit 2
fi

if [[ ! -r "$BASELINE" ]]; then
  logger -p auth.alert "[SECURITY ALERT] FIM baseline tidak dapat dibaca"
  echo "Baseline tidak ditemukan"
  exit 2
fi

if sha256sum --status --check "$BASELINE"; then
  echo "[PASS] Tidak ada perubahan pada file baseline"
  exit 0
else
  logger -p auth.alert "[SECURITY ALERT] Perubahan file konfigurasi terdeteksi"
  echo "[ALERT] Terdapat file berubah/hilang; periksa output sha256sum"
  sha256sum --check "$BASELINE" || true
  exit 1
fi
