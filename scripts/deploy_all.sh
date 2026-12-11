#!/usr/bin/env bash
#!/usr/bin/env bash
# Deployment satu perintah (non-interaktif): sudo ./scripts/deploy_all.sh --env=production
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR=""
ENV_NAME="production"

cleanup() { [[ -n "${TMP_DIR}" && -d "${TMP_DIR}" ]] && rm -rf -- "${TMP_DIR}"; return 0; }
on_error() { local c=$?; echo "[ERROR] baris ${BASH_LINENO[0]} (exit ${c})" >&2; cleanup; exit "$c"; }
trap cleanup EXIT
trap on_error ERR

for arg in "$@"; do
  case "$arg" in
    --env=*) ENV_NAME="${arg#--env=}" ;;
    *) echo "[ERROR] Argumen tidak dikenal: $arg" >&2; exit 2 ;;
  esac
done

[[ "${EUID}" -eq 0 ]] || { echo "Jalankan dengan sudo." >&2; exit 1; }
echo "[INFO] Deploy environment: ${ENV_NAME}"

# Buat .env otomatis bila belum ada (idempotent: .env yang sudah ada tidak ditimpa)
if [[ ! -f "${ROOT}/.env" ]]; then
  TMP_DIR="$(mktemp -d)"
  DB_PASS_GEN="$(openssl rand -hex 16)"
  sed "s/^DB_PASS=.*/DB_PASS=${DB_PASS_GEN}/" "${ROOT}/env.example" > "${TMP_DIR}/.env"
  install -m 0600 "${TMP_DIR}/.env" "${ROOT}/.env"
  echo "[INFO] .env dibuat dari env.example (password acak, mode 600)."
else
  echo "[INFO] .env sudah ada, dipakai ulang."
fi

bash "${ROOT}/deploy.sh"
echo "[SUCCESS] deploy_all.sh selesai (env=${ENV_NAME})."
