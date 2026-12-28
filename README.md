# Home Control

A Home Control közös tárolója az egyes komponensek pontos Git-verzióit rögzíti.

| Komponens | Útvonal | Feladat |
| --- | --- | --- |
| [Desktop](https://github.com/MayerAttila/home-control-desktop) | `clients/desktop` | Electron-kliens mikrofonkezeléssel és LG webOS távirányítóval |
| [API](https://github.com/MayerAttila/home-control-api) | `services/api` | [Központi HTTP API és állapotellenőrzés](infrastructure/jetson-api/README.md) |
| [Media](https://github.com/MayerAttila/home-control-media) | `services/media` | Kiadáskeresés, letöltési feladatok és Jellyfin-beolvasás |
| [Monitor](https://github.com/MayerAttila/home-control-monitor) | `services/monitor` | Jetson állapotfigyelés |

A [telepítési és visszaállítási útmutató](infrastructure/README.md) tartalmazza a szolgáltatások indítását, az adatútvonalakat és a külön futtatható teszteket.

## Telepítés és indítás

Node.js 24 vagy 26, npm és Git szükséges.

```sh
git clone --recurse-submodules https://github.com/MayerAttila/home-control.git
cd home-control/clients/desktop
npm ci
npm run dev
```

Normál indításhoz használd az `npm start` parancsot.

## Frissítés

A parent gyökerében futtasd a következő parancsokat, miután mentetted a helyi módosításaidat.

```sh
git pull --ff-only
git submodule update --init --recursive
```

A desktop módosításait először a saját repójában commitold és töltsd fel. Ezután a parentben a `git add clients/desktop` paranccsal jelöld ki az új verziót, majd külön commitban rögzítsd és töltsd fel a hivatkozást.
