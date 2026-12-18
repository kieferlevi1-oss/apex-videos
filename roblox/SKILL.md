---
name: roblox-spiel
description: Use when the user types /roblox or asks to create, improve, update or publish a Roblox game (new game, new codes, balancing, Robux offers): concept, Luau code, checks, .rbxlx file, publishing.
---

# /roblox – Roblox-Spiel von der Idee bis zur fertigen Datei

Für Goat (18, Schüler, Deutsch, will möglichst nichts selbst machen) und seinen Kollegen. Antworten auf Deutsch,
ausführlich aber fachlich. Spieltexte im Spiel auf Englisch (größte Reichweite).
Repo: `kieferlevi1-oss/apex-videos`, Ordner `roblox/` (Branch `main`, sonst den aktuellen Arbeits-Branch).
Vorlage und erstes Spiel: `roblox/spiele/reel-thieves/` (Angelspiel + Basis-Klauen). Zuerst lesen:
`roblox/README.md`, die Projekt-Erinnerung zu Roblox (falls vorhanden) und das README des Spiels, das geändert wird.

## Grundregeln
1. **Original bauen:** Genre-Mechaniken übernehmen ist ok (Angeln, Basis, Klauen, Rebirth, Index), aber keine
   Namen, Figuren, Karten, Grafiken oder Musik eines bestehenden Spiels nachbauen.
2. **Alles aus Code:** Karte wird beim Serverstart von `MapBuilder.luau` gebaut, Modelle aus Parts
   (`FishModel.luau` als Muster). Keine Asset-IDs raten; Icons als Emoji. Nur geprüfte IDs verwenden.
3. **Server entscheidet:** Würfeln, Geld, Käufe nur auf dem Server; Client spielt nur Animation/Minispiel.
4. **Eine Datei fürs Balancing:** `src/shared/Config.luau`. Robux-IDs nur in `ProductIds.luau` (0 = versteckt).
5. **Roblox-Regeln:** Quoten bei bezahlten Zufalls-Käufen anzeigen; Einladungs-Belohnung nur über
   `GetJoinData().ReferredByPlayerId`; keine Belohnung für Likes/Favoriten; nichts Irreführendes im Shop.
6. **Neue DataStore-Namen** pro Spiel (`Config.DataStoreName`), sonst überschreiben sich Spielstände.

## Schritte
1. **Werkzeuge:** Repo klonen, `roblox/tools/setup.sh` (installiert rojo, selene, lune per cargo, 5–10 Min).
   Hinter dem TLS-Proxy der Cloud lädt `selene generate-roblox-std` nicht: dann den API-Dump mit curl holen
   (siehe `tools/build.sh`) und selene aus dem Quellcode mit gepatchtem Download bauen
   (`src/roblox/generate_std.rs`: Datei aus `SELENE_API_DUMP` lesen statt ureq).
2. **Konzept (bei neuem Spiel):** Kurze Websuche: aktuelle Top-Spiele und Genres (z. B. bloxodes.com Monatsbericht),
   2–3 erfolgreiche Spiele des Genres auf Mechaniken prüfen. Dann im Spiel-README festhalten: Core Loop
   (≤ 30 s bis zur ersten Belohnung), Fortschritt (Ausrüstung, Rebirth, Zonen), Sozial-Mechanik (Klauen,
   Freunde-Bonus, Server-Durchsagen), Bindung (Tutorial, Daily, Playtime, Offline-Einnahmen, Events alle 15 Min,
   Index, Ranglisten), Robux (6 Gamepasses + 6 Produkte inkl. Server-Luck), Codes für TikTok.
   Nur wenn das Genre unklar ist, Goat per Entscheidungskarte fragen; sonst selbst wählen und begründen.
3. **Gerüst:** `cp -r roblox/spiele/reel-thieves roblox/spiele/<slug>`, `build/`, `roblox.yml` löschen,
   in `default.project.json` den Namen ändern, `ProductIds.luau` auf 0 setzen.
   Wiederverwendbar ohne Änderung: `Data`, `State`, `Remotes`, `Ui`, `RewardService`, `MonetizationService`,
   `EventService`, `LeaderboardService`, `Format`. Spielspezifisch neu: `Config`, `MapBuilder`, die Kern-Mechanik
   (bei Reel Thieves `FishingService`, `FishLogic`, `FishModel`, `Fishing.luau`) und `BaseService`, falls es keine
   Basen gibt. Felder in `Data.Profile` passend anpassen.
4. **Code schreiben:** Luau mit `--!strict`, Kommentare auf Deutsch. Reine Logik (Würfeln, Werte, Kosten) in ein
   Shared-Modul ohne Instanzen, damit Lune sie testen kann. In `tools/tests/logic.luau` Tests für das neue Spiel
   ergänzen (Wahrscheinlichkeiten, Preise, Konfig-Verweise).
5. **Prüfen:** `roblox/tools/build.sh roblox/spiele/<slug>` → selene (0 Fehler), Logik-Tests, Eigenschaften-Check
   gegen die Roblox-API, Rojo-Build, Place-Check. Höchstens 3 Korrekturrunden, sonst Problem melden.
   Was ohne Roblox nicht prüfbar ist (Physik, Aussehen, Gefühl), in der Abschlussnachricht als Testpunkte nennen.
6. **Ablage:** `ANLEITUNG.md` (Veröffentlichen, Muster: reel-thieves), `beschreibung.txt` (Roblox-Seite, Englisch),
   README. Auf einem neuen `claude/`-Branch committen, pushen, PR öffnen. Die `.rbxlx` zusätzlich nach
   `/mnt/project-files/roblox/<slug>/` legen und, wenn der Mac verbunden ist, mit `device_commit_files` nach
   `~/Desktop/roblox/<slug>/` (vorher mit `device_list_dir` prüfen, nichts überschreiben ohne Nachfrage).
7. **Veröffentlichen:** Nur Goat kann das erste Veröffentlichen in Studio (ANLEITUNG Teil A). Danach, wenn das
   Secret `ROBLOX_API_KEY` gesetzt ist und `spiele/<slug>/roblox.json` Universe- und Place-ID enthält:
   `python3 roblox/tools/roblox_cloud.py produkte <spiel>` (legt fehlende Gamepasses/Produkte an, schreibt IDs),
   neu bauen, `python3 roblox/tools/roblox_cloud.py hochladen <spiel> <rbxlx>`. Vor jedem Hochladen auf das Live-Spiel
   kurz Goats OK einholen, außer er hat Auto-Updates ausdrücklich erlaubt. Den API-Key nie ausgeben oder committen.
8. **Updates und TikTok-Codes:** Neuer Code = Eintrag in `Config.Codes` (optional `Expires`), bauen, hochladen,
   Code-Text für das Video mitliefern. Balancing nur in `Config.luau`.
9. **Abschluss:** Kurze Nachricht auf Deutsch: was gebaut/geändert wurde, Link zum PR, Datei auf dem Mac,
   was Goat jetzt tun muss (höchstens 3 Schritte, mit Link zur ANLEITUNG), Testpunkte in Studio.
