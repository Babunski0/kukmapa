# Format podataka

Svi podaci su lokalni fajlovi u `assets/`. Aplikacija ih čita pri pokretanju i ništa ne šalje na mrežu.
Kad stvarni podatak još ne postoji, upisuje se `TODO(data)`. Ne izmišljamo vrijednosti.

## Zajednička pravila

### Tekst na više jezika (`LocalizedText`)

Svako tekstualno polje može biti:

- objekat sa jezicima: `{"sr": "Dječje igralište", "en": "Children's playground"}`
- običan string, kad je tekst isti na svim jezicima: `"09:00–17:00"`

Redoslijed izbora: traženi jezik → `en` → `sr` → prvi koji postoji.
Prazan string (`""`) znači da polje ne postoji i ne prikazuje se.
Vrijednost koja počinje sa `TODO(data)` se u aplikaciji prikazuje kao „Informacija uskoro" /
„Information coming soon".

### Pozicija (`pos`)

| `type` | polja | značenje |
|---|---|---|
| `px` | `x`, `y` | piksel na **originalnoj** ilustraciji (gornji lijevi ugao je `0,0`, `y` raste nadolje) |
| `gps` | `lat`, `lon` | WGS84 stepeni; pretvara se u piksel kroz georeferenciranje (faza 3) |

Do faze 3 se na mapi prikazuju samo tačke sa `px`. Tačka sa `gps` se učitava, ali se ne crta.

> Sve trenutne `px` pozicije u `pois.json` su **placeholder** (izmišljene tačke na placeholder mapi).
> Kad stigne prava ilustracija, sve se moraju ponovo izmjeriti – `TODO(data)`.

## `assets/data/pois.json`

Niz sadržaja na platou.

| polje | tip | obavezno | opis |
|---|---|---|---|
| `id` | string | da | jedinstven, `kebab-case`, ne mijenja se (koristi se za veze i testove) |
| `category` | enum | da | `activity` \| `food` \| `shop` \| `family` \| `trail` \| `viewpoint` \| `service` \| `transport` |
| `name` | LocalizedText | da | naziv |
| `description` | LocalizedText | ne | opis |
| `pos` | pozicija | da | vidi gore |
| `hours` | LocalizedText | ne | radno vrijeme, slobodan tekst |
| `price` | LocalizedText | ne | cijena, slobodan tekst |
| `notes` | LocalizedText | ne | napomene (npr. ograničenja za bob: visina, uzrast) |
| `status` | enum | ne (default `open`) | `open` \| `closed` \| `coming_soon` |
| `image` | string | ne | putanja asset-a; default `assets/images/poi/placeholder.png` |

Primjer:

```json
{
  "id": "alpine-coaster",
  "category": "activity",
  "name": {"sr": "Alpine Coaster ORO", "en": "Alpine Coaster ORO"},
  "description": {"sr": "TODO(data)", "en": "TODO(data)"},
  "pos": {"type": "px", "x": 2100, "y": 1450},
  "hours": "TODO(data)",
  "price": "TODO(data)",
  "notes": {"sr": "TODO(data) ograničenja (visina, uzrast)", "en": "TODO(data) restrictions (height, age)"},
  "status": "open",
  "image": "assets/images/poi/placeholder.png"
}
```

Sa GPS pozicijom:

```json
"pos": {"type": "gps", "lat": 42.4, "lon": 18.8}
```

### Kategorije i filteri u aplikaciji

| filter | kategorije |
|---|---|
| Sve | sve |
| Aktivnosti | `activity` |
| Hrana i piće | `food` |
| Porodica | `family` |
| Staze i vidikovci | `trail`, `viewpoint` |
| Usluge | `service`, `transport`, `shop` |

## `assets/data/control_points.json` (faza 3)

Parovi tačaka za georeferenciranje: ista tačka na terenu (GPS) i na ilustraciji (piksel).
Minimum 3, preporuka 5–6, raspoređene po ivicama platoa (ne u jednoj liniji).

```json
[{"id": "cp1", "lat": 42.0, "lon": 18.0, "px": 1000, "py": 800, "note": "ulaz u gornju stanicu"}]
```

| polje | tip | opis |
|---|---|---|
| `id` | string | jedinstven |
| `lat`, `lon` | broj | WGS84 stepeni, izmjereno na terenu |
| `px`, `py` | broj | piksel na originalnoj ilustraciji |
| `note` | string | gdje je tačka (za onoga ko mjeri) |

## `assets/data/paths.geojson`, `area.geojson` (faza 4)

Standardni GeoJSON u WGS84 (`[lon, lat]`):

- `paths.geojson` – `FeatureCollection` sa `LineString` stazama (za „snap" avatara na stazu)
- `area.geojson` – `Polygon` platoa Kuk (za provjeru „jesi li na Kuku")

## `assets/map/map_meta.json`

Generiše `dart run tools/make_tiles.dart`. Ne mijenja se ručno.

```json
{"width": 4096, "height": 4096, "maxZoom": 4, "tileSize": 256}
```
