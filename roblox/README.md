# Roblox-Pipeline

Spiele werden komplett als Text erzeugt (Luau-Code + Rojo-Projekt) und automatisch zu einer fertigen
Roblox-Datei (`.rbxlx`) gebaut. Ablauf und Regeln stehen im Skill [`SKILL.md`](SKILL.md) (`/roblox`).

| Ordner | Inhalt |
|---|---|
| `spiele/reel-thieves/` | Erstes Spiel: Angeln + Fische klauen. Fertige Datei in `build/`, Anleitung in `ANLEITUNG.md` |
| `tools/setup.sh` | Installiert rojo, selene, lune |
| `tools/build.sh <spiel>` | Linter, Logik-Tests, API-Check, Build → `build/<spiel>.rbxlx` |
| `tools/roblox_cloud.py` | Gamepasses/Produkte anlegen und Spiel hochladen (Roblox Open Cloud, API-Key nötig) |
| `tools/tests/` | Lune-Tests (Logik, Roblox-Eigenschaften, Place-Datei) |

## Für den Kollegen (eigenes Claude-Abo)

1. Den Inhalt von `SKILL.md` in deinem Claude als Skill speichern (claude.ai → Einstellungen → Skills, oder
   Claude bitten: „Speichere diese SKILL.md als Skill“).
2. Claude Zugriff auf dieses Repo geben (GitHub verbinden).
3. Dann einfach schreiben: „/roblox neues Spiel“ oder „/roblox neuer TikTok-Code für Reel Thieves“.
