#!/usr/bin/env bash
# Verifikasi pasca-deploy. Pakai: sudo ./tests/verify_health.sh [--full]
# Exit 0 bila semua lulus, 1 bila ada yang gagal.
set -uo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FULL=0; [[ "${1:-}" == "--full" ]] && FULL=1
PASS=0; FAIL=0

if [[ -r "${ROOT}/.env" ]]; then set -a; source "${ROOT}/.env"; set +a; fi
APP_PORT="${APP_PORT:-8000}"

check() {
  local name=$1; shift
  if "$@" >/dev/null 2>&1; then echo "[PASS] $name"; PASS=$((PASS+1))
  else echo "[FAIL] $name"; FAIL=$((FAIL+1)); fi
}
db_not_public()  { ! ss -tln | awk '{print $4}' | grep -Eq '^(0\.0\.0\.0|\*|\[::\]):3306$'; }
app_not_public() { ! ss -tln | awk '{print $4}' | grep -Eq "^(0\.0\.0\.0|\*|\[::\]):${APP_PORT}\$"; }
app_user()       { [[ "$(ps -o user= -p "$(systemctl show -p MainPID --value webapp.service)" | tr -d ' ')" == "webapp" ]]; }
db_connect()     { MYSQL_PWD="${DB_PASS:-}" mysql -u"${DB_USER:-}" "${DB_NAME:-}" -e 'SELECT 1'; }
ufw_active()     { ufw status | grep -q "Status: active"; }

check "nginx aktif"                    systemctl is-active --quiet nginx
check "mariadb aktif"                  systemctl is-active --quiet mariadb
check "webapp.service aktif"           systemctl is-active --quiet webapp.service
check "webapp.service enabled"         systemctl is-enabled --quiet webapp.service
check "HTTP 200 via nginx (/health)"   curl -fsS --max-time 5 http://127.0.0.1/health
check "Backend ${APP_PORT} hanya loopback" app_not_public
check "DB 3306 tidak terekspos publik" db_not_public

if [[ $FULL -eq 1 ]]; then
  check "Backend langsung merespons /health" curl -fsS --max-time 5 "http://127.0.0.1:${APP_PORT}/health"
  check "App berjalan sebagai user webapp"   app_user
  check "Koneksi database dengan user aplikasi" db_connect
  check "UFW aktif"                          ufw_active
fi

echo "-----"
echo "Hasil: ${PASS} lulus, ${FAIL} gagal"
[[ $FAIL -eq 0 ]]
