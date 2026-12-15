#!/usr/bin/env bash
# Prüft und baut ein Spiel:  tools/build.sh spiele/<name>
# Ergebnis: spiele/<name>/build/<name>.rbxlx
set -euo pipefail
export PATH="$HOME/.cargo/bin:/root/.cargo/bin:/tmp/selene-bin/bin:$PATH"
GAME="${1:?Pfad zum Spielordner angeben, z. B. spiele/reel-thieves}"
GAME="$(cd "$GAME" && pwd)"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
NAME="$(basename "$GAME")"
cd "$ROOT"

echo "== 1/4 Linter (selene)"
if [ ! -f "$GAME/roblox.yml" ]; then
  (cd "$GAME" && selene generate-roblox-std) || {
    # Hinter TLS-Proxys: API-Dump mit curl laden (gepatchtes selene liest SELENE_API_DUMP)
    curl -sL -o /tmp/apidump.json https://raw.githubusercontent.com/CloneTrooper1019/Roblox-Client-Tracker/roblox/API-Dump.json
    (cd "$GAME" && SELENE_API_DUMP=/tmp/apidump.json selene generate-roblox-std)
  }
fi
(cd "$GAME" && selene src)

echo "== 2/4 Logik-Tests (lune)"
lune run tools/tests/logic.luau "$GAME"

echo "== 3/4 Eigenschaften prüfen (lune)"
lune run tools/tests/props.luau "$GAME"

echo "== 4/4 Bauen (rojo)"
mkdir -p "$GAME/build"
rojo build "$GAME/default.project.json" -o "$GAME/build/$NAME.rbxlx"
lune run tools/tests/place.luau "$GAME/build/$NAME.rbxlx" | tail -1
echo "Fertig: $GAME/build/$NAME.rbxlx"
