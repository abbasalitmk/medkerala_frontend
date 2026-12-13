#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLUTTER_DIR="/opt/flutter"

echo "==> Installing system dependencies..."
sudo apt-get update -qq
sudo apt-get install -y -qq curl git unzip xz-utils zip libglu1-mesa python3 >/dev/null

if [[ ! -x "${FLUTTER_DIR}/bin/flutter" ]]; then
  echo "==> Installing Flutter SDK (stable) to ${FLUTTER_DIR}..."
  sudo mkdir -p "${FLUTTER_DIR}"
  sudo chown -R "$(id -u):$(id -g)" "${FLUTTER_DIR}"
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "${FLUTTER_DIR}"
fi

# Ensure Flutter & Dart are on PATH for all interactive and login shells
export PATH="${FLUTTER_DIR}/bin:${FLUTTER_DIR}/bin/cache/dart-sdk/bin:${PATH}"

echo 'export FLUTTER_HOME=/opt/flutter' | sudo tee /etc/profile.d/flutter.sh >/dev/null
echo 'export PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:$PATH"' | sudo tee -a /etc/profile.d/flutter.sh >/dev/null
sudo chmod +x /etc/profile.d/flutter.sh

for rc in "${HOME}/.bashrc" "${HOME}/.zshrc"; do
  if [[ -f "${rc}" ]] && ! grep -q '/opt/flutter/bin' "${rc}"; then
    echo 'export PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:$PATH"' >> "${rc}"
  fi
done

echo "==> Configuring Flutter & fetching packages..."
flutter config --no-analytics --enable-web
flutter precache --web
cd "${REPO_ROOT}"
bash "${REPO_ROOT}/.devcontainer/gen_env.sh"
flutter pub get

echo "==> Flutter setup complete!"
flutter --version
