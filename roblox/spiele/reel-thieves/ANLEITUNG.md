# Reel Thieves veröffentlichen – Schritt für Schritt

Du brauchst: einen PC/Mac mit **Roblox Studio** (kostenlos, https://create.roblox.com) und deinen Roblox-Account.
Dauer beim ersten Mal: ca. 15 Minuten. Danach kann Claude Updates selbst hochladen (Teil B).

## Teil A – Einmalig veröffentlichen (nur du kannst das)

1. **Datei öffnen:** `reel-thieves.rbxlx` (liegt auf deinem Desktop im Ordner `roblox/` und im Repo unter
   `roblox/spiele/reel-thieves/build/`) per Doppelklick in Roblox Studio öffnen.
2. **Kurz testen:** Oben auf **▶ Play** klicken. Die Welt wird beim Start gebaut (im Editor ist sie leer, das ist
   normal). Angel unten in der Leiste auswählen (Taste 1), auf einen Steg laufen, Maustaste halten und loslassen.
   Mit **■ Stop** beenden.
3. **Veröffentlichen:** **File → Publish to Roblox** → „Create new experience“
   - Name: `Reel Thieves 🎣 [STEAL FISH]`
   - Genre: *Simulation* (oder *Adventure*)
   - Geräte: alle anhaken → **Create**.
4. **Einstellungen:** **Home → Game Settings**
   - *Security*: „Enable Studio Access to API Services“ **an** (damit Speichern auch in Studio-Tests geht).
   - *Places → Server Size*: **8** (die Karte hat 8 Basen). → **Save**.
5. **Öffentlich machen:** Im Creator Hub (https://create.roblox.com/dashboard/creations) dein Spiel öffnen
   - **Experience Questionnaire** ausfüllen (Pflicht für öffentliche Spiele; ehrlich: Comic-Gewalt nein, Klauen = mildes Spielelement).
   - **Basic Settings → Description**: Text aus `beschreibung.txt` einfügen.
   - **Icon + Thumbnails** hochladen (Screenshots aus dem Play-Test genügen für den Anfang).
   - Oben **Privacy → Public** → Speichern.
6. **Mir zwei Zahlen schicken:** die **Universe-ID** (Creator Hub → Spiel → Zahl in der Adresszeile oder
   „Copy Universe ID“) und die **Place-ID** (Startplatz → „Copy Place ID“).

Ab jetzt ist das Spiel spielbar. Robux-Angebote sind noch versteckt, bis Teil B oder C erledigt ist.

## Teil B – Robux-Angebote und Updates automatisch (empfohlen)

1. https://create.roblox.com/dashboard/credentials → **Create API Key**
   - Name: `reel-thieves-pipeline`
   - **Access Permissions** → *Add API System*:
     - `game-passes` → write, `developer-products` → write
     - `universe-places` → write, `universe` → publish (für Hochladen)
     - jeweils nur **dieses eine Spiel** auswählen
   - *Accepted IP Addresses*: `0.0.0.0/0` (oder leer lassen, wenn erlaubt) → **Save & Generate Key** → Key kopieren.
2. Den Key **nicht in den Chat schreiben**. Stattdessen in der Claude-Umgebung als Secret `ROBLOX_API_KEY`
   speichern (Claude zeigt dir dafür den Einstellungs-Link), oder auf deinem Mac im Terminal:
   ```bash
   export ROBLOX_API_KEY='…'
   python3 roblox/tools/roblox_cloud.py produkte  roblox/spiele/reel-thieves
   ```
3. Danach legt `roblox_cloud.py produkte` alle 6 Gamepasses und 6 Produkte an, trägt die IDs ein, und
   `roblox_cloud.py hochladen` veröffentlicht neue Versionen ohne Studio.

## Teil C – Robux-Angebote von Hand (falls du keinen API-Key willst)

Creator Hub → Spiel → **Monetization → Passes** bzw. **Developer Products** → je Angebot „Create“ mit Name und
Preis aus der Tabelle in `README.md`. Die Zahlen-IDs schickst du mir, ich baue sie ein.

## Checkliste vor TikTok

- [ ] Spiel öffentlich, Icon und 3 Thumbnails gesetzt
- [ ] Code `TIKTOK` im Video zeigen (gibt die TikTok Rod)
- [ ] Optional: Referral-Banner im Creator Hub (**Engagement → Referral Rewards**) mit „Invite friends → $5K + Mystery Bait“ (geht ab 1 Tag nach Veröffentlichung)
