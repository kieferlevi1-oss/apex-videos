# 🎣 Reel Thieves

Ein eigenständiges Roblox-Angelspiel mit Basis-Klau-Mechanik. Inspiriert von dem, was 2025/26 auf Roblox
funktioniert (Angel-Minispiele wie in Fisch/Fish It!, Basis + Klauen + Rebirth wie in Steal a Brainrot), aber mit
eigenen Fischen, eigener Karte, eigenen Namen und eigenem Code.

## Spielablauf (Core Loop)

1. **Angeln:** Angel ausrüsten, auf einen Steg gehen, Maustaste halten (Kraft-Balken), loslassen → Köder fliegt.
   Nach dem Biss (`!`, `!!` oder `!!!` je nach Seltenheit) startet das Minispiel: Halten schiebt den grünen Balken
   nach rechts, Loslassen lässt ihn zurückfallen. Bleibt der Fisch im Balken, füllt sich der Fortschritt.
2. **Aquarium:** Gefangene Fische landen in der 🎒 Tasche. Von dort ins Aquarium der eigenen Basis setzen
   → jeder Fisch bringt pro Sekunde 5 % seines Werts. Geld sammelt sich an der grünen Platte und wird durch
   Draufstellen abgeholt. Oder sofort verkaufen.
3. **Klauen:** Bei fremden Basen steht an jedem Aquarium „STEAL“. Der Dieb trägt den Fisch über dem Kopf
   (langsamer) und muss es bis in die eigene Basis schaffen. Berührt ihn der Besitzer, geht der Fisch zurück.
4. **Schützen:** Roter Knopf = Basis 60 s abschließen (Kraftfeld), danach 30 s Abklingzeit → Zeitfenster zum Klauen.
5. **Aufsteigen:** Bessere Ruten (mehr Glück, schnellerer Biss, breiterer Fangbalken), Rebirth (+50 % Geld,
   +1 Aquarium, schaltet Tiefsee-Steg und Abyss frei), Fisch-Index (+2 % Geld pro entdeckter Art).

## Inhalte

| Bereich | Inhalt |
|---|---|
| Fische | 19 Arten in 7 Seltenheiten (Common bis Secret), Gewicht beeinflusst den Wert |
| Mutationen | Golden x2, Diamond x3, Tidal x4 (nur im Event), Rainbow x5 (Farbwechsel) |
| Zonen | Shore (alle Stege), Deep Pier (Rebirth 1, x1,6 Glück), Abyss (Rebirth 3, x2,5 Glück, Secret-Fische) |
| Ruten | 7 Shop-Ruten bis 30 M, dazu TikTok Rod (Code), Friendship Rod (3 Einladungen), Mythic Rod (Gamepass) |
| Events | Alle 15 Min automatisch 5 Min „Lucky Tide“ oder „Golden Hour“ (mehr Glück, Event-Mutation) |
| Ranglisten | Globale Tafeln am Spawn: Top-Verdiener, Rebirths, gefangene Fische; dazu Spielerliste |
| Bindung | Tutorial, tägliche Serie (7 Tage), Spielzeit-Geschenke (5–120 Min), Offline-Einnahmen (50 %, max. 6 h) |
| Sozial | Freunde-Bonus +10 % pro Freund im Server (max. +40 %), Einladungs-Belohnungen über Robloxs Referral-System, Server-Durchsagen bei seltenen Fängen, VIP-Chat-Tag |

## Robux-Angebote (Preise in `src/shared/Config.luau`)

| Art | Angebot | Robux |
|---|---|---|
| Gamepass | 👑 VIP (1,5x Geld, +25 % Glück, Chat-Tag) | 349 |
| Gamepass | 💰 2x Cash | 299 |
| Gamepass | 🤖 Auto Reel (Minispiel spielt sich selbst) | 249 |
| Gamepass | 🍀 Lucky Angler (2x Glück) | 399 |
| Gamepass | 🐠 Big Aquarium (+5 Plätze) | 199 |
| Gamepass | 🎣 Mythic Rod | 499 |
| Produkt | 💵 Cash Pack S / M / L (skaliert mit dem Einkommen) | 49 / 199 / 699 |
| Produkt | 🌟 2x Server Luck, 15 Min für alle (soziales Kaufen) | 199 |
| Produkt | 🧪 3x Luck Potion, 10 Min | 99 |
| Produkt | 🎁 Mystery Bait: nächster Fang Epic+ (Quoten werden im Shop angezeigt) | 149 |

Solange in `src/shared/ProductIds.luau` eine 0 steht, ist das Angebot im Spiel unsichtbar. Die IDs trägt
`tools/roblox_cloud.py produkte` automatisch ein.

**Regeln, die eingehalten werden:** Zufalls-Käufe (Mystery Bait) zeigen ihre Quoten vor dem Kauf, Einladungen
laufen über Robloxs offizielles Referral-System (`GetJoinData().ReferredByPlayerId`), es gibt keine Robux für
Einladungen, Likes oder Favoriten.

## Codes (für TikTok)

| Code | Belohnung |
|---|---|
| `TIKTOK` | TikTok Rod (1,8x Glück, 1,5x Tempo) + $1.000 |
| `RELEASE` | $2.500 + 15 Min 3x Glück |
| `REELTHIEVES` | 1x Mystery Bait |

Neue Codes: in `Config.Codes` eintragen, optional `Expires = os.time({year=2027, month=1, day=31})`, neu bauen,
hochladen. Ein Code pro Video funktioniert gut („Code steht im Video, nur 48 h gültig“).

## Balancing ändern

Alles steht in `src/shared/Config.luau`: Preise, Einkommen, Seltenheiten, Glück, Zonen, Events, Belohnungen.
Nach jeder Änderung `tools/build.sh spiele/reel-thieves` laufen lassen (prüft Logik und Code, baut die Datei).

## Dateien

```
src/shared/   Config, FishLogic (Würfeln, Werte), FishModel (Fisch aus Parts), Format, ProductIds
src/server/   Main, MapBuilder (Karte aus Code), BaseService (Basen, Aquarien, Klauen), FishingService,
              ShopService (Ruten, Tasche, Rebirth), RewardService (Codes, Daily, Playtime, Freunde),
              MonetizationService (Robux), EventService, LeaderboardService, Data (DataStore), State, Remotes
src/client/   Main (HUD, Fenster, Tutorial), Fishing (Auswerfen, Minispiel, Fang-Karte), Ui (Bausteine)
build/        fertige reel-thieves.rbxlx
```

Die Karte wird beim Serverstart aus Code gebaut. In Studio ist die Welt deshalb erst nach „Play“ sichtbar.
