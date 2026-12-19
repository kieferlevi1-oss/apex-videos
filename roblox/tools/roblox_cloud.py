#!/usr/bin/env python3
"""
Roblox Open Cloud: Gamepasses/Developer Products anlegen und das Spiel hochladen.

Einmalig nötig (macht der Mensch):
  1. Spiel einmal in Roblox Studio veröffentlichen (File > Publish to Roblox).
  2. Unter https://create.roblox.com/dashboard/credentials einen API-Key anlegen mit:
       - game-pass:write, developer-product:write   (für "produkte")
       - universe-places:write, universe:publish     (für "hochladen")
     Zugriff nur auf dieses eine Spiel geben.
  3. Universe-ID und Place-ID aus dem Creator Hub in <spielordner>/roblox.json eintragen.

Benutzung (API-Key nur als Umgebungsvariable, nie in Dateien oder Git!):
  export ROBLOX_API_KEY=...
  python3 tools/roblox_cloud.py produkte   spiele/reel-thieves
  python3 tools/roblox_cloud.py hochladen  spiele/reel-thieves build/reel-thieves.rbxlx

"produkte" legt nur fehlende Angebote an (ID = 0) und schreibt die IDs nach
src/shared/ProductIds.luau. Danach neu bauen (tools/build.sh) und hochladen.
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid

API = "https://apis.roblox.com"


def fail(msg: str) -> None:
    print("FEHLER:", msg)
    sys.exit(1)


def api_key() -> str:
    key = os.environ.get("ROBLOX_API_KEY", "").strip()
    if not key:
        fail("Umgebungsvariable ROBLOX_API_KEY fehlt.")
    return key


def load_ids(game_dir: str) -> dict:
    path = os.path.join(game_dir, "roblox.json")
    if not os.path.exists(path):
        fail(f"{path} fehlt. Inhalt: {{\"universeId\": 123, \"placeId\": 456}}")
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
    if not data.get("universeId") or not data.get("placeId"):
        fail("universeId und placeId in roblox.json eintragen.")
    return data


def multipart(fields: dict, files: dict | None = None) -> tuple[bytes, str]:
    boundary = "----rt" + uuid.uuid4().hex
    out = bytearray()
    for name, value in fields.items():
        out += f"--{boundary}\r\n".encode()
        out += f'Content-Disposition: form-data; name="{name}"\r\n\r\n'.encode()
        out += str(value).encode("utf-8") + b"\r\n"
    for name, (filename, content, ctype) in (files or {}).items():
        out += f"--{boundary}\r\n".encode()
        out += f'Content-Disposition: form-data; name="{name}"; filename="{filename}"\r\n'.encode()
        out += f"Content-Type: {ctype}\r\n\r\n".encode()
        out += content + b"\r\n"
    out += f"--{boundary}--\r\n".encode()
    return bytes(out), f"multipart/form-data; boundary={boundary}"


def request(method: str, url: str, body: bytes, ctype: str, fatal: bool = True) -> dict:
    req = urllib.request.Request(url, data=body, method=method)
    req.add_header("x-api-key", api_key())
    req.add_header("Content-Type", ctype)
    for attempt in range(4):
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                text = resp.read().decode("utf-8") or "{}"
                return json.loads(text)
        except urllib.error.HTTPError as e:
            detail = e.read().decode("utf-8", "replace")
            if e.code == 429 and attempt < 3:
                time.sleep(2 * (attempt + 1))
                continue
            if not fatal:
                print(f"Hinweis: {method} {url} -> HTTP {e.code}: {detail[:200]}")
                return {"_error": e.code}
            fail(f"{method} {url} -> HTTP {e.code}: {detail}")
    return {}


# --- Config.luau lesen -------------------------------------------------------
ENTRY = re.compile(
    r'\{\s*Key\s*=\s*"(?P<key>\w+)",\s*Name\s*=\s*"(?P<name>[^"]+)",\s*'
    r'Description\s*=\s*"(?P<desc>[^"]*)",\s*Price\s*=\s*(?P<price>\d+)'
)


def read_offers(game_dir: str) -> tuple[list, list]:
    with open(os.path.join(game_dir, "src/shared/Config.luau"), encoding="utf-8") as f:
        src = f.read()

    def block(name: str) -> str:
        m = re.search(r"Config\." + name + r"\s*=\s*\{(.*?)\n\}", src, re.S)
        if not m:
            fail(f"Config.{name} nicht gefunden")
        return m.group(1)

    passes = [m.groupdict() for m in ENTRY.finditer(block("GamePasses"))]
    products = [m.groupdict() for m in ENTRY.finditer(block("DevProducts"))]
    return passes, products


def read_product_ids(game_dir: str) -> dict:
    with open(os.path.join(game_dir, "src/shared/ProductIds.luau"), encoding="utf-8") as f:
        src = f.read()
    ids = {"GamePasses": {}, "DevProducts": {}}
    for section in ids:
        m = re.search(section + r"\s*=\s*\{(.*?)\}", src, re.S)
        if m:
            for k, v in re.findall(r"(\w+)\s*=\s*(\d+)", m.group(1)):
                ids[section][k] = int(v)
    return ids


def write_product_ids(game_dir: str, ids: dict) -> None:
    lines = [
        "--!strict",
        "-- Wird von tools/roblox_cloud.py automatisch geschrieben.",
        "-- 0 = noch nicht angelegt (Knopf im Spiel bleibt versteckt).",
        "return {",
    ]
    for section in ("GamePasses", "DevProducts"):
        lines.append(f"\t{section} = {{")
        for k, v in ids[section].items():
            lines.append(f"\t\t{k} = {v},")
        lines.append("\t},")
    lines.append("}")
    with open(os.path.join(game_dir, "src/shared/ProductIds.luau"), "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")


def cmd_produkte(game_dir: str) -> None:
    universe = load_ids(game_dir)["universeId"]
    passes, products = read_offers(game_dir)
    ids = read_product_ids(game_dir)
    for p in passes:
        if ids["GamePasses"].get(p["key"], 0) > 0:
            print(f"Gamepass {p['name']}: schon vorhanden ({ids['GamePasses'][p['key']]})")
            continue
        body, ctype = multipart({
            "name": p["name"],
            "description": p["desc"],
            "isForSale": "true",
            "price": p["price"],
        })
        res = request("POST", f"{API}/game-passes/v1/universes/{universe}/game-passes", body, ctype)
        ids["GamePasses"][p["key"]] = int(res["gamePassId"])
        print(f"Gamepass {p['name']} angelegt: {res['gamePassId']} ({p['price']} Robux)")
        time.sleep(0.4)
    for p in products:
        if ids["DevProducts"].get(p["key"], 0) > 0:
            print(f"Produkt {p['name']}: schon vorhanden ({ids['DevProducts'][p['key']]})")
            continue
        body, ctype = multipart({
            "name": p["name"],
            "description": p["desc"],
            "isForSale": "true",
            "price": p["price"],
        })
        res = request("POST", f"{API}/developer-products/v2/universes/{universe}/developer-products", body, ctype)
        ids["DevProducts"][p["key"]] = int(res["productId"])
        print(f"Produkt {p['name']} angelegt: {res['productId']} ({p['price']} Robux)")
        time.sleep(0.4)
    write_product_ids(game_dir, ids)
    print("ProductIds.luau aktualisiert. Jetzt neu bauen und hochladen.")


def cmd_hochladen(game_dir: str, place_file: str) -> None:
    place = load_ids(game_dir)["placeId"]
    with open(place_file, "rb") as f:
        content = f.read()
    ctype_file = "application/xml" if place_file.endswith(".rbxlx") else "application/octet-stream"
    body, ctype = multipart(
        {"request": json.dumps({"assetId": int(place), "assetType": "Place", "published": True})},
        {"fileContent": (os.path.basename(place_file), content, ctype_file)},
    )
    res = request("PATCH", f"{API}/assets/v1/assets/{place}", body, ctype, fatal=False)
    if "_error" in res:
        # Älterer, weiterhin dokumentierter Weg der Place-Publishing-API
        universe = load_ids(game_dir)["universeId"]
        print("Versuche den klassischen Endpunkt …")
        res = request(
            "POST",
            f"{API}/universes/v1/{universe}/places/{place}/versions?versionType=Published",
            content,
            "application/xml" if place_file.endswith(".rbxlx") else "application/octet-stream",
        )
    print("Hochgeladen und veröffentlicht:", json.dumps(res)[:300])


def main() -> None:
    if len(sys.argv) < 3:
        print(__doc__)
        sys.exit(1)
    cmd, game_dir = sys.argv[1], sys.argv[2]
    if cmd == "produkte":
        cmd_produkte(game_dir)
    elif cmd == "hochladen":
        if len(sys.argv) < 4:
            fail("Pfad zur .rbxlx fehlt")
        cmd_hochladen(game_dir, sys.argv[3])
    else:
        fail(f"Unbekannter Befehl {cmd}")


if __name__ == "__main__":
    main()
