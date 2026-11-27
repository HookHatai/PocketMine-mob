#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "Нужна Ubuntu x86-64. Обнаружена архитектура: $(uname -m)"
  exit 1
fi
if [[ ! -r /etc/os-release ]] || ! grep -qi '^ID=ubuntu' /etc/os-release; then
  echo "Этот установщик предназначен для Ubuntu x86-64."
  exit 1
fi

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
INSTALLER="$SCRIPT_DIR/install-bds.sh"
if [[ ! -f "$INSTALLER" ]]; then
  echo "Рядом не найден install-bds.sh."
  exit 1
fi

exec bash "$INSTALLER"
