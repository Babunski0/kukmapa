# Kuk Mapa (radni naziv)

Offline mobilna aplikacija (Flutter, Android + iOS) sa ilustrovanom, izometrijskom mapom platoa gornje
stanice žičare na Kuku (Lovćen). Korisnik vidi sve sadržaje na platou, a kad uključi lokaciju, vidi svoj
avatar na mapi. Sve radi bez interneta; ništa se ne šalje na mrežu.

Kontekst projekta: [CLAUDE.md](CLAUDE.md) · plan po fazama: [docs/IMPLEMENTATION_PLAN.md](docs/IMPLEMENTATION_PLAN.md)

## Preduslovi

- Flutter stable (testirano na 3.50.1, Dart 3.14)
- Za Android: Android Studio (SDK + emulator), pa `flutter doctor --android-licenses`
- Za iOS: macOS sa Xcode-om
- Za alate u `tools/`: Python 3 (+ Pillow, GDAL – vidi dolje)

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

Modeli sa `json_serializable` (od faze 2):

```powershell
dart run build_runner build --delete-conflicting-outputs
```

## Generisanje pločica mape

Mapa je jedna velika ilustracija isječena na pločice 256×256 (`assets/map/tiles/{z}/{x}/{y}.png`)
uz `assets/map/map_meta.json` (širina, visina, maxZoom, tileSize).

> TODO(phase1): skripte `tools/make_placeholder_map.py` i `tools/make_tiles.sh`
> i uputstvo za instalaciju GDAL-a (`gdal2tiles.py --xyz -p raster`).

## Pravila

- UI tekstovi samo kroz l10n (sr + en); kod i komentari na engleskom.
- U repozitorijum ne idu logo, brend ni fotografije žičare dok ne postoji dogovor sa operaterom.
- Nedostajući podaci se označavaju sa `TODO(data)`.
