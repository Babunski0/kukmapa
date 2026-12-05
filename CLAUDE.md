# Lovćen Mapa – kontekst projekta za Claude Code

## Šta pravimo
Mobilna aplikacija (Flutter, Android + iOS) koja prikazuje **gornju stanicu žičare Kotor–Lovćen (Kuk, ~1.348 m)**
kao ilustrovanu izometrijsku mapu "kao u igrici". Korisnik vidi sve sadržaje na platou (bob staza, restorani,
barovi, bazar, igralište, amfiteatar, staze, vidikovci, bike/e-bike, pump track, muzej, transfer stanica...)
i, kad uključi lokaciju, vidi svoj avatar kako se kreće po mapi.

**Van opsega (NE raditi):** donja stanica Dub, vožnja gondolom, AR, kupovina karata, backend, nalozi korisnika.
Vožnja gondolom je posebna aplikacija.

Cilj prve verzije: **MVP demo** za prezentaciju operateru žičare (prije sezone 2027).

## Stack (fiksno, ne mijenjati bez pitanja)
- Flutter stable, Dart 3, null-safety. Prvo Android, iOS mora da se builda.
- Mapa: `flutter_map` sa `CrsSimple` (ne-geografska mapa) + `AssetTileProvider`. Pločice se generišu iz
  jedne velike ilustracije Dart skriptom `tools/make_tiles.dart` (paket `image`), u istom XYZ rasporedu kao
  `gdal2tiles --xyz -p raster`.
- Alati u `tools/` su **isključivo Dart CLI skripte** (`dart run tools/<ime>.dart`), paket `image` kao
  dev_dependency. **Bez Pythona, GDAL-a, Pillowa i bilo kakvih native biblioteka** – Windows Smart App Control
  na razvojnom računaru blokira njihove DLL-ove.
- Lokacija: `geolocator`.
- State: `flutter_riverpod`. Navigacija: `go_router`.
- Modeli: `json_serializable` (+ `build_runner`). Bez freezed osim ako zatražim.
- Lokalizacija: `flutter_localizations` + gen-l10n (`.arb`), jezici: `sr` (latinica) i `en`.
- Testovi: `flutter_test`, `mocktail`.
- Svi podaci su lokalni JSON/GeoJSON u `assets/` (aplikacija radi potpuno offline).

## Struktura
```
lib/
  main.dart
  app/                 # MaterialApp, router, tema, l10n setup
  core/
    geo/               # georeferenciranje: GPS (lat/lon) -> piksel ilustracije -> CrsSimple LatLng
    location/          # LocationSource apstrakcija + implementacije (GPS, simulacija GPX, ručno)
    utils/
  features/
    map/               # MapScreen, slojevi: pločice, POI markeri, staze, avatar, krug nesigurnosti
    poi/               # modeli, repo (čita assets/data/pois.json), kartica detalja, filteri
    debug/             # debug panel (samo u debug buildu)
  l10n/
assets/
  map/tiles/{z}/{x}/{y}.png
  map/map_meta.json        # širina/visina ilustracije u px, maxZoom, tile size
  data/pois.json
  data/paths.geojson       # staze kao LineString u WGS84
  data/area.geojson        # poligon platoa Kuk (za "jesi li na Kuku")
  data/control_points.json # parovi {lat, lon, px, py} za georeferenciranje
  data/sim_routes/*.gpx    # snimljene/izmišljene rute za testiranje kod kuće
tools/                     # Dart CLI skripte (make_placeholder_map, make_tiles, check_control_points)
docs/                      # IMPLEMENTATION_PLAN.md, DATA_FORMAT.md
```

## Ključna logika
1. **Georeferenciranje:** iz `control_points.json` (min 3, preporuka 5–6) metodom najmanjih kvadrata izračunaj
   afinu transformaciju (lat, lon) -> (px, py). Prije fitovanja pretvori lat/lon u lokalne metre (ENU oko
   centroida) radi numeričke stabilnosti. Prijavi RMSE u pikselima (debug panel + test). Interfejs napravi tako
   da se kasnije doda homografija.
2. **Piksel -> CrsSimple:** jedan helper koji radi isto što i Leaflet `RasterCoords` (piksel na maxZoom ->
   LatLng preko `crs.pointToLatLng`). Bez dodatnog paketa, sopstvena mala klasa sa testovima.
3. **LocationSource:** `Stream<UserFix>` (lat, lon, accuracy, speed, heading, timestamp). Implementacije:
   `GeolocatorSource`, `GpxReplaySource` (brzina reprodukcije podesiva), `ManualTapSource` (tap na mapu).
   Izbor izvora u debug panelu. Ovo je bitno jer razvoj ide kad je žičara zatvorena.
4. **Snap na staze:** ako je fix bliže od 20 m najbližem segmentu iz `paths.geojson`, projektuj na segment;
   inače prikaži sirovu poziciju. Prag u konfiguraciji.
5. **Na Kuku ili ne:** point-in-polygon sa `area.geojson` (+ tolerancija = accuracy). Van zone: avatar se ne
   prikazuje, traka "Nisi na gornjoj stanici" i mapa radi kao razgledanje.
6. **Avatar:** glatka interpolacija između fixova (animacija ~500 ms), rotacija po headingu, krug nesigurnosti
   iz accuracy. Dugme "centriraj na mene".

## Pravila rada
- Kod, nazivi i komentari na engleskom; UI tekstovi isključivo kroz l10n (sr + en).
- Male, fokusirane izmjene. Poslije svake: `flutter analyze` bez upozorenja i `flutter test` zeleno.
- Conventional commits (`feat:`, `fix:`, `chore:`...). Ne pushuj bez mog odobrenja.
- Ne dodaji pakete van liste iznad bez pitanja.
- Lokacija samo "while in use", nikad u pozadini; ništa se ne šalje na mrežu.
- **U repozitorijum ne stavljati logo, brend ni fotografije žičare** dok ne postoji dogovor sa operaterom.
  Koristi placeholder grafike i neutralan naziv aplikacije.
- Kad fali stvarni podatak (koordinate, tekst, radno vrijeme), koristi placeholder označen `TODO(data)`, ne izmišljaj.
- Plan rada po fazama je u `docs/IMPLEMENTATION_PLAN.md` – radi fazu po fazu i na kraju faze napiši šta je
  urađeno i šta treba od mene.
