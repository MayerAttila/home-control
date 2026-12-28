# Home Control telepítés és verziókezelés

A parent rögzíti a tesztelt verziókat. A kliens és a három Python-szolgáltatás forrása külön repókban van. A Compose, a systemd és a lemezellenőrzés itt marad. A desktop a központi API-n át kezeli a monitorozást, a kiadáskeresést és a letöltéseket. A [katalógust](jetson-media/README.md) a Media szolgáltatás kezeli szerveren vagy helyi folyamatban. A Jellyfin-kapcsolatot a [Media Jellyfin modulja](jetson-media/README.md) kezeli. Az LG tévé távirányítása és a helyi fájlimport a desktopon marad.

## Fejlesztés

Az [API fejlesztése és teljes HTTP-tesztje](jetson-api/README.md) Python 3.11+ virtuális környezetet igényel. Az alábbi parancsok a Media és Monitor szolgáltatásokra és a desktopra vonatkoznak.

A gyökérből futtasd az alábbiakat. Git, Node.js 24 vagy 26, Python 3.10+ és a shelltesztekhez Bash kell. A szolgáltatások tesztjei önállóan is futnak a saját könyvtárukban a `python3 -B -m unittest` paranccsal.

```bash
git submodule update --init --recursive
bash infrastructure/jetson-media/setup.sh check-source
bash infrastructure/jetson-monitor/setup.sh check-source
bash infrastructure/jetson-downloads/test.sh
node --test services/media/catalog/*.test.mjs
python3 -B -m unittest discover -s services/media
python3 -B -m unittest discover -s services/monitor
cd clients/desktop
npm ci
npm test
npm run test:electron
npm run dev
```

Módosítás előtt a megfelelő submodule-ban válts fejlesztői ágra. Először a szolgáltatás vagy kliens commitját töltsd fel, majd a gyökérből például a `git add services/media` paranccsal rögzítsd az új hivatkozást.

## Jetson

1. [Lemez és qBittorrent](jetson-downloads/README.md) · A csatolási hely és az UUID forrása a jetson-downloads/.env. Már beállított lemeznél használd a check módot.
2. [Media](jetson-media/README.md) · Új telepítéskor prepare, majd a beállítás után up. A 8787-es API a ~/.config/home-control/media.env és media-volume.env fájlokat használja. Az adatbázis a ~/.local/share/home-control/media/jobs.sqlite3 fájlban marad. A Prowlarr és a Jellyfin konfigurációja a jetson-media/state alatt van. A médiamappák a csatolt lemez home-control könyvtárában maradnak.
3. [Monitor](jetson-monitor/README.md) · A monitor mód a ~/.local/share/home-control/monitor.py programot telepíti. A 8765-ös végpont opcionális beállításai a ~/.config/home-control/volume.env fájlban vannak. Nincs saját adatbázisa.
4. [API](jetson-api/README.md) · A 8780-as porton fut, a kliens és a Media külön kulcsával.

A szolgáltatások helyi portokat használnak. A repókba ne kerüljön token, személyes konfiguráció, SQLite-fájl vagy konténeradat. A Compose fájlokat a Jetsonon a letöltések .env fájljával ellenőrizd a `docker compose --env-file ../jetson-downloads/.env config --quiet` paranccsal a megfelelő könyvtárban.

## Visszaállítás

Az API előtti parent verzió `b272d5e`. Az API önállóan leállítható, nincs saját adatbázisa.

A szétválasztás előtti parent commit `34babc2`. Ellenőrzéshez külön könyvtárban használható a `git worktree add --detach ../home-control-before 34babc2` parancs. Ott futtasd a `git submodule update --init --recursive` parancsot. A munkakönyvtár nem másolja át az élő adatokat.

Éles visszaállítás előtt mentsd a helyi változtatásokat, a konfigurációkat és az adatokat. Tiszta ágon a szétválasztás commitját `git revert` paranccsal vond vissza. A telepített Python-kód és a systemd egységek tartalma nem változott, nincs adatbázis-migráció. Ne indíts második Compose példányt üres állapotkönyvtárból.

Az útvonaltesztek nem ellenőrzik az ARM64 telepítést, a valódi lemezt, az nCore-fiókot, az éles letöltést vagy a Tailscale-elérést.
