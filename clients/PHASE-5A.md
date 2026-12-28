# Phase 5A – Közös felület

A parent rögzíti az együtt tesztelt desktop és frontend verziókat. A kiindulási parent fab19df, a desktop 624177b. Visszaállítási próbához készíts külön rekurzív klónt, válts arra a parent commitra, majd frissítsd a submodule-okat. A helyi beállításokat és kulcsokat ne másold a repókba.

## Fejlesztés

```sh
git clone --recurse-submodules https://github.com/MayerAttila/home-control.git
cd home-control
npm ci --prefix clients/frontend
npm ci --prefix clients/desktop
npm run dev --prefix clients/desktop
```

A webes bemutató külön terminálból az `npm run dev --prefix clients/frontend` paranccsal indul. A Vite kiírja a kiválasztott portot. Az Electron dev szerverét a desktop indítja desktop módban. A böngészős szervertől függetlenül támogatja a React-forrás élő frissítését és az Electron újraindítását.

## Határok

| Hívás | Electron | Böngészős előnézet és tervezett megfelelő |
| --- | --- | --- |
| desktop.tv | Devices a helyi IPC-n vagy az API-n keresztül | Teszt TV, később /api/v1/devices/tv |
| desktop.weather | Helymeghatározás, időjárás-adapter | Tesztidőjárás, később böngészős hely és /api/v1/weather |
| desktop.media | Miracast, fájlmegosztás, Jellyfin | Rejtett, a Windows-műveletek desktopon maradnak |
| desktop.quit, state, onStop | Kilépés, tálca, mikrofon | Nincs tálca vagy kilépés, az előnézet nem kér mikrofonengedélyt |
| library.request | Media, profilok, fájlválasztás, import, Monitor, natív értesítések | Tesztadatok, később hitelesített API és külön böngészős fájlválasztó |
| library.onProgress | Import állapotjelzése | Nincs élő import, később szerveres feladatállapot |
| downloads | Letöltés és keresés IPC-n át | Offline, később Media API |
| hcvideo | Hitelesített helyi videóprotokoll | A videólejátszás külön mérföldkő, a tervezett útvonal /api/v1/media/video/{item} |

## Ellenőrzés

A frontendben az npm test, npm run test:web és npm run build:desktop, a desktopban az npm test és npm run test:electron futtatandó. A megosztott forrás a clients/frontend/src alatt van. A desktopban csak a build eredménye jelenik meg. A két kliens új kiadásához közös frontend-verziót kell rögzíteni, az Electron-csomagot külön újra kell építeni.

A webes munkamenet, a valódi mobilos működés és a PWA későbbi mérföldkő. A keskeny Chrome-ablak ellenőrzése nem helyettesíti a valódi iPhone-tesztet.
