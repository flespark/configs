#!/usr/bin/env bash
set -euo pipefail

IP_API_URL="https://ipwho.is/"
WEATHER_API_URL="https://api.open-meteo.com/v1/forecast"
LOCATION_INTERVAL=1800
WEATHER_INTERVAL=600
CACHE_DIR="${TMPDIR:-/tmp}/tmux-open-meteo-${UID}"
LOCATION_FILE="${CACHE_DIR}/location.json"
LOCATION_LAST="${CACHE_DIR}/location.last"
WEATHER_FILE="${CACHE_DIR}/weather.json"
WEATHER_LAST="${CACHE_DIR}/weather.last"

get_option() {
    tmux show-option -gqv "$1" 2>/dev/null || true
}

write_cache() {
    local destination=$1 content=$2 temporary
    temporary=$(mktemp "${destination}.XXXXXX")
    printf '%s' "$content" >"${temporary}"
    mv "${temporary}" "${destination}"
}

fetch_location() {
    local response
    response=$(curl -4 -fsS --max-time 8 "${IP_API_URL}" 2>/dev/null) || return 1
    jq -ce 'select(.success == true) | {city, region, country, latitude, longitude}' <<<"${response}"
}

fetch_weather() {
    local latitude=$1 longitude=$2 response
    response=$(curl -4 -fsS --max-time 8 \
        "${WEATHER_API_URL}?latitude=${latitude}&longitude=${longitude}&current=temperature_2m,weather_code&timezone=auto" \
        2>/dev/null) || return 1
    jq -ce '.current | select((.temperature_2m | type) == "number" and (.weather_code | type) == "number") | {temperature_2m, weather_code}' <<<"${response}"
}

weather_icon() {
    case "$1" in
    0) printf '🔆' ;;
    1 | 2) printf '🌤️' ;;
    3 | 45 | 48) printf '☁️' ;;
    51 | 53 | 55 | 56 | 57 | 61 | 63 | 65 | 66 | 67 | 80 | 81 | 82) printf '🌧️' ;;
    71 | 73 | 75 | 77 | 85 | 86) printf '🌨️' ;;
    95 | 96 | 97 | 99) printf '⛈️' ;;
    *) printf '🌡️' ;;
    esac
}

show_fahrenheit=$(get_option @dracula-show-fahrenheit)
show_location=$(get_option @dracula-show-location)
hide_errors=$(get_option @dracula-weather-hide-errors)

fail() {
    if [ "${hide_errors:-false}" = true ]; then
        printf ''
    else
        printf 'Weather Unavailable\n'
    fi
    exit 0
}

command -v jq >/dev/null 2>&1 || fail
mkdir -p "${CACHE_DIR}"

now=$(date +%s)
last=$(cat "${LOCATION_LAST}" 2>/dev/null || printf '0')
if ((now - last > LOCATION_INTERVAL)); then
    if location=$(fetch_location); then
        write_cache "${LOCATION_FILE}" "${location}"
        printf '%s' "${now}" >"${LOCATION_LAST}"
    fi
fi

[ -s "${LOCATION_FILE}" ] || fail
location=$(cat "${LOCATION_FILE}")
latitude=$(jq -r '.latitude | numbers' <<<"${location}")
longitude=$(jq -r '.longitude | numbers' <<<"${location}")
[ -n "${latitude}" ] && [ -n "${longitude}" ] || fail

last=$(cat "${WEATHER_LAST}" 2>/dev/null || printf '0')
if ((now - last > WEATHER_INTERVAL)); then
    if weather=$(fetch_weather "${latitude}" "${longitude}"); then
        write_cache "${WEATHER_FILE}" "${weather}"
        printf '%s' "${now}" >"${WEATHER_LAST}"
    fi
fi

[ -s "${WEATHER_FILE}" ] || fail
weather=$(cat "${WEATHER_FILE}")
code=$(jq -r '.weather_code' <<<"${weather}")
icon=$(weather_icon "${code}")

if [ "${show_fahrenheit:-false}" = true ]; then
    temperature=$(jq -r '.temperature_2m * 9 / 5 + 32 | round' <<<"${weather}")
    unit='°F'
else
    temperature=$(jq -r '.temperature_2m | round' <<<"${weather}")
    unit='°C'
fi

if [ "${show_location:-true}" = true ]; then
    location_label=$(jq -r '.city // empty' <<<"${location}")
else
    location_label=''
fi

if [ -n "${location_label}" ]; then
    printf '%s %s%s %s' "${icon}" "${temperature}" "${unit}" "${location_label}"
else
    printf '%s %s%s' "${icon}" "${temperature}" "${unit}"
fi
