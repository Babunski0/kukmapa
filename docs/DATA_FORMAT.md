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
| `gps` | `lat`, `lon` | WGS84 stepeni; pretvara se u piksel kroz georeferenciranje (`control_points.json`) |

Ako georeferenciranje ne uspije (premalo ili neispravne kontrolne tačke), tačke sa `gps` se ne crtaju,
a tačke sa `px` rade normalno. Greška se vidi u debug panelu.

> Pozicije u `pois.json`: sadržaji koji postoje na OpenStreetMap-u imaju `gps` poziciju iz OSM-a
> (gornja stanica, Forza Kuk, Montebar, Hard Rock, Velo, igralište, amfiteatar, bob, pump track, WC,
> dva vidikovca). Ostali imaju **približnu** `px` poziciju blizu stanice – `TODO(data)`, provjeriti na terenu.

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

## `assets/data/control_points.json`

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
| `note` | string | gdje je tačka (za onoga ko mjeri), neobavezno |

Trenutne tačke (`TODO(data)`) izračunava `tools/make_osm_map.dart` iz projekcije privremene OSM mape, pa su
tačne za nju. Za pravu ilustraciju treba ih izmjeriti na terenu.

Kako izmjeriti tačku:

1. Izaberi nešto što se jasno vidi i na terenu i na ilustraciji (ugao zgrade, početak staze, stub).
2. Na terenu stani tačno na to mjesto i zapiši GPS (lat, lon) sa telefona; sačekaj da preciznost
   bude ispod ~5 m. Najbolje prosjek 2–3 očitavanja.
3. Na ilustraciji očitaj piksel istog mjesta (gornji lijevi ugao je 0,0).

Provjera prije ubacivanja u aplikaciju:

```
dart run tools/check_control_points.dart [putanja/do/fajla.json]
```

Ispisuje razmjeru (m po pikselu), RMSE i grešku svake tačke, plus RMSE bez te tačke. Ako je jedna
tačka pogrešno izmjerena, skripta je imenuje („CHECK cpN ... Re-measure it."). Test
`control_points_data_test.dart` obara CI ako je greška veća od 5 m ili je tačka van ilustracije.
U aplikaciji (debug build) isti podaci su u debug panelu (ikonica bube).

## `assets/data/paths.geojson`, `area.geojson`

Standardni GeoJSON u WGS84 (`[lon, lat]`). Čita se `FeatureCollection`, `Feature` ili gola geometrija.

- `paths.geojson` – `LineString` / `MultiLineString` staze. Avatar se „lijepi" na najbližu stazu ako je
  GPS pozicija bliže od 20 m (`PathSnapper.defaultThreshold`).
- `area.geojson` – `Polygon` / `MultiPolygon` platoa Kuk. Van njega (uz toleranciju = preciznost GPS-a)
  avatar se ne prikazuje i pojavljuje se traka „Nisi na gornjoj stanici".

`properties` se ne koriste (osim kao napomena za ljude).

Trenutno ih pravi `tools/make_osm_map.dart`: staze su prave OSM staze (© OpenStreetMap contributors), a obod
platoa je približan (`TODO(data)`: omotač svih sadržaja + 25 m). Obod zamijeniti snimljenim (GPX šetnja po ivici).

## `assets/data/sim_routes/*.gpx`

Rute za simulaciju lokacije kod kuće (debug panel → izvor „GPX"). Čitaju se `<trkpt>` i `<rtept>`
tačke. Ako svaka tačka ima `<time>`, reprodukcija prati stvarno vrijeme snimka; inače se hoda brzinom
1,4 m/s. Brzina reprodukcije 1×/5×/20×, na kraju se ruta ponavlja.

Svaki `.gpx` u ovom folderu se automatski pojavi u debug panelu. Snimak prave šetnje (bilo koja
aplikacija za snimanje rute, izvoz u GPX) samo se kopira ovdje.

## `assets/map/map_meta.json`

Generiše `dart run tools/make_tiles.dart`. Ne mijenja se ručno.

```json
{"width": 4096, "height": 4096, "maxZoom": 4, "tileSize": 256,
 "attribution": "© OpenStreetMap contributors",
 "start": {"x": 1300, "y": 2650, "size": 900}}
```

`attribution` (neobavezno) se prikazuje na mapi; obavezno dok je mapa izvedena iz OSM podataka.

`start` (neobavezno, `--start x,y,size`) je pogled pri otvaranju: centar u pikselima ilustracije i
stranica kvadrata (u pikselima) koji staje na ekran, bilo da je telefon ili široki prozor browsera. Bez njega se prikazuje cijela slika.
