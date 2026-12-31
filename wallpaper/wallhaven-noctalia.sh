#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
config="${WALLHAVEN_CONFIG:-$script_dir/env.conf}"

die() {
    printf '%s\n' "$*" >&2
    exit 1
}

load_config() {
    [[ -f "$config" ]] || return 0
    local setting name
    while IFS= read -r setting || [[ -n "$setting" ]]; do
        [[ -z "$setting" || "$setting" == \#* ]] && continue
        [[ "$setting" == *=* ]] || die 'Expected KEY=value in env.conf.'
        name="${setting%%=*}"
        case "$name" in
            WALLHAVEN_RESOLUTION|WALLHAVEN_RATIOS|WALLHAVEN_PURITY|WALLHAVEN_CATEGORIES|WALLHAVEN_SORTING|WALLHAVEN_TOPRANGE|WALLHAVEN_PAGES|WALLHAVEN_QUERY|WALLHAVEN_QUERIES)
                if [[ ! -v "$name" ]]; then printf -v "$name" '%s' "${setting#*=}"; fi
                ;;
            *) die 'Unsupported setting in env.conf.' ;;
        esac
    done < "$config"
}

fetch_url() {
    local -a search_terms=() urls=() request=()
    local attempt page query response paths
    local pages="${WALLHAVEN_PAGES:-20}"
    local sorting="${WALLHAVEN_SORTING:-random}"
    local purity="${WALLHAVEN_PURITY:-100}"
    local categories="${WALLHAVEN_CATEGORIES:-111}"
    local top_range="${WALLHAVEN_TOPRANGE:-1M}"
    [[ "$pages" =~ ^[1-9][0-9]{0,2}$ ]] || die 'WALLHAVEN_PAGES must be between 1 and 999.'
    [[ "$purity" =~ ^[01]{3}$ && "$purity" != 000 ]] || die 'Invalid WALLHAVEN_PURITY.'
    [[ "$categories" =~ ^[01]{3}$ && "$categories" != 000 ]] || die 'Invalid WALLHAVEN_CATEGORIES.'
    case "$sorting" in random|date_added|relevance|views|favorites|toplist) ;; *) die 'Invalid WALLHAVEN_SORTING.' ;; esac
    if [[ "$purity" == ??1 && -z "${WALLHAVEN_API_KEY:-}" ]]; then
        die 'This purity filter requires WALLHAVEN_API_KEY in the environment.'
    fi
    if [[ -z "${WALLHAVEN_QUERY:-}" && -n "${WALLHAVEN_QUERIES:-}" ]]; then
        IFS='|' read -r -a search_terms <<< "$WALLHAVEN_QUERIES"
    fi
    for attempt in 1 2 3 4 5; do
        query="${WALLHAVEN_QUERY:-}"
        (( ${#search_terms[@]} == 0 )) || query="${search_terms[RANDOM % ${#search_terms[@]}]}"
        page=$(( RANDOM % pages + 1 ))
        if [[ "$sorting" == toplist ]]; then page=$(( RANDOM % 2 + 1 )); fi
        request=(
            --data-urlencode "q=$query" --data-urlencode "page=$page" \
            --data-urlencode "atleast=${WALLHAVEN_RESOLUTION:-2560x1440}" \
            --data-urlencode "ratios=${WALLHAVEN_RATIOS:-16x9}" \
            --data-urlencode "purity=$purity" --data-urlencode "categories=$categories" \
            --data-urlencode "sorting=$sorting")
        if [[ "$sorting" == toplist ]]; then request+=(--data-urlencode "topRange=$top_range"); fi
        if [[ -n "${WALLHAVEN_API_KEY:-}" ]]; then request+=(--data-urlencode "apikey=$WALLHAVEN_API_KEY"); fi
        response="$(curl -fsSG --proto '=https' --max-time 20 'https://wallhaven.cc/api/v1/search' "${request[@]}")" || return 1
        paths="$(jq -r '.data[]?.path // empty' <<< "$response")" || return 1
        [[ -n "$paths" ]] || continue
        mapfile -t urls <<< "$paths"
        printf '%s\n' "${urls[RANDOM % ${#urls[@]}]}"
        return 0
    done
    die 'Wallhaven did not return a matching wallpaper.'
}

download() {
    local pictures wallpaper_dir url image partial
    command -v curl >/dev/null || die 'curl is not on PATH.'
    command -v jq >/dev/null || die 'jq is not on PATH.'
    load_config
    pictures="$(xdg-user-dir PICTURES 2>/dev/null || true)"
    if [[ "$pictures" != /* || "$pictures" == "$HOME" ]]; then pictures="$HOME/Pictures"; fi
    wallpaper_dir="${WALL_DIR:-$pictures/Wallpapers}"
    url="$(fetch_url)" || return 1
    [[ "$url" =~ ^https://w[.]wallhaven[.]cc/full/[[:alnum:]]+/wallhaven-[[:alnum:]]+[.](jpg|png)$ ]] || die 'Unexpected image URL.'
    mkdir -p -- "$wallpaper_dir"
    image="$wallpaper_dir/${url##*/}"
    if [[ ! -f "$image" ]]; then
        partial="$(mktemp --tmpdir="$wallpaper_dir" .download-XXXXXXXX)"
        if curl -fsSL --proto '=https' --proto-redir '=https' --max-time 120 -o "$partial" "$url"; then
            mv -- "$partial" "$image"
        else
            unlink -- "$partial"
            die 'Wallpaper download failed.'
        fi
    fi
    printf '%s\n' "$image"
}

case "${1:-help}" in
    fetch) download ;;
    new)
        command -v noctalia >/dev/null || die 'Noctalia is not on PATH.'
        image="$(download)"
        noctalia msg wallpaper-set "$image"
        ;;
    local)
        command -v noctalia >/dev/null || die 'Noctalia is not on PATH.'
        noctalia msg wallpaper-random
        ;;
    help|-h|--help) printf 'Usage: %s {fetch|new|local|help}\n' "${0##*/}" ;;
    *) die "Unknown command: $1" ;;
esac
