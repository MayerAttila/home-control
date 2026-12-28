# Központi API

A [home-control-api](../../services/api/README.md) a Media és a Monitor előtt fut. Frissítéskor először telepítsd az új Media szolgáltatást, majd az API-t, végül indítsd újra a desktopot.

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
