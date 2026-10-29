#!/usr/bin/env bash
# Диагностика настроек питания ноутбука в Fedora. Ничего не изменяет.

set -u
set -o pipefail

require_wol=0
use_color=1

usage() {
  cat <<'EOF'
Использование: ./check-fedora-laptop-power.sh [--require-wol] [--no-color]

  --require-wol  Считать выключенный Wake-on-LAN ошибкой.
  --no-color     Отключить цвета (также поддерживается NO_COLOR).
  -h, --help     Показать эту справку.

Скрипт только читает настройки. Код 1 возвращается лишь при обнаруженной
ошибке; скрытые BIOS/UEFI параметры отмечаются как требующие ручной проверки.
EOF
}

while (($#)); do
  case "$1" in
    --require-wol) require_wol=1 ;;
    --no-color) use_color=0 ;;
    -h|--help) usage; exit 0 ;;
    *) printf 'Неизвестный параметр: %s\n\n' "$1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

if [[ ! -t 1 || -n ${NO_COLOR:-} || ${TERM:-} == dumb ]]; then
  use_color=0
fi

if ((use_color)); then
  c_green=$'\033[32m'; c_yellow=$'\033[33m'; c_red=$'\033[31m'
  c_blue=$'\033[36m'; c_bold=$'\033[1m'; c_dim=$'\033[2m'; c_reset=$'\033[0m'
else
  c_green=''; c_yellow=''; c_red=''; c_blue=''; c_bold=''; c_dim=''; c_reset=''
fi

passed=0
warnings=0
failed=0
info=0

result() {
  local state=$1 title=$2 value=$3 detail=${4:-}
  local icon color
  case "$state" in
    pass) icon='✓'; color=$c_green; ((passed+=1)) ;;
    warn) icon='?'; color=$c_yellow; ((warnings+=1)) ;;
    fail) icon='✗'; color=$c_red; ((failed+=1)) ;;
    info) icon='•'; color=$c_blue; ((info+=1)) ;;
  esac
  printf '%s%s%s  %s%-31s%s  %s\n' "$color" "$icon" "$c_reset" "$c_bold" "$title" "$c_reset" "$value"
  [[ -n $detail ]] && printf '   %s%s%s\n' "$c_dim" "$detail" "$c_reset"
}

read_file() {
  [[ -r $1 ]] && tr -d '[:space:]' < "$1"
}

percent_health() {
  local battery=$1 full design
  for pair in 'energy_full energy_full_design' 'charge_full charge_full_design'; do
    read -r full_name design_name <<< "$pair"
    full=$(read_file "$battery/$full_name" || true)
    design=$(read_file "$battery/$design_name" || true)
    if [[ $full =~ ^[0-9]+$ && $design =~ ^[0-9]+$ ]] && ((design > 0)); then
      awk -v f="$full" -v d="$design" 'BEGIN { printf "%.0f", f * 100 / d }'
      return 0
    fi
  done
  return 1
}

printf '\n%sПроверка питания ноутбука с Fedora%s\n' "$c_bold" "$c_reset"
printf '%s%s · %s · ядро %s%s\n\n' "$c_dim" \
  "$(hostname 2>/dev/null || printf unknown)" \
  "$(cat /sys/class/dmi/id/product_name 2>/dev/null || printf 'модель неизвестна')" \
  "$(uname -r)" "$c_reset"

printf '%sБатарея%s\n' "$c_bold" "$c_reset"
shopt -s nullglob
batteries=(/sys/class/power_supply/BAT*)
if ((${#batteries[@]} == 0)); then
  result warn 'Батарея' 'не обнаружена' 'В /sys/class/power_supply нет устройства BAT*.'
else
  for battery in "${batteries[@]}"; do
    battery_name=${battery##*/}
    capacity=$(read_file "$battery/capacity" || true)
    status=$(read_file "$battery/status" || true)
    health=$(percent_health "$battery" || true)
    battery_text="заряд ${capacity:-?}%"
    [[ -n $health ]] && battery_text+=", здоровье ${health}%"
    [[ -n $status ]] && battery_text+=", $status"
    if [[ -z $health ]]; then
      result warn "$battery_name · здоровье" "$battery_text" 'Драйвер не отдаёт полную и заводскую ёмкость; при необходимости проверьте через upower.'
    elif [[ $health =~ ^[0-9]+$ && $health -lt 70 ]]; then
      result warn "$battery_name · здоровье" "$battery_text" 'Полная ёмкость ниже 70% от заводской.'
    else
      result pass "$battery_name · здоровье" "$battery_text"
    fi

    threshold_file=''
    for candidate in charge_control_end_threshold charge_stop_threshold charge_limit charge_threshold; do
      if [[ -r $battery/$candidate ]]; then threshold_file=$battery/$candidate; break; fi
    done
    if [[ -n $threshold_file ]]; then
      threshold=$(read_file "$threshold_file" || true)
      if [[ $threshold =~ ^[0-9]+$ && $threshold -lt 100 ]]; then
        result pass "$battery_name · лимит заряда" "$threshold%" "Интерфейс ядра: $threshold_file"
      elif [[ $threshold =~ ^[0-9]+$ ]]; then
        result fail "$battery_name · лимит заряда" "$threshold% (выключен)" "Поддерживаемый лимит доступен в $threshold_file. Для постоянно подключённого ноутбука рекомендуется 70–80%."
      else
        result warn "$battery_name · лимит заряда" 'значение не читается' "$threshold_file"
      fi
    else
      conservation=''
      for candidate in /sys/bus/platform/drivers/ideapad_acpi/*/conservation_mode; do
        [[ -r $candidate ]] && conservation=$candidate && break
      done
      if [[ -n $conservation ]]; then
        value=$(read_file "$conservation" || true)
        if [[ $value == 1 ]]; then
          result pass "$battery_name · лимит заряда" 'режим сохранения включён' "$conservation"
        else
          result fail "$battery_name · лимит заряда" 'режим сохранения выключен' "$conservation"
        fi
      else
        result warn "$battery_name · лимит заряда" 'не виден из Linux' 'Проверьте Battery Health/Conservation/Charge Limit в BIOS/UEFI или утилите производителя.'
      fi
    fi
  done
fi

printf '\n%sВосстановление питания%s\n' "$c_bold" "$c_reset"
bios_output=''
if command -v fwupdmgr >/dev/null 2>&1; then
  bios_output=$(LC_ALL=C fwupdmgr get-bios-settings 2>/dev/null || true)
fi

power_records=''
if [[ -n $bios_output ]]; then
  power_records=$(awk 'BEGIN { RS=""; ORS="\n---\n" }
    tolower($0) ~ /(ac.?attach|ac.?power|power.?loss|power.?recovery|after.?power|restore.?power|wake.?on.?ac)/ { print }' <<< "$bios_output")
fi

if [[ -n $power_records ]]; then
  compact=$(printf '%s' "$power_records" | sed -E 's/^[[:space:]]+//; /^---$/d; /^[[:space:]]*$/d' | awk 'BEGIN { first=1 } { if (!first) printf " | "; printf "%s", $0; first=0 }')
  if grep -Eiq '(current value|value)[^[:alnum:]]*(disabled|off|stay.?off)' <<< "$power_records"; then
    result fail 'Питание после AC/loss' 'выключено в настройках firmware' "$compact"
    result fail 'Загрузка после сбоя' 'останется выключенным' 'Измените настройку firmware и один раз проведите контролируемый тест.'
  elif grep -Eiq '(enabled|power.?on|last.?state|previous.?state)' <<< "$power_records"; then
    result pass 'Питание после AC/loss' 'настройка firmware найдена' "$compact"
    result warn 'Загрузка после сбоя' 'настроено; нужен тест' 'После выключения отсоедините и верните питание, чтобы один раз подтвердить поведение.'
  else
    result warn 'Питание после AC/loss' 'значение настройки неясно' "$compact"
    result warn 'Загрузка после сбоя' 'нужен ручной тест' 'Названия параметров зависят от производителя.'
  fi
else
  detail='Откройте BIOS/UEFI и включите “Power on AC attach” или “Restore/AC Power Recovery”, если такой пункт есть.'
  [[ ! -x $(command -v fwupdmgr 2>/dev/null || true) ]] && detail+=' fwupdmgr не установлен.'
  result warn 'Питание после AC/loss' 'не читается из Fedora' "$detail"
  result warn 'Загрузка после сбоя' 'нужен ручной тест' 'После настройки BIOS/UEFI один раз отключите и верните внешнее питание.'
fi

printf '\n%sWake-on-LAN%s\n' "$c_bold" "$c_reset"
ethernet_count=0
for net_path in /sys/class/net/*; do
  iface=${net_path##*/}
  [[ $iface == lo || ! -e $net_path/device || -d $net_path/wireless ]] && continue
  type=$(read_file "$net_path/type" || true)
  [[ $type != 1 ]] && continue
  ((ethernet_count+=1))
  if ! command -v ethtool >/dev/null 2>&1; then
    result warn "WOL · $iface" 'нет ethtool для проверки' 'Установите: sudo dnf install ethtool'
    continue
  fi
  ethtool_output=$(LC_ALL=C ethtool "$iface" 2>/dev/null || true)
  supports=$(sed -nE 's/^[[:space:]]*Supports Wake-on:[[:space:]]*(.*)/\1/p' <<< "$ethtool_output")
  wake=$(sed -nE 's/^[[:space:]]*Wake-on:[[:space:]]*(.*)/\1/p' <<< "$ethtool_output")
  if [[ $wake == *g* ]]; then
    result pass "WOL · $iface" "включён (magic packet; поддержка ${supports:-?})"
  elif [[ -z $supports || $supports == d ]]; then
    result warn "WOL · $iface" 'не поддерживается драйвером/NIC' 'Также проверьте поддержку WOL в BIOS/UEFI.'
  elif ((require_wol)); then
    result fail "WOL · $iface" "выключен (режим: ${wake:-неизвестен})" 'Включите magic-packet WOL в активном профиле NetworkManager и BIOS/UEFI.'
  else
    result info "WOL · $iface" "выключен (допустимо; поддержка $supports)" 'Запустите с --require-wol, если сервер должен просыпаться удалённо.'
  fi
done
if ((ethernet_count == 0)); then
  if ((require_wol)); then
    result fail 'Wake-on-LAN' 'проводной интерфейс не найден' 'Обычному WOL нужен поддерживаемый проводной адаптер.'
  else
    result warn 'Wake-on-LAN' 'проводной интерфейс не найден' 'Используйте --require-wol после подключения поддерживаемого адаптера.'
  fi
fi

printf '\n%sТепловой профиль%s\n' "$c_bold" "$c_reset"
profile=''
profile_source=''
if command -v powerprofilesctl >/dev/null 2>&1; then
  profile=$(powerprofilesctl get 2>/dev/null || true)
  profile_source='powerprofilesctl'
fi
if [[ -z $profile && -r /sys/firmware/acpi/platform_profile ]]; then
  profile=$(read_file /sys/firmware/acpi/platform_profile || true)
  profile_source='/sys/firmware/acpi/platform_profile'
fi
case "${profile,,}" in
  balanced|quiet|low-power|cool)
    result pass 'Тепловой профиль' "$profile" "$profile_source"
    ;;
  performance|balanced-performance)
    result fail 'Тепловой профиль' "$profile" 'Для постоянно работающего ноутбука лучше balanced или quiet, если performance не выбран намеренно.'
    ;;
  '')
    result warn 'Тепловой профиль' 'не виден из Fedora' 'Проверьте Thermal/Performance Profile в BIOS/UEFI: balanced, quiet, cool или low-power.'
    ;;
  *)
    result warn 'Тепловой профиль' "$profile" "Неизвестный профиль из $profile_source; убедитесь, что он стабильный, а не агрессивный."
    ;;
esac

printf '\n%sИтог%s  ' "$c_bold" "$c_reset"
printf '%s%d успешно%s · %s%d требуют проверки%s · %s%d ошибок%s' \
  "$c_green" "$passed" "$c_reset" "$c_yellow" "$warnings" "$c_reset" "$c_red" "$failed" "$c_reset"
((info > 0)) && printf ' · %s%d справочно%s' "$c_blue" "$info" "$c_reset"
printf '\n'

if ((failed > 0)); then
  printf '%sИсправьте найденные ошибки и запустите проверку снова.%s\n\n' "$c_red" "$c_reset"
  exit 1
fi
if ((warnings > 0)); then
  printf '%sОшибок не найдено; пункты с “?” нужно проверить в BIOS/UEFI или физическим тестом.%s\n\n' "$c_yellow" "$c_reset"
else
  printf '%sВсе доступные системе проверки пройдены.%s\n\n' "$c_green" "$c_reset"
fi
