#!/bin/bash
# Установка плазмоида Menu11. Запускать из корня репозитория (рядом с папкой
# com.github.adhec.Menu11/), путь к нему вычисляется от расположения скрипта.
#
#   ./install.sh                 от пользователя: кладёт в
#                                ~/.local/share/plasma/plasmoids и перезапускает
#                                plasmashell этого пользователя;
#   sudo ./install.sh  (или su) от root: кладёт в /usr/share/plasma/plasmoids и
#                                перезапускает plasmashell пользователя, который
#                                вызвал установку (SUDO_USER, а при plain su —
#                                владелец запущенного plasmashell). Старая копия
#                                в ~/.local удаляется: она перекрывает системную.

set -u

SRC="$(cd -- "$(dirname -- "$0")" && pwd)"

THEME_NAME="com.github.adhec.Menu11"
UNIT="plasma-plasmashell.service"

die() { echo "ОШИБКА: $*" >&2; exit 1; }
warn_restart() {
    echo "ВНИМАНИЕ: plasmashell перезапустить не удалось ($1)."
    echo "          Снимите и заново добавьте виджет либо выйдите из сессии и войдите."
}

[[ -d "$SRC/$THEME_NAME" ]] || die "не найден $SRC/$THEME_NAME"

# --- куда кладём и чей plasmashell перезапускаем -----------------------------
TARGET_USER=""
if [[ ${EUID} -eq 0 ]]; then
    echo "Режим root: установка в /usr/share/plasma/plasmoids"
    THEME_PATH="/usr/share/plasma/plasmoids"

    # Кто вызвал установку: sudo сообщает имя, plain su — нет; тогда берём
    # владельца запущенного plasmashell.
    TARGET_USER="${SUDO_USER:-}"
    [[ "$TARGET_USER" && "$TARGET_USER" != root ]] || TARGET_USER=""
    if [[ -z "$TARGET_USER" ]]; then
        pid="$(pgrep -x plasmashell | head -n 1 || true)"
        [[ -n "$pid" ]] && TARGET_USER="$(ps -o user= -p "$pid" | tr -d ' ')"
    fi

    # Копия в домашнем каталоге пользователя важнее системной — убираем,
    # иначе свежеустановленная системная версия не проявится.
    if [[ -n "$TARGET_USER" ]]; then
        uhome="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
        if [[ -n "$uhome" && -d "$uhome/.local/share/plasma/plasmoids/$THEME_NAME" ]]; then
            echo "Убираю пользовательскую копию $uhome/.local/share/plasma/plasmoids/$THEME_NAME"
            rm -rf -- "$uhome/.local/share/plasma/plasmoids/$THEME_NAME"
        fi
    fi
else
    echo "Режим пользователя: установка в ~/.local/share/plasma/plasmoids"
    THEME_PATH="$HOME/.local/share/plasma/plasmoids"
    TARGET_USER="$USER"
fi

# --- копирование ---------------------------------------------------------------
echo "Устанавливаю $THEME_NAME"
mkdir -p -- "$THEME_PATH"
rm -rf -- "$THEME_PATH/$THEME_NAME"
cp -vrf --remove-destination --no-dereference --preserve=links \
    "$SRC/$THEME_NAME" "$THEME_PATH/" || die "не удалось скопировать в $THEME_PATH"

# --- перезапуск plasmashell в сессии пользователя ------------------------------
if [[ ${EUID} -ne 0 ]]; then
    if systemctl --user restart "$UNIT" 2>/dev/null; then
        echo "plasmashell перезапущен"
    else
        warn_restart "нет пользовательской systemd-сессии или юнита $UNIT"
    fi
elif [[ -n "$TARGET_USER" ]]; then
    tuid="$(id -u "$TARGET_USER")"
    if runuser -u "$TARGET_USER" -- \
           env XDG_RUNTIME_DIR="/run/user/$tuid" \
               DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$tuid/bus" \
           systemctl --user restart "$UNIT" 2>/dev/null; then
        echo "plasmashell перезапущен (пользователь $TARGET_USER)"
    else
        warn_restart "пользователь $TARGET_USER, юнит $UNIT"
    fi
else
    warn_restart "не определён пользователь графической сессии"
fi

echo "Готово!"
