# Kuk Mapa (radni naziv)

Offline mobilna aplikacija (Flutter, Android + iOS) sa ilustrovanom, izometrijskom mapom platoa gornje
stanice žičare na Kuku (Lovćen). Korisnik vidi sve sadržaje na platou, a kad uključi lokaciju, vidi svoj
avatar na mapi. Sve radi bez interneta; ništa se ne šalje na mrežu.

Kontekst projekta: [CLAUDE.md](CLAUDE.md) · plan po fazama: [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md)

## Preduslovi

- Flutter stable (testirano na 3.50.1, Dart 3.14)
- Za Android: Android Studio (SDK + emulator), pa `flutter doctor --android-licenses`
- Za iOS: macOS sa Xcode-om
- Alati u `tools/` su Dart skripte – ne treba ništa dodatno (bez Pythona i GDAL-a)

## Pokretanje

```powershell
flutter pub get
flutter run                 # na povezanom telefonu ili emulatoru
flutter run -d chrome       # brzi pregled u browseru (samo za razvoj, bez GPS-a)
```

Provjere prije svakog commita:

```powershell
flutter analyze
flutter test
```

Prevodi su u `lib/l10n/app_sr.arb` (srpski, latinica) i `lib/l10n/app_en.arb` (engleski).
Dart kod se generiše automatski pri `flutter pub get` / `flutter run` (ili ručno: `flutter gen-l10n`).

Modeli sa `json_serializable` (generisani `*.g.dart` fajlovi su u repozitorijumu; poslije izmjene modela):

```powershell
dart run build_runner build --delete-conflicting-outputs
```

## Privremena mapa iz OpenStreetMap-a

Dok ne stigne naručena ilustracija, mapa je stilizovani crtež platoa iz OpenStreetMap podataka
(© OpenStreetMap contributors, ODbL). Detalji i osvježavanje: [tools/osm/README.md](tools/osm/README.md).

```
dart run tools/make_osm_map.dart
dart run tools/make_tiles.dart build/osm_map.png --attribution "© OpenStreetMap contributors" --start 1300,2650,900
```

`make_osm_map.dart` piše i kontrolne tačke (tačne, jer je projekcija poznata), staze iz OSM-a,
obod platoa i simulirane šetnje po stvarnim stazama.

## Web verzija (laptop i iPhone preko Wi-Fi-ja)

Za pokazivanje bez emulatora. Ista aplikacija radi u browseru:

```
flutter build web --release --dart-define=DEMO=true
dart run tools/serve_web.dart
```

Pa otvori http://localhost:8080. `DEMO=true` je build za prezentaciju: dugme "Demo šetnja" (avatar prošeta platoom
snimljenom rutom) i debug panel. Bez toga ih u release buildu nema.

Za iPhone na istoj Wi-Fi mreži: `dart run tools/serve_web.dart --lan` ispiše adresu oblika
`http://192.168.x.x:8080` koja se otvori u Safariju (Windows jednom pita za firewall). Prava GPS
lokacija na iPhone-u tako ne radi (Safari je daje samo preko https), ali mapa, sadržaji i simulirana
šetnja rade. Server samo servira fajlove iz `build/web`; zaustavlja se sa Ctrl+C.

Za drugi računar bez Fluttera (npr. laptop): `dart run tools/pack_web.dart` napravi
`build/share/KukMapa-web.zip`. Na tom računaru: raspakuj, dupli klik na `KukMapa.exe`, mapa se otvori u
browseru (radi bez interneta). Uputstvo je i u `PROCITAJ.txt` u zip-u.

## Generisanje pločica mape

Mapa je jedna velika ilustracija isječena na pločice 256×256 (`assets/map/tiles/{z}/{x}/{y}.png`)
uz `assets/map/map_meta.json` (širina, visina, maxZoom, tileSize). Raspored je isti kao kod
`gdal2tiles --xyz -p raster`: na `maxZoom = ceil(log2(max(w, h) / 256))` jedan piksel pločice je jedan
piksel ilustracije, svaki niži zoom je upola manji, `y` ide odozgo, a rubne pločice su dopunjene
providnim pikselima. Sve se radi Dart skriptama (paket `image`), bez Pythona i GDAL-a.

Svi alati se pokreću iz korijena projekta:

```powershell
# 1) (opciono) placeholder ilustracija 4096×4096 -> build/placeholder_map.png
dart run tools/make_placeholder_map.dart

# 2) isijeci sliku na pločice; ažurira i map_meta.json i listu foldera u pubspec.yaml
dart run tools/make_tiles.dart build/placeholder_map.png
```

Za pravu ilustraciju: `dart run tools/make_tiles.dart putanja/do/ilustracija.png`, pa `flutter run`.
Skripta briše stare pločice. Flutter traži da svaki folder sa asset-ima bude naveden u `pubspec.yaml`,
pa skripta sama prepisuje blok između `# BEGIN generated map tiles` i `# END generated map tiles`
(ne mijenjaj ga ručno).

## Podaci

Sadržaji na platou (POI) su u `assets/data/pois.json`; format svih podataka je opisan u
[docs/DATA_FORMAT.md](docs/DATA_FORMAT.md). Test `test/features/poi/pois_data_test.dart` provjerava
pravi fajl (jedinstveni ID-jevi, oba jezika, pozicije unutar mape, slike postoje), pa greška u podacima
obara CI.

Neutralna placeholder slika za kartice: `dart run tools/make_placeholder_poi_image.dart`
(-> `assets/images/poi/placeholder.png`).

POI se zadaje u pikselima originalne ilustracije (gornji lijevi ugao je 0,0) ili GPS-om; GPS se
pretvara u piksel preko kontrolnih tačaka (`assets/data/control_points.json`, afina transformacija
metodom najmanjih kvadrata). Placeholder mapa ima mrežu sa ispisanim pikselima na svakih 512 px.

Provjera kontrolnih tačaka (RMSE, greška po tački, sumnjiva tačka):

```
dart run tools/check_control_points.dart
```

## Lokacija (razvoj kod kuće)

Lokacija je isključena dok korisnik ne pritisne dugme lokacije; samo „dok se aplikacija koristi", ništa
se ne šalje na mrežu. U debug buildu (ikonica bube) bira se izvor:

- **GPS** – pravi telefon (`geolocator`).
- **GPX** – reprodukcija rute iz `assets/data/sim_routes/`, brzina 1×/5×/20×.
- **Tap** – tap na mapu postavlja poziciju.

Debug build crta i staze iz `paths.geojson` (isprekidano), da se vidi na šta se avatar lijepi.
Staze, obod platoa i rute trenutno pravi `tools/make_osm_map.dart` iz OpenStreetMap podataka.

Napomena za Android: ako je na telefonu isključeno Google-ovo „Location Accuracy", Google Play
services može da ponudi da ga uključi. To je dijalog telefona, ne aplikacije; GPS radi i uz „No thanks".
Emulator ne prima uvijek `adb emu geo fix`, zato za testiranje služe GPX i Tap izvori.

## Pravila

- UI tekstovi samo kroz l10n (sr + en); kod i komentari na engleskom.
- U repozitorijum ne idu logo, brend ni fotografije žičare dok ne postoji dogovor sa operaterom.
- Nedostajući podaci se označavaju sa `TODO(data)`.
