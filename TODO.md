# TODO

- [ ] Family cards: ability-word abilities (*Cook* — …, *Code* — …, *Read* — …) per person from profession + personality (2026-12-09; types done)
- [ ] Automate TCGplayer collection scraping → `collection/data/collection.csv` (2026-11-29: today paste into `collection/data/tcgplayer.txt`, run `scripts/ingest_tcgplayer.py`; it re-matches printings/prices on Scryfall)
- [ ] Decide source of truth vs page edits (2026-11-29): re-running the ingest wipes collection edits made in the binder; `scripts/update_cube.sh` wipes cube-editor edits
- [ ] Printing picker when adding a card in the cube / collection editors (2026-11-29: adds take Scryfall's default printing, e.g. Lightning Bolt → Marvel promo)
- [ ] Fill in format + decklist for the 13 decks in the binder
