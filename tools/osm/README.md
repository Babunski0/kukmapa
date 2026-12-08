# OpenStreetMap izvod za privremenu mapu

`kuk_osm.json` je izvod iz OpenStreetMap API-ja (`/api/0.6/map.json`) za okolinu gornje stanice
žičare na Kuku, preuzet 2026-12-05:

```
https://api.openstreetmap.org/api/0.6/map.json?bbox=18.7845,42.3865,18.8015,42.3985
```

Podaci: © OpenStreetMap contributors, licenca ODbL 1.0 (https://www.openstreetmap.org/copyright).
Aplikacija prikazuje „© OpenStreetMap contributors" na mapi (polje `attribution` u
`assets/map/map_meta.json`); to mora ostati dok se koristi mapa izvedena iz ovih podataka.

Osvježavanje (npr. kad neko na OSM-u ucrta nove sadržaje):

1. Ponovo preuzmi isti URL u `kuk_osm.json` (jedan zahtjev; OSM API nije za masovno preuzimanje).
2. `dart run tools/make_osm_map.dart`
3. `dart run tools/make_tiles.dart build/osm_map.png --attribution "© OpenStreetMap contributors" --start 1300,2650,900`

Kad stigne prava ilustracija, ovaj folder i `make_osm_map.dart` više nisu potrebni.
