#!/usr/bin/env bash
set -Eeuo pipefail

PINK='\033[38;5;213m'
RESET='\033[0m'
printf '%b' "$PINK"
cat <<'ART'
⣿⣆⠱⣝⡵⣝⢅⠙⣿⢕⢕⢕⢕⢝⣥⢒⠅⣿⣿⣿⡿⣳⣌⠪⡪⣡⢑
⣿⣿⣦⠹⣳⣳⣕⢅⠈⢗⢕⢕⢕⢕⢕⢈⢆⠟⠋⠉⠁⠉⠉⠁⠈⠼⢐
⢰⣶⣶⣦⣝⢝⢕⢕⠅⡆⢕⢕⢕⢕⢕⣴⠏⣠⡶⠛⡉⡉⡛⢶⣦⡀⠐
⡄⢻⢟⣿⣿⣷⣕⣕⣅⣿⣔⣕⣵⣵⣿⣿⢠⣿⢠⣮⡈⣌⠨⠅⠹⣷⡀
⡵⠟⠈⢀⣀⣀⡀⠉⢿⣿⣿⣿⣿⣿⣿⣿⣼⣿⢈⡋⠴⢿⡟⣡⡇⣿⡇
⠁⣠⣾⠟⡉⡉⡉⠻⣦⣻⣿⣿⣿⣿⣿⣿⣿⣿⣧⠸⣿⣦⣥⣿⡇⡿⣰
⢰⣿⡏⣴⣌⠈⣌⠡⠈⢻⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣬⣉⣉⣁⣄⢖⢕
⢻⣿⡇⢙⠁⠴⢿⡟⣡⡆⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣿⣷⣵
⣄⣻⣿⣌⠘⢿⣷⣥⣿⠇⣿⣿⣿⣿⣿⣿⠛⠻⣿⣿⣿⣿⣿⣿⣿⣿⣿
⢄⠻⣿⣟⠿⠦⠍⠉⣡⣾⣿⣿⣿⣿⣿⣿⢸⣿⣦⠙⣿⣿⣿⣿⣿⣿⣿
⡑⣑⣈⣻⢗⢟⢞⢝⣻⣿⣿⣿⣿⣿⣿⠸⣿⠿⠃⣿⣿⣿⣿⣿⣿⡿
⡵⡈⢟⢕⢕⢕⢕⣵⣿⣿⣿⣿⣿⣿⣿⣿⣶⣶⣿⣿⣿⣿⣿⠿⠋⣀
ART
printf '%b\n' "$RESET"

printf '%b' "$PINK"
read -r -p 'Запустить установку BDS 1.11.1.2? (Y/N): ' answer
printf '%b' "$RESET"
answer="$(printf '%s' "$answer" | tr '[:upper:]' '[:lower:]' | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')"
case "$answer" in
  y|yes) ;;
  n|no) echo 'Установка отменена.'; exit 0 ;;
  *) echo 'Введи Y для запуска или N для отмены.'; exit 1 ;;
esac

TAG='v1.11.1.2-BDS'
ZIP='bedrock-server-1.11.1.2.zip'
SHA256='bcf122ac179235b9b2b590addcc736b11a50497573309bcec71526e55f76bc63'
SSL_COMPAT_URL='https://archive.ubuntu.com/ubuntu/pool/main/o/openssl/libssl1.1_1.1.1f-1ubuntu2.24_amd64.deb'
URL="https://github.com/HookHatai/PocketMine-mob/releases/download/${TAG}/${ZIP}"
ARCH="$(uname -m)"
IS_TERMUX=0
[[ -n "${PREFIX:-}" && -d "$PREFIX/bin" ]] && IS_TERMUX=1

write_termux_commands() {
  cat > "$PREFIX/bin/bdsstart" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
set -e
if tmux has-session -t bds 2>/dev/null; then echo 'BDS уже запущен. Введи bdsconsole.'; exit 0; fi
tmux new-session -d -s bds 'proot-distro login debian -- bash -lc "cd /root/bds && exec ./start.sh"'
sleep 3
if tmux has-session -t bds 2>/dev/null; then echo 'BDS запущен. Консоль: bdsconsole'; else echo 'Сервер завершился. Проверь вывод: bdsconsole'; exit 1; fi
EOF
  cat > "$PREFIX/bin/bdsstop" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
if tmux has-session -t bds 2>/dev/null; then tmux send-keys -t bds 'stop' Enter; echo 'Команда остановки отправлена.'; else echo 'BDS не запущен.'; fi
EOF
  cat > "$PREFIX/bin/bdsconsole" <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
if tmux has-session -t bds 2>/dev/null; then tmux attach-session -t bds; else echo 'BDS не запущен. Сначала введи bdsstart.'; fi
EOF
  chmod +x "$PREFIX/bin/bdsstart" "$PREFIX/bin/bdsstop" "$PREFIX/bin/bdsconsole"
}

write_linux_commands() {
  local local_bin="$HOME/.local/bin"
  mkdir -p "$local_bin"
  cat > "$local_bin/bdsstart" <<EOF
#!/usr/bin/env bash
set -e
if tmux has-session -t bds 2>/dev/null; then echo 'BDS уже запущен. Введи bdsconsole.'; exit 0; fi
tmux new-session -d -s bds 'cd "$HOME/bds" && exec ./start.sh'
sleep 3
if tmux has-session -t bds 2>/dev/null; then echo 'BDS запущен. Консоль: bdsconsole'; else echo 'Сервер завершился. Проверь вывод: bdsconsole'; exit 1; fi
EOF
  cat > "$local_bin/bdsstop" <<'EOF'
#!/usr/bin/env bash
if tmux has-session -t bds 2>/dev/null; then tmux send-keys -t bds 'stop' Enter; echo 'Команда остановки отправлена.'; else echo 'BDS не запущен.'; fi
EOF
  cat > "$local_bin/bdsconsole" <<'EOF'
#!/usr/bin/env bash
if tmux has-session -t bds 2>/dev/null; then tmux attach-session -t bds; else echo 'BDS не запущен. Сначала введи bdsstart.'; fi
EOF
  chmod +x "$local_bin/bdsstart" "$local_bin/bdsstop" "$local_bin/bdsconsole"
  for startup_file in "$HOME/.bashrc" "$HOME/.profile"; do
    touch "$startup_file"
    grep -Fqx 'export PATH="$HOME/.local/bin:$PATH"' "$startup_file" || printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$startup_file"
  done
  export PATH="$local_bin:$PATH"
}

if (( IS_TERMUX )); then
  [[ "$ARCH" == aarch64 || "$ARCH" == arm64 ]] || { echo "Termux поддерживается только на ARM64. Обнаружено: $ARCH"; exit 1; }
  echo '[1/6] Устанавливаю инструменты Termux...'
  pkg update -y
  pkg install -y proot-distro tmux curl coreutils unzip
  echo '[2/6] Загружаю архив BDS...'
  TMP_ARCHIVE="$TMPDIR/$ZIP"
  curl -fL --retry 3 "$URL" -o "$TMP_ARCHIVE"
  echo "$SHA256  $TMP_ARCHIVE" | sha256sum -c -
  echo '[3/6] Устанавливаю Debian при необходимости...'
  ROOTFS="$PREFIX/var/lib/proot-distro/containers/debian/rootfs"
  if [[ ! -d "$ROOTFS" ]]; then proot-distro install debian; fi
  [[ -d "$ROOTFS" ]] || { echo "Не найден rootfs Debian: $ROOTFS"; exit 1; }
  if [[ -e "$ROOTFS/root/bds" ]]; then echo 'Каталог Debian /root/bds уже существует. Установка остановлена, чтобы не перезаписать его.'; exit 1; fi
  echo '[4/6] Настраиваю amd64 и QEMU в Debian...'
  proot-distro login debian -- bash -lc 'set -e; export DEBIAN_FRONTEND=noninteractive; dpkg --add-architecture amd64; apt-get update; apt-get install -y ca-certificates curl unzip qemu-user-static libc6:amd64 libstdc++6:amd64 libcurl4:amd64 libssl3:amd64 zlib1g:amd64'
  echo '[5/6] Распаковываю BDS в Debian...'
  mkdir -p "$ROOTFS/root/bds"
  unzip -o "$TMP_ARCHIVE" -d "$ROOTFS/root/bds"
  proot-distro login debian -- bash -lc "set -e; cd /root/bds; curl -fL --retry 3 '$SSL_COMPAT_URL' -o libssl1.1.deb; mkdir -p compat; dpkg-deb -x libssl1.1.deb compat; rm libssl1.1.deb"
  proot-distro login debian -- bash -lc 'set -e; cd /root/bds; test -f bedrock_server; chmod +x bedrock_server; cat > start.sh <<'"'"'EOS'"'"'
#!/usr/bin/env bash
set -e
cd /root/bds
export LD_LIBRARY_PATH=/root/bds/compat/usr/lib/x86_64-linux-gnu:/root/bds
exec qemu-x86_64-static -L / ./bedrock_server
EOS
chmod +x start.sh'
  echo '[6/6] Создаю команды управления Termux...'
  write_termux_commands
  rm -f "$TMP_ARCHIVE"
  echo 'Установка завершена. Команды: bdsstart, bdsconsole, bdsstop'
else
  [[ "$ARCH" == x86_64 || "$ARCH" == amd64 ]] || { echo "Нужен Ubuntu/Debian x86-64. Обнаружено: $ARCH"; exit 1; }
  [[ -r /etc/os-release ]] || { echo 'Не удалось определить дистрибутив Linux.'; exit 1; }
  . /etc/os-release
  [[ "$ID" == ubuntu || "$ID" == debian ]] || { echo 'Этот установщик предназначен для Ubuntu или Debian.'; exit 1; }
  if [[ -e "$HOME/bds" ]]; then
    if [[ -x "$HOME/bds/bedrock_server" ]]; then
      echo 'Найдена существующая установка BDS. Повторно архив не скачиваю; настраиваю команды управления...'
      if [[ ! -f "$HOME/bds/compat/usr/lib/x86_64-linux-gnu/libssl.so.1.1" ]]; then
        echo 'Добавляю совместимую libssl.so.1.1 в ~/bds/compat...'
        curl -fL --retry 3 "$SSL_COMPAT_URL" -o "$HOME/bds/libssl1.1.deb"
        mkdir -p "$HOME/bds/compat"
        dpkg-deb -x "$HOME/bds/libssl1.1.deb" "$HOME/bds/compat"
        rm -f "$HOME/bds/libssl1.1.deb"
      fi
      if [[ ! -f "$HOME/bds/start.sh" ]]; then
        cat > "$HOME/bds/start.sh" <<'EOF'
#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
export LD_LIBRARY_PATH="$PWD/compat/usr/lib/x86_64-linux-gnu:$PWD${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec ./bedrock_server
EOF
        chmod +x "$HOME/bds/start.sh"
      fi
      command -v tmux >/dev/null || { echo 'Не найден tmux. Установи его: sudo apt-get install -y tmux'; exit 1; }
      write_linux_commands
      echo 'Готово. Команды: bdsstart, bdsconsole, bdsstop'
      exit 0
    fi
    echo "Каталог $HOME/bds уже существует, но bedrock_server не найден. Ничего не удаляю и не перезаписываю."
    exit 1
  fi
  SUDO=()
  if [[ "$(id -u)" -ne 0 ]]; then command -v sudo >/dev/null || { echo 'Установи sudo или запусти скрипт от root.'; exit 1; }; SUDO=(sudo); fi
  echo '[1/5] Обновляю список пакетов...'
  "${SUDO[@]}" apt-get update
  CURL_PKG=libcurl4
  SSL_PKG=libssl3
  apt-cache show libcurl4t64 >/dev/null 2>&1 && CURL_PKG=libcurl4t64
  apt-cache show libssl3t64 >/dev/null 2>&1 && SSL_PKG=libssl3t64
  echo '[2/5] Устанавливаю системные зависимости...'
  "${SUDO[@]}" apt-get install -y ca-certificates curl unzip tmux "$CURL_PKG" "$SSL_PKG" zlib1g
  echo '[3/5] Загружаю архив BDS...'
  TMP_ARCHIVE="$(mktemp)"
  trap 'rm -f "$TMP_ARCHIVE"' EXIT
  curl -fL --retry 3 "$URL" -o "$TMP_ARCHIVE"
  echo "$SHA256  $TMP_ARCHIVE" | sha256sum -c -
  echo '[4/5] Распаковываю BDS...'
  mkdir -p "$HOME/bds"
  unzip -o "$TMP_ARCHIVE" -d "$HOME/bds"
  [[ -f "$HOME/bds/bedrock_server" ]] || { echo 'В архиве не найден bedrock_server.'; exit 1; }
  chmod +x "$HOME/bds/bedrock_server"
  echo 'Загружаю совместимую libssl.so.1.1 в каталог BDS...'
  curl -fL --retry 3 "$SSL_COMPAT_URL" -o "$HOME/bds/libssl1.1.deb"
  mkdir -p "$HOME/bds/compat"
  dpkg-deb -x "$HOME/bds/libssl1.1.deb" "$HOME/bds/compat"
  rm -f "$HOME/bds/libssl1.1.deb"
  cat > "$HOME/bds/start.sh" <<'EOF'
#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"
export LD_LIBRARY_PATH="$PWD/compat/usr/lib/x86_64-linux-gnu:$PWD${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec ./bedrock_server
EOF
  chmod +x "$HOME/bds/start.sh"
  echo '[5/5] Проверяю доступность библиотек...'
  if command -v ldd >/dev/null && ldd "$HOME/bds/bedrock_server" | grep -q 'not found'; then
    echo 'Не найдены необходимые библиотеки. Вывод ldd:'
    ldd "$HOME/bds/bedrock_server" | grep 'not found' || true
    exit 1
  fi
  echo '[5/5] Создаю команды управления...'
  write_linux_commands
  echo 'Установка завершена. Каталог: '"$HOME/bds"
  echo 'Команды: bdsstart, bdsconsole, bdsstop'
  echo 'Если команды не находятся, открой новый терминал или выполни: export PATH="$HOME/.local/bin:$PATH"'
fi
