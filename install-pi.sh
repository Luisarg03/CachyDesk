#!/usr/bin/env bash
set -euo pipefail

if (( EUID == 0 )); then
    printf 'Ejecutá el instalador con tu usuario, sin sudo.\n' >&2
    exit 1
fi

pi_path="$(command -v pi || true)"
if [[ -z "$pi_path" && -x "$HOME/.local/bin/pi" ]]; then
    pi_path="$HOME/.local/bin/pi"
fi
if [[ -n "$pi_path" ]]; then
    "$pi_path" --version
    printf 'Pi ya está instalado. Abrilo desde este repo con: %q\n' "$pi_path"
    exit 0
fi

if ! command -v node >/dev/null || ! command -v npm >/dev/null; then
    printf 'Faltan Node.js o npm. Pacman pedirá confirmar la instalación y actualización del sistema.\n'
    sudo pacman -Syu --needed nodejs npm
fi

if ! node -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 22 || (major === 22 && minor >= 19) ? 0 : 1)'; then
    printf 'Pi requiere Node.js 22.19 o posterior. Actualizá Node.js y repetí el instalador.\n' >&2
    exit 1
fi

npm install --global --ignore-scripts --prefix "$HOME/.local" '@earendil-works/pi-coding-agent@1.12.0'
"$HOME/.local/bin/pi" --version
printf 'Abrí Pi desde este repo con: %q\n' "$HOME/.local/bin/pi"
