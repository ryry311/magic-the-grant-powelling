#!/usr/bin/env python3
"""Turn a copy-paste of the TCGplayer collection page into collection/data/collection.csv.

Input (collection/data/tcgplayer.txt, or a path given as the only argument) repeats, per row:
    <qty>
    0
    0
    Open Image Preview <name> [(Printing)...] [- [Foil]]    <set>    $<low>    $<market>    $<high>
The two zero lines were zero for every row in the first paste; we check that and drop them.

Each row is matched to one Scryfall printing: /cards/collection in batches of 75 (name + set when the TCGplayer set
name matches a Scryfall set, else name only), then, where the printing tags (Retro Frame, Borderless, Showcase,
Extended Art) or the plain-vs-special treatment don't match, a search of that card's prints in the set. Fuzzy lookup
covers the rest (accents like Lórien; tokens live in Scryfall's "t<set>" sets).

Columns: Quantity, Name, Version ("<set> · <printing> · Foil"), Price, Priced, Scryfall ID, Image, Art.
Price is Scryfall's USD price (TCGplayer market; usd_foil for foils), falling back to the paste's market price;
Priced is the date. The binder refreshes prices by Scryfall ID and edits this file, so re-running this script
replaces page edits. Image and Art are direct cards.scryfall.io URLs, so the page never hits the API per card.
"""
import csv, json, re, sys, time, urllib.error, urllib.parse, urllib.request
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
src = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "collection/data/tcgplayer.txt"
out = ROOT / "collection/data/collection.csv"

lines = [l.strip() for l in src.read_text().splitlines() if l.strip()]
rows, nums = [], []
for line in lines:
    if not line.startswith("Open Image Preview "):
        nums.append(int(line))
        continue
    qty, *extra = nums
    if len(extra) != 2 or any(extra):
        sys.exit(f"unexpected counts {nums} before: {line}")
    nums = []
    name, set_name, _low, market, _high = re.split(r"\s{2,}", line.removeprefix("Open Image Preview "))
    foil = name.endswith(" - [Foil]")
    name = name.removesuffix(" - [Foil]")
    printing = re.findall(r" \(([^)]+)\)", name)
    name = re.sub(r"( \([^)]+\))+$", "", name)
    rows.append({"Quantity": qty, "Name": name, "Version": " · ".join([set_name, *printing, *(["Foil"] if foil else [])]),
                 "Price": market.replace("$", "").replace(",", ""), "Set": set_name, "Printing": printing, "Foil": foil})
if nums:
    sys.exit(f"trailing numbers with no card: {nums}")

_last = [0.0]
def scryfall(path, body=None):
    # Scryfall allows ~2 requests/second on /cards/search, /cards/named and /cards/collection; stay under it.
    time.sleep(max(0, _last[0] + 0.6 - time.monotonic()))
    _last[0] = time.monotonic()
    req = urllib.request.Request(f"https://api.scryfall.com{path}", data=body and json.dumps(body).encode(),
                                 headers={"User-Agent": "mtg-binder/1.0", "Accept": "application/json",
                                          "Content-Type": "application/json"})
    with urllib.request.urlopen(req) as resp:
        return json.load(resp)

set_codes = {s["name"].lower(): s["code"] for s in scryfall("/sets")["data"]}
# TCGplayer set names often differ from Scryfall's ("Commander: Streets of New Capenna" = "New Capenna Commander",
# "Magic 2011 (M11)" = "Magic 2011"): try a cleaned name, then the Scryfall set sharing most words.
SET_ALIASES = {"commander": "commander 2011", "the list reprints": "the list",
               "universes beyond: warhammer 40,000": "warhammer 40,000 commander"}
STOP = {"the", "of", "universes", "beyond", "edition"}
words = lambda n: set(re.findall(r"[a-z0-9]+", n)) - STOP
def set_code(tcg):
    n = tcg.lower()
    n = SET_ALIASES.get(n, n)
    if n in set_codes:
        return set_codes[n]
    n = re.sub(r" \([^)]*\)$", "", n).removeprefix("universes beyond: ")
    if n in set_codes:
        return set_codes[n]
    w, cmd = words(n), "commander" in n
    score = lambda name: len(w & words(name)) / len(w | words(name))
    best = max((name for name in set_codes if ("commander" in name) == cmd and not re.search(r"tokens|art series|minigames", name)), key=score)
    return set_codes[best] if score(best) >= 0.6 else ""
codes = {}
code_of = lambda r: codes.setdefault(r["Set"], set_code(r["Set"]))

def lookup(idents):
    found, missing = {}, []
    for i in range(0, len(idents), 75):
        res = scryfall("/cards/collection", {"identifiers": idents[i:i + 75]})
        missing += res["not_found"]
        for c in res["data"]:
            for n in {c["name"].lower(), c["name"].split(" // ")[0].lower()}:
                found[(n, c["set"])] = found.setdefault((n, None), c)
    return found, missing

found, missing = lookup([{"name": r["Name"], "set": code_of(r)} if code_of(r) else {"name": r["Name"]} for r in rows])
if missing:
    more, _ = lookup([{"name": m["name"]} for m in missing if "set" in m])
    for k, c in more.items():
        found.setdefault(k, c)

TAGS = {  # TCGplayer printing tag -> test on a Scryfall print
    "Retro Frame": lambda c: c.get("frame") == "1997",
    "Borderless": lambda c: c.get("border_color") == "borderless",
    "Showcase": lambda c: "showcase" in c.get("frame_effects", []),
    "Extended Art": lambda c: "extendedart" in c.get("frame_effects", []),
    "Concept Praetor": lambda c: "concept" in c.get("promo_types", []),
}
def special(c):  # a treatment that TCGplayer would name in parentheses
    return c.get("border_color") == "borderless" or {"showcase", "extendedart"} & set(c.get("frame_effects", []))

def fits(c, r):
    tags = [t for t in r["Printing"] if t in TAGS]
    return all(TAGS[t](c) for t in tags) and (tags or not special(c))

for r in rows:
    name, code = r["Name"], code_of(r)
    c = found.get((name.lower(), code)) or found.get((name.lower(), None))
    if c and code and c["set"] == code and not fits(c, r):
        try:
            q = urllib.parse.quote(f'!"{c["name"]}" set:{code}')
            fit = [p for p in scryfall(f"/cards/search?q={q}&unique=prints")["data"] if fits(p, r)]
            c = next((p for p in fit if p["prices"].get("usd_foil" if r["Foil"] else "usd")), fit[0] if fit else c)
        except urllib.error.HTTPError:
            pass
    if not c:  # in the row's set first ("t<set>" for tokens), then any set
        fuzzy = f"fuzzy={urllib.parse.quote(name.removesuffix(' Token'))}"
        for q in ([f"{fuzzy}&set={'t' if name.endswith(' Token') else ''}{code}"] if code else []) + [fuzzy]:
            try:
                c = scryfall(f"/cards/named?{q}")
                break
            except urllib.error.HTTPError:
                pass
    r["Card"] = c

if unmatched := sorted({r["Set"] for r in rows if not code_of(r)}):
    print("sets not on Scryfall (matched by name only):", ", ".join(unmatched))

today = date.today().isoformat()
for r in rows:
    c, foil = r.pop("Card"), r.pop("Foil")
    prices = (c or {}).get("prices", {})
    usd = (prices.get("usd_foil") or prices.get("usd")) if foil else (prices.get("usd") or prices.get("usd_foil"))
    face = c and (c if "image_uris" in c else c["card_faces"][0])
    r.update({"Price": usd or r["Price"], "Priced": today, "Scryfall ID": c["id"] if c else "",
              "Image": face["image_uris"]["normal"] if c else "", "Art": face["image_uris"]["art_crop"] if c else ""})
    del r["Set"], r["Printing"]
no_img = [r["Name"] for r in rows if not r["Image"]]

with out.open("w", newline="") as f:
    w = csv.DictWriter(f, fieldnames=list(rows[0]))
    w.writeheader()
    w.writerows(rows)
cards = sum(r["Quantity"] for r in rows)
print(f"{out.relative_to(ROOT)}: {cards} cards, {len(rows)} unique, {len(rows) - len(no_img)} matched on Scryfall")
if no_img:
    print("not on Scryfall:", ", ".join(no_img))
