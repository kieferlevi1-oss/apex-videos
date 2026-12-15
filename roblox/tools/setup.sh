#!/usr/bin/env bash
# Installiert die Werkzeuge der Roblox-Pipeline (einmal pro Umgebung, ~5-10 Min).
#   rojo   – baut aus Luau-Dateien eine Roblox-Place-Datei (.rbxlx)
#   selene – Linter für Luau mit Roblox-API
#   lune   – führt Luau außerhalb von Roblox aus (Logik-Tests, Place prüfen)
set -euo pipefail
export PATH="$HOME/.cargo/bin:/root/.cargo/bin:$PATH"
command -v cargo >/dev/null || { echo "cargo fehlt (https://rustup.rs)"; exit 1; }
command -v rojo   >/dev/null || cargo install rojo --locked
command -v selene >/dev/null || cargo install selene --locked --no-default-features --features roblox
command -v lune   >/dev/null || cargo install lune --locked
rojo --version; selene --version; lune --version
