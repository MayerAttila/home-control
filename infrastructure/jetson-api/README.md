# Központi API

A [home-control-api](../../services/api/README.md) a Media és a Monitor előtt fut. Frissítéskor először telepítsd az új Media szolgáltatást, majd az API-t, végül indítsd újra a desktopot.

## Phase 6A – párosított laptop, közvetlen HTTPS

A két külön systemd egység a meglévő, SSH-val párosított desktop fokozatos átállítását szolgálja. A normál `setup.sh up` továbbra is a teljes, loopback API-t telepíti. A két üzemmódot ne indítsd egyszerre. Az új üzemmódhoz hagyd üresen a desktop HC_MODE, HC_API_URL és HC_API_TOKEN változóit.

A kliens közvetlenül a 8780-as HTTPS-porton kéri a `GET /api/v1/monitor/status` és a `GET /api/v1/media/targets` adatokat. A `/health/live` és a `/health/ready` diagnosztikai végpont is elérhető. A TLS-hez minden esetben kell klienstanúsítvány, a live kivételével a külön bearer kulcs is szükséges. A többi végpontot az API letiltja. A keresés, a letöltések kezelése, a Seerr és az import egyelőre a korábbi SSH-útvonalat használja. A Media ebben a módban csak a kötetet vizsgálja, feladat-adatbázist nem nyit.

### Telepítési leltár

- A Jetsonon a `~/.local/share/home-control/api` mappába kerül a services/api négy Python-modulja (main, models, sessions, weather) és a requirements.txt alapján telepített Python 3.12 venv. A targets almappába a services/media server.py, jobs.py és adapters.py fájlja kerül. A meglévő Monitor a 8765-ös, a belső Media a 8787-es loopback portot használja. A kötet adatait a /etc/home-control-media.env tartalmazza.
- Készíts külön kulcspárt mindkét gépen. A szervertanúsítvány SAN mezője a Jetson fix LAN IPv4-címe legyen, serverAuth használattal. A laptop tanúsítványa clientAuth használatú. Csak a nyilvános tanúsítványokat cseréld fel a gépek között, hitelesített csatornán.
- A Jetsonon a `~/.config/home-control/https` privát mappában legyen server.key, server.crt, client.crt, api.env (HC_BIND és HC_API_TOKEN) és media.env (HC_MEDIA_TOKEN). A két token két külön, 32 véletlen bájtból képzett hexadecimális érték. A HC_BIND a Jetson LAN IPv4-címe. A laptopra csak a külső API kulcsa kerül. A privát fájlok módja 0600.
- A Windows-felhasználó saját, csak számára hozzáférhető `%LOCALAPPDATA%\HomeControl\JetsonApi` mappájában legyen client.key, client.crt, server.crt, host (csak IPv4-cím) és token (csak HC_API_TOKEN értéke). A kulcsfájlokat ne másold a repóba. A fájlokhoz csak az Electron főfolyamata fér hozzá az appon belül.
- Másold a két egységet a Jetson `~/.config/systemd/user` mappájába. A tűzfalon csak a laptop lefoglalt LAN-címéről engedélyezd a TCP 8780 portot. Az automatikus induláshoz engedélyezd a felhasználói szolgáltatások futását kijelentkezés után is.

```sh
systemctl --user daemon-reload
systemctl --user enable --now home-control-media-targets home-control-api-https
systemctl --user is-active home-control-monitor home-control-media-targets home-control-api-https
```

A tanúsítványok lejáratát az `openssl x509 -in server.crt -noout -dates` és a megfelelő client.crt parancs mutatja. Cserekor mindkét gépen frissítsd az érintett nyilvános tanúsítványt, majd indítsd újra a home-control-api-https egységet és a klienst. IP-váltáskor igazítsd a tűzfalszabályt, a Jetson címváltozásakor a szervertanúsítványt, a HC_BIND és a host értékét is.

### Visszaállítás

Ha a párosítás mappája létezik, HTTPS-hibánál a kliens hibát jelez. A korábbi SSH-eléréshez nevezd át a JetsonApi mappát, és teljesen indítsd újra a desktopot. A Jetsonon a `systemctl --user disable --now home-control-api-https home-control-media-targets` leállítja a két új egységet. Vond vissza a hozzájuk tartozó tűzfalszabályt is. A Monitor és a korábbi SSH-s feladatok ettől függetlenek.

## Ellenőrzés Jetson nélkül

A parent gyökeréből, Python 3.11+ és Node.js 24+ környezetben, szabad 8787-es, 8789-es, 8790-es és 8765-ös helyi portokkal futtasd. A teszt idejére zárd be az ezeket használó SSH-alagutakat. A próba valódi HTTP-kezelőkkel, tesztmetrikákkal és memóriabeli adatbázissal fut. Nem tölt le médiát.

```powershell
git submodule update --init --recursive
python -m venv services/api/.venv
services/api/.venv/Scripts/python.exe -m pip install -r services/api/requirements.txt
services/api/.venv/Scripts/python.exe -m unittest discover -s services/api
services/api/.venv/Scripts/python.exe -B infrastructure/jetson-api/test_stack.py --desktop
```

Linuxon a virtuális környezetben a bin/python útvonalat használd a Scripts/python.exe helyett.

## Telepítés

Állítsd be a [Media](../jetson-media/) és [Monitor](../jetson-monitor/) szolgáltatásokat. A Jetsonon Python 3.11+ venv támogatással, curl és felhasználói systemd szükséges. A gyökérből futtasd normál felhasználóként.

```bash
bash infrastructure/jetson-api/setup.sh check-source
PYTHON=python3.12 bash infrastructure/jetson-api/setup.sh up
systemctl --user status home-control-api
```

Az up első futáskor létrehozza a privát ~/.config/home-control/api.env fájlt. A kliens a HC_API_TOKEN értékét használja. Az api-media.env csak a Media belső kulcsát kapja meg. A Media kulcsának cseréje után ismételd meg az up lépést. A kulcsokat ne tedd a repóba. A PC-ről SSH-alagúttal érd el az API-t.

```bash
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:8780:127.0.0.1:8780 FELHASZNALO@JETSON_IP
```

Helyi végpontok: http://127.0.0.1:8780/health/live és http://127.0.0.1:8780/api/v1/openapi.json. A /health/ready hitelesítést kér. A systemd egység leállításához futtasd a `systemctl --user disable --now home-control-api` parancsot. A Media és Monitor ettől tovább fut. A Jetsonon az ARM64 telepítés még ellenőrizendő.

## Desktop

A monitorozáshoz, a [szerveres katalógushoz](../jetson-media/README.md) és a letöltésekhez csak a fenti 8780-as alagút szükséges. A klienshez a Jetson api.env fájljának HC_API_TOKEN kulcsát használd. A régi HC_MEDIA_TOKEN változót távolítsd el a desktop indítási környezetéből. A clients/desktop könyvtárból PowerShell 7-ben futtasd az alábbiakat.

```powershell
Remove-Item Env:HC_MEDIA_TOKEN -ErrorAction SilentlyContinue
$env:HC_API_URL = "http://127.0.0.1:8780"
$env:HC_API_TOKEN = Read-Host -MaskInput
npm.cmd run dev
```

A cím alapértelmezésben a fenti helyi cím. Másik gép közvetlen eléréséhez HTTPS szükséges. Ne adj meg /api/v1 utótagot. A kliens mindhárom környezeti változó hiányában a kiadásválasztó demóját használja. A lista bezárása csak a megjelenítést állítja le, a szerver feladatai tovább futnak.

## Phase 3 – kliensüzemmódok

A desktop indítási környezetében a HC_MODE értéke local vagy remote lehet.

- local módban a PC-n fut a Media, az import külön workerben dolgozik, a helyi időjárás-adapterhez nincs szükség Pythonra. A szerveres letöltések és a Monitor offline maradnak. A beállított távoli kulcsot ez a mód figyelmen kívül hagyja.
- remote módban a desktop az API-n át éri el a médiatárat, a katalógust, a letöltéseket, az időjárást és a Monitort. A HC_API_TOKEN kötelező. A HC_API_URL alapértéke http://127.0.0.1:8780 az SSH-alagúthoz. Nincs automatikus visszaváltás helyi médiatárra.
- HC_MODE nélkül megmarad a korábbi automatikus választás és a HC_JELLYFIN_MODE átmeneti felülbírálása. Explicit HC_MODE esetén ez a felülbírálás inaktív.

A kliens a helymeghatározást helyben végzi. A POST /api/v1/weather kérés a városnevet vagy a két tizedesre kerekített koordinátákat küldi a szervernek. Az API az Open-Meteótól kéri az adatokat.

A desktop TanStack Query gyorsítótára profilváltáskor újraépül. A tárhely, a médiaáttekintés, a letöltések és a szerverállapot lekérdezései újracsatlakozáskor frissülnek. A TV, a helyiségek és az eszközök központosítása a következő fázis része.

A [távoli import beállításai](../jetson-media/README.md) a Media szolgáltatáshoz tartoznak. A PC és a Jetson külön adatokat használ. Az üzemmódváltás önmagában nem költözteti át a médiafájlokat vagy a profilok állapotát.

## Webes párosítás

Alapból kikapcsolt. A helyi SSH-alagúthoz a ~/.config/home-control/api.env fájlban állítsd be a `HC_WEB_ORIGIN=http://127.0.0.1:4180` sort. Privát HTTPS esetén az adott felület pontos eredete kell záró perjel nélkül. A webes fájlok és az /api/v1 ugyanazon a címen legyenek. A telepítő önmagában nem állít be HTTPS-t.

```sh
systemctl --user restart home-control-api.service
cd ~/.local/share/home-control/api
venv/bin/python sessions.py pair
```

A PC-n a [frontend](../../clients/frontend/) web:local parancsával indítsd a felületet. A legújabb kód egyszer, tíz percig használható. A munkamenet 30 napig él. Csak megbízható eszközt párosíts, minden párosított böngésző vezérelheti az otthont és visszavonhatja a többi böngésző hozzáférését. A Jellyfin-profil külön kapcsolódik. A `venv/bin/python sessions.py revoke-all` minden webes munkamenetet és kódot érvénytelenít. Az adatbázis alaphelye ~/.local/share/home-control/auth/sessions.sqlite3. Ugyanazzal a felhasználóval és HC_SESSION_DB beállítással futtasd a parancsokat, mint az API-t.
