# Központi API

A [home-control-api](../../services/api/README.md) a Media és a Monitor előtt fut. Frissítéskor először telepítsd az új Media szolgáltatást, majd az API-t, végül indítsd újra a desktopot.

## Phase 7 – Home Control-fiókok

A párosított desktop HTTPS-kapcsolatán a kliens tanúsítványa mellett külön Home Control-bejelentkezés szükséges. A Django Auth és a Django adatbázisos munkamenet-kezelője fut a FastAPI mögött. A 6C egyetlen adminprofilra vonatkozó korlátozását a felhasználónkénti szabályok váltják fel.

1. Az API könyvtárába az identity.py és a hc_accounts csomag is kerüljön. Telepítsd az API requirements.txt függőségeit a venv környezetbe. A privát https/django.env fájlba kerüljön egy tartós, véletlen HC_DJANGO_SECRET, csak a szolgáltatás felhasználójának olvasási jogával.
2. Az API munkakönyvtárában az import.env és django.env változóival futtasd a venv/bin/python identity.py parancsot a sémák és az első admin létrehozásához. Az identity.sqlite3 és a django.env a privát mentés része. Az előző helyi accounts.sqlite3 egyszeri átvétele csak üres felhasználótáblával fut le. A régi munkamenetek nem kerülnek át.
3. Az új API-egység HC_ACCOUNTS=1 értékkel indul. Alapesetben a munkamenet 12 órás, az alkalmazás teljes újraindítása után új belépés kell. Az „Emlékezz rám” opcióval a munkamenet kijelentkezésig vagy visszavonásig megmarad. Csak saját Windows-fiókban használd. A desktop a munkamenet azonosítóját az Electron safeStorage segítségével titkosítja. Kijelentkezéskor a helyi példány törlődik.
4. A Felhasználók oldalon az adminok külön Jellyfin-profilt társíthatnak. A profil létrehozása a Home Control-fiók mentésétől független. Új társításnál első alkalommal a megfelelő Jellyfin-profillal hagyd jóvá a Gyorskapcsolatot. A későbbi megnyitások külön, memóriában tárolt böngészőmunkamenetet kapnak. A natív TV-klienst ez nem váltja át.
5. A Home Control-jogok a saját API-ra vonatkoznak. Az önálló Jellyfin és Seerr saját hozzáféréseit külön kezeld. Az olvasási jogú médiatár lejátszást és pozíciómentést engedélyez. A Seerr adminisztratív elérése adminhoz kötött. A Home Control-fiók letiltása önmagában nem tiltja le az önálló Jellyfin-fiókot.

### Resend és React Email

A levélküldéshez a Jetsonon a `~/.config/home-control/https/resend.env` privát fájlban állítsd be a `RESEND_API_KEY` és a `HC_EMAIL_FROM` értékét. Utóbbi egy hitelesített domain sima e-mail-címe. A fájl jogosultsága 0600. A módosítás után indítsd újra a home-control-api-https felhasználói szolgáltatást. A Felhasználók oldalon csak ellenőrzött helyreállítási címet adj meg. A cím módosítása érvényteleníti az előző címhez tartozó kódokat.

A repo gyökeréből az `npm --prefix services/api/mail ci` után az `npm --prefix services/api/mail run dev` indítja a React Email előnézetet a 3030-as porton. A fejlesztői szervert csak megbízható környezetben futtasd. A kulcsokat ne tedd a sablonok közé. Az `npm --prefix services/api/mail run build` parancs a helyben megnyitható preview.html fájlt és az API recovery.json fájlját készíti el. A Jetsonra a recovery.json és recovery_mail.py kerüljön az API mellé, a Node-csomagokra ott nincs szükség.

A párosított desktop belépőoldalán felhasználónév alapján kérhető 15 percig érvényes, egyszer használható helyreállító hivatkozás. A gomb a párosított laptopon futó Home Control 127.0.0.1:15371/reset oldalát nyitja meg. Az alkalmazás maradjon megnyitva. Az azonosító az URL töredékében érkezik, a lap azonnal eltávolítja. A megnyitás önmagában nem váltja be a hivatkozást. A Jetson a mentett címre küld, a kérést percenként korlátozza az egyetlen API-folyamat memóriájában. A választ ismeretlen felhasználónál és hiányzó címnél is egységesen adja vissza. A Resend felületén ellenőrizhető a tényleges kézbesítés.

**Következő fejlesztés** – A telefonos jelszó-helyreállításhoz külön HTTPS-elérést kell kialakítani. A laptop helyi címét telefonról nem lehet használni.

### Elfelejtett jelszó

A Felhasználók oldalon az admin a kiválasztott aktív fiókhoz kérhet egyszer használható Django-kódot. A kódot bizalmasan add át. A belépőképernyőn az „Elfelejtettem a jelszavam” gombbal 15 percen belül állítható be új jelszó. A sikeres belépés is érvényteleníti a korábban kiadott kódot. A jelszócsere lezárja a fiók Home Control-munkameneteit. A Jellyfin-jelszó megmarad.

Ha az admin sem tud bejelentkezni, a Jetson saját SSH-termináljában futtasd az alábbi parancsot. A kódot csak a bejelentkezőablakban használd.

```sh
cd ~/.local/share/home-control/api && (set -a && . ~/.config/home-control/https/django.env && venv/bin/python identity.py recovery)
```

## Phase 6C – a párosított laptop központi profilja

A 6B alaprendszerhez az új HTTPS-egység már igényli a következő kiegészítéseket. A kliens és a Jetson együtt frissítendő.

- Az API mellé kerüljön a household.py. A privát https könyvtárban a household.env egy tartós, véletlen 64 kisbetűs hexadecimális karakterből álló HC_HOUSEHOLD_CLIENT azonosítót tartalmaz. A devices.env külön HC_DEVICES_TOKEN kulcsot, a catalog.env HC_TMDB_TOKEN értéket, a jellyfin.env HC_JELLYFIN_PUBLIC_URL LAN-címet kap. A Jellyfin belső címe 127.0.0.1 a 8096-os porton.
- A szolgáltatások gyökere alatt a household/catalog és household/jellyfin mappákba a Media megfelelő CJS moduljai kerülnek. A household/devices mappába a Devices CJS moduljai és npm zárolt függőségei kerülnek. A household/runtime könyvtárban a node-linux-arm64 22-es verzióját használjuk. A home-control-catalog, home-control-jellyfin és home-control-devices felhasználói egységek csak loopbacken figyelnek. Az API indítása behúzza őket.
- Új telepítésnél a Média oldalon Gyorskapcsolattal jelentkezz be. A Jetson a kliens által küldött profilazonosító helyett a szerveren rögzített párosítást használja. A védett műveletekhez a Jellyfin aktuális adminjoga és a HC_IMPORT_OWNER egyezése is szükséges. A rendszer egy megbízható laptopot és egy adminprofilt kezel. Másik kliensnek külön párosítás szükséges, ne oszd meg a laptop kulcsait.
- A privát mentés része az api/household.sqlite3, a household/jellyfin/profiles és personal, a household/devices/state és a https konfiguráció. Visszaállításkor azonos verziójú egységeket és kódot használj. A felület induláskor tölti be a központi beállításokat, az első futáskor átveszi a helyi adatokat. Ütközésnél frissítsd az ablakot. A mikrofon és a Windows-képernyőtükrözés helyi marad.

## Phase 6B – párosított laptop és közös Media szolgáltatás

A párosított desktop a 8780-as HTTPS-porton kéri a monitorozást, a letöltéseket, a célmappákat, a kiadáskeresést, a Seerr-igénylést és a médiaimportot. Az Electron főfolyamata kezeli a kliens tanúsítványát és az API-kulcsot. A 6C-ben a Jellyfin-bejelentkezést és a TMDB konfigurációját a Jetson kezeli. A párosított asztali üzemmódhoz hagyd beállítatlanul a HC_MODE, HC_API_URL és HC_API_TOKEN változókat. A később ismertetett általános loopback telepítés külön üzemmód.

### Adatok és szolgáltatások

A felhasználói szolgáltatások gyökere `~/.local/share/home-control`. A költözés előtt készíts SQLite online mentést a transfers/selections.sqlite3 és a transfers/published.sqlite3 fájlról. Jegyezd fel a qBittorrent torrentazonosítóit, útvonalait, hozzáadási idejét és seedidejét.

- A `transfers` mappában a services/media Python-moduljai futnak. A 8787-es belső Media a meglévő selections.sqlite3 adatbázist használja. Az évadok állapotát a transfer_status.py számítja a qBittorrent fájllistája, a publikálási előzmények és a Jellyfin alapján. A published.sqlite3 továbbra is a hardlinkes publikáló naplója. A külön jobs.sqlite3 itt nem használatos. A párosított üzemmód meglévő selections.sqlite3 nélkül nem indul.
- A `api` mappába a services/api main.py, paired_media.py, models.py, sessions.py, weather.py és requirements.txt fájljai kerülnek, a függőségeket az api/venv Python 3.12 környezetébe telepítsd. A Monitor a 8765-ös belső porton marad.
- Az `import` mappába a services/media/jellyfin paired-import.cjs, ssh-import.cjs, uploads.cjs, batch.cjs és importer.cjs fájljai kerülnek. A 8792-es belső fogadó a régi importáló kötetellenőrzését használja. Beállítása a `~/.config/home-control/https/import.env` fájlban a HC_IMPORT_OWNER, a párosított Jellyfin-admin kötőjel nélküli, 32 karakteres kisbetűs azonosítója. A 6C-ben az API a jogosultságot a Jellyfinnél ellenőrzi. Az eredeti fájlok a laptopon maradnak. A fogadó az ellenőrzött fájlokat felülírás nélkül teszi a végleges helyükre.
- A Seerr az alkalmazásból indítva a laptop 127.0.0.1:15055 címén érhető el. A helyi átjáró a központi API-n át a Jetson 127.0.0.1:5055 szolgáltatásához kapcsolódik. A böngészőnek saját Seerr-bejelentkezés kell. Az igénylésekhez használt kulcs a Jetsonon marad.
- Az API és a Media egységben a HC_ACCESS értéke `paired-media`. A belső portokat ne nyisd meg a hálózaton. Az alkalmazás nem indít SSH-folyamatot. A régi parancssori belépési pontok a Jetsonon kompatibilitási okból maradtak meg.

### Párosítás és indítás

- Készíts külön kulcspárt mindkét gépen. A szervertanúsítvány SAN mezője a Jetson fix LAN IPv4-címe legyen, serverAuth használattal. A laptop tanúsítványa clientAuth használatú. Csak a nyilvános tanúsítványokat cseréld fel a gépek között, hitelesített csatornán.
- A Jetsonon a `~/.config/home-control/https` privát mappában legyen server.key, server.crt, client.crt, api.env (HC_BIND és HC_API_TOKEN) és media.env (HC_MEDIA_TOKEN). A két token két külön, 32 véletlen bájtból képzett hexadecimális érték. A HC_BIND a Jetson LAN IPv4-címe. A laptopra csak a külső API kulcsa kerül. A privát fájlok módja 0600.
- A Windows-felhasználó saját, csak számára hozzáférhető `%LOCALAPPDATA%\HomeControl\JetsonApi` mappájában legyen client.key, client.crt, server.crt, host (csak IPv4-cím) és token (csak HC_API_TOKEN értéke). A kulcsfájlokat ne másold a repóba. A fájlokhoz csak az Electron főfolyamata fér hozzá az appon belül.
- Másold az alább felsorolt három egységet a Jetson `~/.config/systemd/user` mappájába. A tűzfalon csak a laptop lefoglalt LAN-címéről engedélyezd a TCP 8780 portot. Az automatikus induláshoz engedélyezd a felhasználói szolgáltatások futását kijelentkezés után is.

```sh
systemctl --user daemon-reload
systemctl --user disable --now home-control-media-targets # csak 6A frissítésénél
systemctl --user enable --now home-control-media-paired home-control-import home-control-api-https
systemctl --user restart home-control-api-https
systemctl --user is-active home-control-monitor home-control-media-paired home-control-import home-control-api-https
```

A tanúsítványok lejáratát az `openssl x509 -in server.crt -noout -dates` és a megfelelő client.crt parancs mutatja. Cserekor mindkét gépen frissítsd az érintett nyilvános tanúsítványt, majd indítsd újra a home-control-api-https egységet és a klienst. IP-váltáskor igazítsd a tűzfalszabályt, a Jetson címváltozásakor a szervertanúsítványt, a HC_BIND és a host értékét is.

### Visszaállítás

Átállításkor legyen üres az importálási sor. Hiba esetén állítsd le az új API, Media és import egységeket, majd állítsd vissza az előző szolgáltatásfájlokat és a kompatibilis klienst. Töltsd újra a systemd felhasználói konfigurációját, majd indítsd el az előző verziót. A mentett adatbázisokat csak igazolt adatkárosodás esetén állítsd vissza, különben az azóta érkezett feladatok elvesznének. A qBittorrentet és a publikálót hagyd futni. Ellenőrizd a torrentazonosítók és útvonalak egyezését, valamint a seedidőt.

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
