# BDS 1.11.1.2 на Ubuntu x86-64

Инструкция для Bedrock Dedicated Server 1.11.1.2 из релиза [`v1.11.1.2-BDS`](https://github.com/HookHatai/PocketMine-mob/releases/tag/v1.11.1.2-BDS). Архив BDS собран для x86-64 и требует `libssl.so.1.1`. В актуальной Ubuntu по умолчанию стоит OpenSSL 3, поэтому совместимая библиотека распаковывается **локально в `~/bds/compat`**, без замены системного OpenSSL.

> Это руководство для Ubuntu x86-64. Для ARM/Termux эти команды не подходят.

## Установка одной командой

После того как `install-bds.sh` будет добавлен в корень GitHub-репозитория, установка на чистой Ubuntu выполняется одной строкой:

```bash
git clone https://github.com/HookHatai/PocketMine-mob.git && cd PocketMine-mob && bash install-bds.sh
```

Сейчас файл установщика ещё нужно скопировать в репозиторий. Из Ubuntu под WSL скопируйте подготовленный скрипт так:

```bash
cp /mnt/c/Users/miri2/Documents/Codex/2026-11-27/pocketmine-1-6-x-bds-install/install-bds.sh ~/PocketMine-mob/install-bds.sh
```

Затем запускайте его из уже клонированной папки:

```bash
cd ~/PocketMine-mob && bash install-bds.sh
```

Установщик остановится, если `~/bds` уже существует, чтобы не затронуть мир и настройки. Перед повторной установкой сохраните или удалите эту папку.

## Установка с чистого листа

Скопируйте весь блок в терминал. Если `~/bds` уже существует, блок остановится, чтобы не перезаписать мир или настройки.

```bash
set -e
if [ -e "$HOME/bds" ]; then
  echo "Каталог ~/bds уже существует. Сначала сделайте резервную копию или выберите другой каталог."
  exit 1
fi
sudo apt-get update
CURL_LIB=libcurl4
SSL_LIB=libssl3
apt-cache show libcurl4t64 >/dev/null 2>&1 && CURL_LIB=libcurl4t64
apt-cache show libssl3t64 >/dev/null 2>&1 && SSL_LIB=libssl3t64
sudo apt-get install -y ca-certificates curl unzip tmux nano "$CURL_LIB" "$SSL_LIB" zlib1g
mkdir -p "$HOME/bds" "$HOME/.local/bin"
cd "$HOME/bds"
curl -fL --retry 3 "https://github.com/HookHatai/PocketMine-mob/releases/download/v1.11.1.2-BDS/bedrock-server-1.11.1.2.zip" -o server.zip
echo "3af78d4b61104c629e419ed7be5d9a731863922f72e1f2f383e0a0578c92d05e  server.zip" | sha256sum -c -
unzip -oq server.zip
test -f bedrock_server
chmod +x bedrock_server
curl -fL --retry 3 "https://archive.ubuntu.com/ubuntu/pool/main/o/openssl/libssl1.1_1.1.1f-1ubuntu2.24_amd64.deb" -o libssl1.1.deb
mkdir -p compat
dpkg-deb -x libssl1.1.deb compat
rm libssl1.1.deb
cat > start.sh <<'EOF'
#!/usr/bin/env bash
set -e
cd "$HOME/bds"
export LD_LIBRARY_PATH="$HOME/bds/compat/usr/lib/x86_64-linux-gnu:$HOME/bds${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
exec ./bedrock_server
EOF
chmod +x start.sh
```

## Команды управления

Следующие команды создают `bdsstart`, `bdsconsole` и `bdsstop` в `~/.local/bin`:

```bash
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/bdsstart" <<'EOF'
#!/usr/bin/env bash
set -e
if tmux has-session -t bds 2>/dev/null; then
  echo 'BDS уже запущен. Подключение: bdsconsole'
  exit 0
fi
BDS_DIR="$HOME/bds"
tmux new-session -d -s bds "cd \"$BDS_DIR\" && export LD_LIBRARY_PATH=\"$BDS_DIR/compat/usr/lib/x86_64-linux-gnu:$BDS_DIR\" && exec ./bedrock_server"
sleep 3
if tmux has-session -t bds 2>/dev/null; then
  echo 'BDS запущен. Консоль: bdsconsole'
else
  echo 'Сервер завершился при запуске. Запусти bdsconsole, чтобы посмотреть вывод.'
  exit 1
fi
EOF
cat > "$HOME/.local/bin/bdsconsole" <<'EOF'
#!/usr/bin/env bash
if tmux has-session -t bds 2>/dev/null; then
  exec tmux attach-session -t bds
else
  echo 'BDS не запущен. Сначала введи bdsstart.'
  exit 1
fi
EOF
cat > "$HOME/.local/bin/bdsstop" <<'EOF'
#!/usr/bin/env bash
if tmux has-session -t bds 2>/dev/null; then
  tmux send-keys -t bds 'stop' Enter
  echo 'Команда остановки отправлена.'
else
  echo 'BDS не запущен.'
fi
EOF
chmod +x "$HOME/.local/bin/bdsstart" "$HOME/.local/bin/bdsconsole" "$HOME/.local/bin/bdsstop"
for f in "$HOME/.bashrc" "$HOME/.profile"; do
  touch "$f"
  grep -Fqx 'export PATH="$HOME/.local/bin:$PATH"' "$f" || printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$f"
done
export PATH="$HOME/.local/bin:$PATH"
```

Теперь доступны команды:

```bash
bdsstart    # запустить сервер в фоне
bdsconsole  # открыть консоль сервера
bdsstop     # штатно остановить сервер
```

В консоли для выхода без остановки нажмите `Ctrl+B`, затем `D`. Сервер продолжит работать в фоне. Команда `stop` в консоли также останавливает сервер штатно.

## Настройки сервера

Файл называется **`server.properties`**, а не `properties.txt`. Он находится в `~/bds/server.properties` и появляется после первого запуска BDS. Остановите сервер и откройте файл:

```bash
bdsstop
nano ~/bds/server.properties
```

Меняйте значения после `=`. Для BDS 1.11 используйте `white-list` (в новых версиях ключ может называться `allow-list`). Пример основных настроек:

```properties
server-name=My Bedrock Server
gamemode=survival
force-gamemode=false
difficulty=normal
allow-cheats=false
max-players=10
online-mode=true
white-list=false
server-port=19132
server-portv6=19133
view-distance=12
tick-distance=4
player-idle-timeout=30
max-threads=8
level-name=Bedrock level
level-seed=
default-player-permission=member
texturepack-required=false
```

Сохранить в nano: `Ctrl+O`, `Enter`; выйти: `Ctrl+X`. После изменений запустите сервер снова:

```bash
bdsstart
```

`level-seed` применяется при создании нового мира. Если мир уже создан, изменение seed его не перегенерирует. Чтобы сменить seed существующего мира, сначала остановите сервер и сделайте копию папки `worlds`.

Если включили `white-list=true`, добавляйте игроков командой в консоли сервера:

```text
whitelist add Gamertag
```

## Резервная копия

Остановите сервер и архивируйте весь каталог, включая настройки и миры:

```bash
bdsstop
tar -czf "$HOME/bds-backup-$(date +%F-%H%M).tar.gz" -C "$HOME" bds
```

## Полное удаление BDS

Команда ниже сначала запросит подтверждение. Удаление `~/bds` удалит сервер, миры, настройки и резервные копии, хранящиеся внутри этой папки. Сначала сделайте резервную копию, если она нужна.

```bash
bdsstop 2>/dev/null || true
read -r -p 'Для удаления ~/bds и всех миров введи DELETE: ' confirm
if [ "$confirm" = DELETE ]; then
  rm -rf -- "$HOME/bds"
  rm -f -- "$HOME/.local/bin/bdsstart" "$HOME/.local/bin/bdsconsole" "$HOME/.local/bin/bdsstop"
  echo 'Каталог сервера и команды управления удалены.'
else
  echo 'Удаление отменено.'
fi
```

Пакеты Ubuntu и локальные библиотеки OpenSSL 1.1 после удаления сервера остаются. Совместимая библиотека OpenSSL находится внутри `~/bds/compat` и удаляется вместе с этой папкой.

## Подключение игроков

Порт по умолчанию — UDP `19132`. Для подключения из локальной сети укажите локальный IP Ubuntu и этот порт в Minecraft Bedrock. Если включён UFW, откройте UDP-порт:

```bash
sudo ufw allow 19132/udp
```

Для подключения через интернет дополнительно настройте UDP-переадресацию порта `19132` на роутере. Не отключайте `online-mode` для открытого сервера.

## Ссылки

- [Релиз BDS 1.11.1.2 и архив](https://github.com/HookHatai/PocketMine-mob/releases/tag/v1.11.1.2-BDS)
- [Справка Microsoft по `server.properties`](https://learn.microsoft.com/minecraft/creator/documents/bedrockserver/server-properties)
- [Справка Microsoft по настройке BDS на Ubuntu](https://learn.microsoft.com/minecraft/creator/documents/bedrockserver/getting-started?view=minecraft-bedrock-stable)
