#!/usr/bin/env bash
# Установка Bedrock Dedicated Server 1.11.1.2 (релиз v1.11.1.2-BDS)
# Репозиторий: https://github.com/HookHatai/PocketMine-mob
set -e

TAG="v1.11.1.2-BDS"
ZIP="bedrock-server-1_11_1_2.zip"
URL="https://github.com/HookHatai/PocketMine-mob/releases/download/${TAG}/${ZIP}"
DIR="${HOME}/bds"
ARCH="$(uname -m)"

install_native() {
  # Ubuntu / Debian x86_64
  SUDO=""
  [ "$(id -u)" -ne 0 ] && SUDO="sudo"
  $SUDO apt-get update -y
  $SUDO apt-get install -y wget unzip ca-certificates libcurl4 libssl-dev
  mkdir -p "$DIR" && cd "$DIR"
  [ -f "$ZIP" ] || wget -O "$ZIP" "$URL"
  unzip -o "$ZIP"
  chmod +x bedrock_server
  cat > start.sh <<'EOF'
#!/usr/bin/env bash
cd "$(dirname "$0")"
LD_LIBRARY_PATH=. exec ./bedrock_server
EOF
  chmod +x start.sh
  echo "Готово. Запуск: bash $DIR/start.sh"
}

install_termux_arm() {
  # Termux (ARM): Debian в proot + qemu-user для x86_64
  pkg update -y
  pkg install -y proot-distro wget
  proot-distro install debian || true
  proot-distro login debian -- bash -c "
    set -e
    dpkg --add-architecture amd64
    apt-get update -y
    apt-get install -y wget unzip ca-certificates qemu-user-static \
      libc6:amd64 libstdc++6:amd64 libcurl4:amd64 libssl3:amd64 zlib1g:amd64
    mkdir -p /root/bds && cd /root/bds
    [ -f $ZIP ] || wget -O $ZIP $URL
    unzip -o $ZIP
    cat > start.sh <<'EOS'
#!/usr/bin/env bash
cd /root/bds
export LD_LIBRARY_PATH=/root/bds
exec qemu-x86_64-static -L / ./bedrock_server
EOS
    chmod +x start.sh
  "
  echo "Готово. Запуск: proot-distro login debian -- bash /root/bds/start.sh"
}

case "$ARCH" in
  x86_64|amd64) install_native ;;
  aarch64|arm64) install_termux_arm ;;
  *) echo "Архитектура $ARCH не поддерживается"; exit 1 ;;
esac
