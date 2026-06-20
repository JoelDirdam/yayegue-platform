#!/usr/bin/env bash
# Clona los 3 repos de Yayegue como carpetas hermanas.
# Uso: ./clone-all.sh [target_dir] [github_org]

set -euo pipefail

TARGET_DIR="${1:-$(cd "$(dirname "$0")/../.." && pwd)}"
ORG="${2:-TU_ORG}"

clone_if_missing() {
  local name="$1"
  local url="$2"
  local path="${TARGET_DIR}/${name}"
  if [[ -d "$path" ]]; then
    echo "SKIP: $name ya existe en $path"
    return
  fi
  echo "Clonando $name..."
  git clone "$url" "$path"
}

clone_if_missing "yayegue-api"      "https://github.com/${ORG}/yayegue-api.git"
clone_if_missing "yayegue-app"      "https://github.com/${ORG}/yayegue-app.git"
clone_if_missing "yayegue-platform" "https://github.com/${ORG}/yayegue-platform.git"

echo ""
echo "Abre en Cursor: ${TARGET_DIR}/yayegue-platform/yayegue.code-workspace"
