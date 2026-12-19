# Rocket Catch in Studio testen und veröffentlichen

**Wichtig:** Der erste Release braucht Goats Okay (Ziel 22./23.12.). Bis dahin bleibt das Spiel privat.

## 1. Testen (Mac, Roblox Studio)

1. `rocket-catch.rbxlx` öffnen (Projektdateien `rocket-catch/` oder Repo `roblox/spiele/rocket-catch/build/`).
2. **▶ Play**: Die Welt wird beim Start gebaut (im Editor leer, das ist normal).
3. Prüfen: Spawn neben der Rakete → Zorp-Sprechblase → LAUNCH (Knopf, Taste Q, Controller Y, oder Prompt an der Rampe)
   → erster Fang ist ein Rare → Landung → Gehege bauen (grünes Feld betreten) → Werkbank/Hangar an der Station.
4. Controller: Steuerkreuz öffnet Fenster (links Cargo, oben Werkbank, rechts Rewards, unten Atlas), B schließt, Y startet.
5. Klauen testen: **Test → Clients and Servers → 2 Spieler**.

## 2. Neues Spiel anlegen (privat)

**File → Publish to Roblox → Create new experience**, Name `Launch a Rocket, Catch Aliens 🚀`, Genre Simulation,
alle Geräte. Danach **Game Settings**: Security „API Services“ an, Server Size **8**, Sprache Englisch + automatische
Übersetzung. Universe- und Place-ID an Claude geben.

## 3. Robux-Angebote

Per Studio-MCP oder Creator Hub anlegen (Namen und Preise siehe `README.md`), IDs in `src/shared/ProductIds.luau`
eintragen, neu bauen. Angebote mit ID 0 bleiben unsichtbar.

## 4. Vor dem Release

- [ ] Fragebogen ausfüllen: Comic-Explosionen (mild), keine Waffen-Gewalt, Klauen = Spielelement
- [ ] Beschreibung aus `beschreibung.txt`, Icon + Thumbnails
- [ ] Goats Freigabe
