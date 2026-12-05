# Plan implementacije – Lovćen Mapa (MVP)

Radi fazu po fazu. Svaka faza završava se kad su ispunjeni **kriterijumi prihvatanja**, `flutter analyze` je čist,
`flutter test` prolazi i napravljen je commit. Na kraju faze: kratak izvještaj + spisak onoga što treba od vlasnika
projekta (označeno **[VLASNIK]**).

---

## Faza 0 – Repozitorijum i skelet
1. `git init`, `.gitignore` za Flutter, `README.md` (opis, kako se pokreće, kako se generišu pločice).
2. `flutter create --org <ORG_ID> --platforms android,ios lovcen_mapa` (pitaj za `ORG_ID`, default `me.example`).
3. Dodaj pakete iz `CLAUDE.md`, podesi `analysis_options.yaml` (flutter_lints + strožija pravila).
4. Napravi strukturu foldera iz `CLAUDE.md`, prazne fajlove sa TODO komentarima.
5. Tema (svijetla, "igrica" boje – topli tonovi, zaobljene kartice), router sa jednom rutom `/` -> `MapScreen`.
6. l10n setup (`sr`, `en`), jedan test string.
7. GitHub Actions: `flutter analyze` + `flutter test` na push/PR.

**Prihvatanje:** app se pokreće na Android emulatoru i prikazuje prazan MapScreen sa naslovom iz l10n; CI fajl postoji.
**[VLASNIK]:** napravi prazan GitHub repo i daj URL; potvrdi ORG_ID i radni naziv aplikacije.

---

## Faza 1 – Placeholder mapa i pločice
1. `tools/make_placeholder_map.dart` (paket `image`): generiše PNG ~4096×4096 sa mrežom, okvirom platoa i
   natpisom "PLACEHOLDER", da se može raditi bez prave ilustracije.
2. `tools/make_tiles.dart` (paket `image`): siječe sliku na pločice 256×256 u `assets/map/tiles/{z}/{x}/{y}.png`
   za zoom 0..maxZoom (maxZoom = ceil(log2(max(w,h)/256))), isti raspored kao `gdal2tiles --xyz -p raster`
   (rubne pločice dopunjene providnim pikselima), i upisuje `map_meta.json` (width, height, maxZoom, tileSize).
   Pokretanje: `dart run tools/make_tiles.dart <slika.png>`. Dokumentuj u README. Bez Pythona i GDAL-a.
3. `MapScreen` sa `FlutterMap`, `CrsSimple`, `TileLayer` + `AssetTileProvider`, kamera ograničena na granice
   slike, min/max zoom, bez rotacije za sada.
4. Helper `RasterCoords` (piksel <-> LatLng) + unit testovi.

**Prihvatanje:** glatko pomjeranje/zumiranje po placeholder mapi, ivice se ne mogu preći, testovi za helper.

---

## Faza 2 – Podaci i POI
1. `docs/DATA_FORMAT.md` sa šemama (vidi dolje) i primjerima.
2. Modeli + `PoiRepository` koji čita `assets/data/pois.json`.
3. `pois.json` popuni placeholder tačkama za sve stavke iz inventara (vidi dolje), sa `TODO(data)`.
4. Markeri na mapi: ikonica po kategoriji (Material ikone za sada), labela na većem zoomu, klasterovanje nije potrebno.
5. Kartica detalja (bottom sheet): naziv, kategorija, opis, slika (placeholder), radno vrijeme, cijena,
   napomene (npr. ograničenja za bob), status (otvoreno / zatvoreno / uskoro).
6. Filter traka: Sve, Aktivnosti, Hrana i piće, Porodica, Staze i vidikovci, Usluge.
7. Lista sadržaja (pretraga po nazivu), tap -> kamera ide na tačku i otvara karticu.

**Prihvatanje:** svi POI vidljivi, filteri rade, kartica se otvara iz mape i iz liste, sr/en prevod radi.

---

## Faza 3 – Georeferenciranje
1. `control_points.json` (placeholder vrijednosti dok ne stignu stvarne).
2. `AffineGeoTransform.fit(points)` – least squares u lokalnim metrima (ENU), `toPixel(lat, lon)`,
   `toLatLon(px, py)`, `rmsePx`. Testovi: poznata transformacija se vraća tačno; šum daje očekivan RMSE.
3. `tools/check_control_points.dart`: koristi isti Dart kod za fit, ispisuje grešku po tački (za provjeru
   terenskih podataka).
4. POI se mogu zadati ili pikselima ili GPS-om (`pos.type: "px" | "gps"`); GPS se konvertuje kroz transformaciju.

**Prihvatanje:** testovi prolaze, debug panel prikazuje RMSE.
**[VLASNIK]:** 5–6 kontrolnih tačaka sa terena + njihove pozicije na ilustraciji.

---

## Faza 4 – Lokacija i avatar
1. `LocationSource` + `GeolocatorSource` (dozvole: Android `ACCESS_FINE_LOCATION`, iOS
   `NSLocationWhenInUseUsageDescription` na sr/en), objašnjenje prije sistemskog dijaloga.
2. `GpxReplaySource` (čita `assets/data/sim_routes/*.gpx`, brzina 1×/5×/20×) i `ManualTapSource`.
3. Debug panel (samo debug build): izbor izvora, sirovi lat/lon, accuracy, piksel, RMSE, snap uključen/isključen.
4. Avatar sloj: placeholder sprite (krug sa strelicom), interpolacija, rotacija po headingu, krug nesigurnosti.
5. Dugme "centriraj na mene" i režim praćenja (kamera prati dok korisnik ne pomjeri mapu).
6. Snap na staze iz `paths.geojson` (prag 20 m), testovi za projekciju na segment.
7. `area.geojson` + logika "na Kuku / van Kuka" sa trakom poruke.
8. Stanja: lokacija isključena, dozvola odbijena, slab signal (accuracy > 30 m).

**Prihvatanje:** reprodukcija GPX rute pomjera avatar glatko po stazama; van poligona se pojavi traka;
sva stanja dozvola imaju UI.
**[VLASNIK]:** GPX snimci staza i bar jedna realna šetnja po platou.

---

## Faza 5 – Prava ilustracija i polish
1. Zamijeni placeholder pravom ilustracijom (regeneriši pločice, ažuriraj `map_meta.json` i piksel koordinate).
2. Prilagođene ikonice / pinovi u stilu ilustracije (ako ih vlasnik dostavi), avatar sprite.
3. Onboarding ekran (2–3 slajda: šta je app, dozvola za lokaciju).
4. Ekran "O aplikaciji" + zasluge za podatke.
5. Performanse: provjeri na slabijem Android telefonu (scroll/zoom bez seckanja), veličina APK-a.

**Prihvatanje:** release APK radi na fizičkom telefonu, potpuno offline.
**[VLASNIK]:** finalna ilustracija (PNG, min. 6000 px po dužoj strani), ikonice, tekstovi i fotografije.

---

## Faza 6 – Demo za operatera
1. "Demo mod" koji pokreće snimljenu rutu kroz plato (za prezentaciju u kancelariji, bez izlaska na teren).
2. Release build za Android (potpisan debug/upload ključem) za dijeljenje APK-a.

**Prihvatanje:** jedan tap pokreće demo šetnju; APK se instalira na tuđi telefon.

---

## Šeme podataka (kratko; detalji u DATA_FORMAT.md)

`pois.json`
```json
[{
  "id": "alpine-coaster",
  "category": "activity",            // activity | food | shop | family | trail | viewpoint | service | transport
  "name": {"sr": "Alpine Coaster ORO", "en": "Alpine Coaster ORO"},
  "description": {"sr": "TODO(data)", "en": "TODO(data)"},
  "pos": {"type": "px", "x": 2100, "y": 1450},   // ili {"type":"gps","lat":..,"lon":..}
  "hours": "TODO(data)",
  "price": "TODO(data)",
  "notes": {"sr": "", "en": ""},
  "status": "open",                  // open | closed | coming_soon
  "image": "assets/images/poi/placeholder.png"
}]
```

`control_points.json`
```json
[{"id": "cp1", "lat": 42.0, "lon": 18.0, "px": 1000, "py": 800, "note": "ulaz u gornju stanicu"}]
```

## Inventar za placeholder POI (provjeriti na terenu)
Gornja stanica (izlaz iz gondole), Alpine Coaster ORO, Falcon Fly (uskoro), Aerobar (uskoro), restorani i barovi
(posebno svaki kad se sazna naziv), Bazar, dječje igralište, amfiteatar, pješačke staze (~2,5 km), vidikovci,
bike / e-bike ture i iznajmljivanje, pump track (Velo Experience), Museum of Medieval Adventures,
stanica transfera (Mauzolej, Njeguši, Cetinje), WC, info pult, prva pomoć, blagajna.
