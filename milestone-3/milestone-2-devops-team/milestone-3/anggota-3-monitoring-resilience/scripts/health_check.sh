#!/usr/bin/env bash
set -uo pipefail

FAILED=0

check() {
  local label="$1"
  shift
  if "$@"; then
    echo "[PASS] $label"
  else
    echo "[FAIL] $label"
    FAILED=1
  fi
}

echo "=== MEMULAI HEALTH CHECK OTOMATIS ==="

check "Nginx Gateway merespons" \
  curl -fsS --max-time 5 http://127.0.0.1/ -o /dev/null

check "Backend webapp.service aktif" \
  systemctl is-active --quiet webapp.service

check "MariaDB merespons" \
  mysqladmin --connect-timeout=5 ping --silent

SWAP_USED="$(free -k | awk '/^Swap:/ {print $3}')"
if [[ -n "$SWAP_USED" && "$SWAP_USED" -lt 500000 ]]; then
  echo "[PASS] Swap digunakan ${SWAP_USED} KB (< 500000 KB)"
else
  echo "[FAIL] Swap melebihi batas atau data swap tidak terbaca: ${SWAP_USED:-unknown} KB"
  FAILED=1
fi

if [[ "$FAILED" -eq 0 ]]; then
  echo "=== HEALTH CHECK LULUS ==="
  exit 0
else
  echo "=== HEALTH CHECK MENEMUKAN MASALAH ==="
  exit 1
fi
