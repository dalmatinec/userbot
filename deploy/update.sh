#!/usr/bin/env bash
# Обновить бота (и все копии white label) до свежей версии из GitHub:
#   bash /opt/karamelka/deploy/update.sh
set -euo pipefail
cd /opt/karamelka
# бэкап базы до обновления: на сервере и владельцу в личку бота (если не вышло, обновление всё равно идёт)
.venv/bin/python -m bot.services.backup || echo "бэкап перед обновлением не получился, проверь вручную"
git pull --ff-only
.venv/bin/pip install -q -r requirements.txt
cp deploy/karamelka.service /etc/systemd/system/karamelka.service
cp deploy/karamelka@.service /etc/systemd/system/karamelka@.service
systemctl daemon-reload
systemctl restart karamelka
# копии клиентов работают на том же коде, перезапускаем и их
for unit in $(systemctl list-units --type=service --state=running --no-legend 'karamelka@*' | awk '{print $1}'); do
    systemctl restart "$unit"
done
# защита: сторож, лимиты логов, автозапуск (повторный запуск безопасен)
bash /opt/karamelka/deploy/harden.sh --quiet || echo "harden.sh: не всё получилось, запусти его отдельно"
sleep 2
systemctl --no-pager --lines=5 status karamelka || true
