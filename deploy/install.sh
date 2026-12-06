#!/usr/bin/env bash
# Установка или обновление бота на Ubuntu/Debian. Запускать от root:
#   bash /opt/karamelka/deploy/install.sh
# При первом запуске спросит токен, свой Telegram ID и ключ нейросети, запишет в /opt/karamelka/.env
set -euo pipefail

DIR=/opt/karamelka
cd "$DIR" || { echo "Сначала: git clone https://github.com/dalmatinec/userbot $DIR"; exit 1; }

# swap 5 ГБ, если его ещё нет: на сервере с 2 ГБ памяти без него тесно
bash "$DIR/deploy/swap.sh" 5 >/dev/null && echo "Swap: $(swapon --show=SIZE --noheadings | head -1)"

if ! python3 -c "import venv, ensurepip" 2>/dev/null; then
    apt-get update -qq && apt-get install -y -qq python3-venv
fi
id karamelka >/dev/null 2>&1 || useradd --system --home "$DIR" --shell /usr/sbin/nologin karamelka

[ -d .venv ] || python3 -m venv .venv
.venv/bin/pip install -q --upgrade pip
.venv/bin/pip install -q -r requirements.txt

if [ ! -f .env ]; then
    cp .env.example .env
    read -rp "Токен бота от @BotFather: " TOKEN
    read -rp "Твой Telegram ID (несколько через запятую): " OWNERS
    read -rp "Ключ API нейросети, можно пусто: " AIKEY
    sed -i "s|^BOT_TOKEN=.*|BOT_TOKEN=$TOKEN|; s|^OWNER_IDS=.*|OWNER_IDS=$OWNERS|; s|^AI_API_KEY=.*|AI_API_KEY=$AIKEY|" .env
fi
mkdir -p data
chown -R karamelka:karamelka data
chown karamelka:karamelka .env && chmod 600 .env

cp deploy/karamelka.service /etc/systemd/system/karamelka.service
systemctl daemon-reload
systemctl enable karamelka >/dev/null
systemctl restart karamelka
bash "$DIR/deploy/harden.sh" --quiet || true
sleep 3
systemctl --no-pager --lines=8 status karamelka || true
echo
echo "Готово. Логи: journalctl -u karamelka -f   Настройки: nano $DIR/.env, потом systemctl restart karamelka"
