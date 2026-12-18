#!/usr/bin/env bash
set -eu
dev="$(cd "$(dirname "$0")/.." && pwd)"
engine="${GODOT:-godot}"
case "$("$engine" --version)" in 4.7.2.stable*) ;; *) printf '%s\n' '需要 Godot 4.7.2 stable 与同版 Web 导出模板' >&2; exit 1;; esac
mkdir -p "$dev/build/web"
"$engine" --headless --path "$dev/game" --editor --import --quit
"$engine" --headless --path "$dev/game" --export-release Web "$dev/build/web/index.html"
test -s "$dev/build/web/index.pck"
