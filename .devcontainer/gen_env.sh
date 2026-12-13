#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OUT_FILE="${REPO_ROOT}/env/prod.json"

mkdir -p "${REPO_ROOT}/env"

# Option 1: Single GitHub Codespaces Secret `PROD_ENV_JSON` containing full JSON
if [[ -n "${PROD_ENV_JSON:-}" ]]; then
  printf '%s\n' "${PROD_ENV_JSON}" > "${OUT_FILE}"
  chmod 600 "${OUT_FILE}"
  echo "Generated env/prod.json from PROD_ENV_JSON secret."
  exit 0
fi

# Skip overwriting an existing manual env/prod.json unless Firebase secrets are supplied or forced
if [[ -f "${OUT_FILE}" && -z "${FIREBASE_PROJECT_ID:-}" && "${FORCE_REGEN_ENV:-0}" != "1" ]]; then
  exit 0
fi

python3 - "${OUT_FILE}" <<'PY'
import json, os, sys

out_path = sys.argv[1]
data = {
    "ENV": os.environ.get("ENV", "prod") or "prod",
    "API_BASE_URL": os.environ.get("API_BASE_URL", "https://medkerala.abbasali.cloud") or "https://medkerala.abbasali.cloud",
    "WS_BASE_URL": os.environ.get("WS_BASE_URL", "wss://medkerala.abbasali.cloud") or "wss://medkerala.abbasali.cloud",
    "MAPS_API_KEY": os.environ.get("MAPS_API_KEY", ""),
    "FIREBASE_PROJECT_ID": os.environ.get("FIREBASE_PROJECT_ID", ""),
    "FIREBASE_MESSAGING_SENDER_ID": os.environ.get("FIREBASE_MESSAGING_SENDER_ID", ""),
    "FIREBASE_STORAGE_BUCKET": os.environ.get("FIREBASE_STORAGE_BUCKET", ""),
    "FIREBASE_ANDROID_API_KEY": os.environ.get("FIREBASE_ANDROID_API_KEY", ""),
    "FIREBASE_ANDROID_APP_ID": os.environ.get("FIREBASE_ANDROID_APP_ID", ""),
    "FIREBASE_IOS_API_KEY": os.environ.get("FIREBASE_IOS_API_KEY", ""),
    "FIREBASE_IOS_APP_ID": os.environ.get("FIREBASE_IOS_APP_ID", ""),
    "FIREBASE_IOS_BUNDLE_ID": os.environ.get("FIREBASE_IOS_BUNDLE_ID", "com.medkerala.medkerala") or "com.medkerala.medkerala",
    "FIREBASE_GOOGLE_SERVER_CLIENT_ID": os.environ.get("FIREBASE_GOOGLE_SERVER_CLIENT_ID", ""),
    "FIREBASE_IOS_CLIENT_ID": os.environ.get("FIREBASE_IOS_CLIENT_ID", ""),
}
with open(out_path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
    f.write("\n")
os.chmod(out_path, 0o600)
print(f"Generated {out_path} (Firebase configured: {bool(data['FIREBASE_PROJECT_ID'])})")
PY
