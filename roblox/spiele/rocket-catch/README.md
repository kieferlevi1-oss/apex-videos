# 🚀 Launch a Rocket, Catch Aliens (Rocket Catch)

Eigenes Roblox-Spiel im „Verb + Sammeln“-Stil (Meta 2026): Rakete starten → im Flug Aliens mit dem Fangstrahl
einsammeln → Aliens in die Gehege der eigenen Raumstation → sie bringen Geld pro Sekunde → Rakete verbessern,
höher fliegen, seltenere Aliens. Dazu Klauen bei anderen Stationen. Code-Basis: Reel Thieves (Station, Klauen,
Codes, Ranglisten, Events, Belohnungen), alles andere neu. Alle Modelle aus einfachen Teilen, keine fremden Assets.

Stand: **v0.1.0** (19.12.2026, Vormittag) – Code komplett, in Studio noch nicht getestet.

## Spielablauf

1. **Start:** Man erscheint in der eigenen Station direkt neben der Rakete. Professor Zorp sagt „Jump in your
   rocket!“, der LAUNCH-Knopf wackelt. Nach wenigen Sekunden ist man in der Luft.
2. **Flug (30–120 s):** Rakete steigt automatisch, man lenkt links/rechts/vor/zurück (Tastatur WASD, Controller-
   Stick, Handy-Stick). Aliens in Strahl-Reichweite werden eingefangen. Ab **Epic** kommt ein Timing-Minispiel
   (Nadel im grünen Feld stoppen, Zeitlupe). Hindernisse (Vögel, Blitze) kosten Treibstoff mit Comic-„BOOM!“,
   Boost-Ringe geben Tempo + etwas Treibstoff. Treibstoff leer oder Spitze erreicht → Fallschirm, Zusammenfassung.
3. **Erster Flug:** Ganz unten wartet garantiert ein **Rare**-Alien genau vor der Rakete.
4. **Station:** Aliens landen zuerst in freien Gehegen, sonst im Frachtraum (Cargo). Gehege bringen 5 % des Werts
   pro Sekunde; Geld an der grünen Platte abholen. **Neue Gehege baut man IN der Station:** Das nächste Gehege
   leuchtet grün mit Preis – drauflaufen = bauen (Tycoon-Stil). 4 zum Start, 14 baubar, +6 mit Gamepass.
5. **Klauen:** An fremden Gehegen „STEAL“ halten, Alien zur eigenen Station tragen. Besitzer bekommt einen
   großen Alarm und kann den Dieb mit dem **Stun Blaster** (Werkzeug) zappen → Alien fliegt zurück.
   Schutz: Schild-Knopf (60 s), neue Spieler 5 Min Schild (bis 15 Min Spielzeit). Man kann auch während des
   eigenen Flugs beklaut werden – darum lohnt sich der Schild vor dem Start.
6. **Fortschritt:** Werkbank (Triebwerk, Tank, Strahl, Hülle, Lenkung), Hangar (Raketen = Aussehen + kleine
   Boosts bis 10 %), Atlas (+2 % Geld pro Art), Auszeichnungen, Rebirth (Geld + Glück, Bauteile beginnen neu).

## Inhalte

| Bereich | Inhalt |
|---|---|
| Zonen | Cloud Kingdom (0–1.200), Stormy Stratosphere (1.200–2.600); Orbit, Mond, Mars, Schwarzes Loch vorbereitet (Enabled = false) |
| Aliens | 24 (12 je Zone) in 15 Formen + TOM (eigene Seltenheit, Schwarzes Loch, kommt mit Update) |
| Seltenheiten | Common, Uncommon, Rare, Epic, Legendary, Mythic, Cosmic, TOM |
| Größen | Mini x0,5 · Normal · Big x2 · Huge x5 · Giant x10 · Titan x20 (0,1 %) |
| Mutationen | Gold x2, Diamond x3, Frost x3,5 (Event), Firework x4 (Silvester), Rainbow x5, Galaxy x8, Shadow x10 (Schwarzes Loch) |
| Events | alle 20–30 Min zufällig 5 Min: Meteor Shower (2x Geld), Cosmic Storm, Golden Sky (alle Wolken-Aliens Gold), Lucky Launch (2x Glück), TOM Sighting (selten) |
| Saison | Silvester 31.12.–4.1.: Firework-Mutation |
| Codes | LAUNCH, TIKTOK (TikTok Rocket), ZORP, SPACECREW (geheimer Follower-Code) |
| Ranglisten | Highest Flight, Richest Station, Master Thief, Most Aliens Caught |
| Belohnungen | Login-Serie 7 Tage, Spielzeit-Geschenke, Alien-Kapseln (nur Spielgeld/Codes, nie Robux), Einladungen (Crew Rocket ab 3) |

## Robux-Angebote (IDs in `src/shared/ProductIds.luau`, 0 = versteckt)

Jedes Angebot erscheint dort, wo es passt (Feld `Where` in Config), plus im kleinen Store.

| Angebot | Preis | Ort |
|---|---|---|
| VIP | 349 | VIP-Lounge in der Lobby |
| 2x Cash | 299 | nach einer Landung mit Fang |
| 2x Luck | 399 | wenn ein seltenes Alien entwischt |
| Auto Catch | 249 | Werkbank |
| Turbo Engine | 299 | Werkbank |
| Extra Pens (+6) | 199 | leuchtendes Gold-Gehege in der Station, wenn alle 14 gebaut sind |
| Pro Thief | 199 | – (Store) |
| Rocket Garage (3 Raketen) | 349 | Hangar |
| Cosmic Rocket | 999 | Hangar |
| Mini Luck Potion / Luck Potion | 25 / 99 | wenn ein seltenes Alien entwischt |
| Fuel Refill | 49 | Zapfsäule in der Station, nach Flug ohne Fang |
| Server Luck | 199 | Stand in der Lobby |
| Cash Pack S/M/L | 49 / 199 / 699 | nach einer Landung |
| Instant Shield / Revenge Rocket | 79 / 49 | beim Klau-Alarm |
| Space Cadet Pack (Starter) | 49 | 24 h nach dem ersten Flug, festes Rare-Alien (kein Zufall) |

## Technik

- `src/shared/Config.luau` – **alle** Zahlen und Inhalte (eine Datei fürs Balancing).
- `src/shared/AlienLogic.luau` – reine Logik (Würfeln, Größen, Flugplan, Flugwerte, Gehege, Auszeichnungen), mit Lune getestet.
- `src/server/FlightService.luau` – Server würfelt beim Start alle Aliens des Flugs vorab und prüft jeden Fang
  (Höhe in der Zeit erreichbar? schon gefangen? Minispiel geschafft?). Hindernisse/Ringe sind nur Client-Optik.
- `src/server/MapBuilder.luau` – baut die Welt beim Start aus Code (8 Stationen, Startbahn, Lobby mit Zorp).
- `src/client/Flight.luau` – Flug, Kamera, Steuerung, Minispiel; `Zorp.luau` – Sprechblasen-Einstieg.
- Tests: `tests/logic.luau` (über `tools/tests/logic.luau`), Build: `tools/build.sh spiele/rocket-catch`.
- DataStore `RocketCatch_v1`, Servergröße 8.
