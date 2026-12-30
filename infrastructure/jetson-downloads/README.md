# Home Control · Jetson letöltéskezelő

Ez az első, önálló Jetson-összetevő. A qBittorrent futtatja a letöltéseket és a visszatöltést. A VueTorrent ugyanannak a szervernek az opcionális webes felülete. A Windowsos Jellyfin változatlanul a laptopon marad, amíg külön át nem költöztetjük.

## 1. Ellenőrzés a Jetsonon

A repó gyökeréből indulj, a Jetson helyi fájlrendszerén. A Linuxos felhasználó legyen jogosult a helyi Docker használatára, és legyen írási joga a kiválasztott csatolási ponton. Ne futtasd rootként. Egyelőre egy különálló, tartósan csatolt lemezt kezelünk. Ne formázd a meglévő lemezt.

```bash
cd infrastructure/jetson-downloads
uname -m
cat /etc/os-release
docker version
docker compose version
docker context show
lsblk -o NAME,MODEL,SIZE,FSTYPE,UUID,MOUNTPOINTS
bash test.sh
```

Elvárt architektúra `aarch64`. Helyi Docker Engine és Compose v2 szükséges. A loopbackre publikált portok miatt Docker Engine 28 vagy újabb ajánlott. Régebbi kiadáson az első indítás előtt ellenőrizd a [Docker hálózati korlátozásait](https://docs.docker.com/engine/network/port-publishing/). A szkript a Bash, curl, unzip, sha256sum, findmnt, mountpoint és coreutils eszközöket használja. A tartós lemezcsatolásnak a Docker indulása előtt kell megtörténnie.

## 2. Előkészítés és indítás

A csatolási pontot és a fájlrendszer UUID-jét az előző listából válaszd ki. A csatolási pont egyszerű abszolút útvonal legyen szóköz nélkül. A szkript nem csatol lemezt, és nem formáz.

```bash
read -r -p "Médialemez csatolási pontja: " disk
read -r -p "Fájlrendszer UUID: " uuid
bash setup.sh prepare "$disk" "$uuid"
bash setup.sh check
bash setup.sh up
docker compose ps
docker compose logs --tail 60 qbittorrent
```

A prepare letölti és SHA-256 alapján ellenőrzi a VueTorrent kiadását. A qBittorrent jogi figyelmeztetésének elfogadásáról az első konfiguráláskor döntesz. A check ellenőrzi a gazdagépet és a lemezt. Az up indítja a konténert és szükség esetén lehúzza a rögzített ARM64-képet. Az első ideiglenes adminjelszó a helyi konténernaplóban látható. Ne oszd meg a naplót. Állíts be egyedi jelszót, és hagyd bekapcsolva a hitelesítést.

A felület csak a Jetsonon, a 127.0.0.1 címen van publikálva. A laptopról már működő SSH-kapcsolat esetén a következő alagút használható. A FELHASZNALO és JETSON_IP helyére a saját értékeid kerülnek.

```bash
ssh -N -L 127.0.0.1:8080:127.0.0.1:8080 FELHASZNALO@JETSON_IP
```

A laptop böngészőjében nyisd meg a [helyi kezelőt](http://127.0.0.1:8080). Először a gyári felületen ellenőrizd az elérési utakat, a hitelesítést és a kikapcsolt UPnP/NAT-PMP beállítást. Ezután a Web UI beállításoknál engedélyezd az alternatív felületet, és add meg a `/vuetorrent` útvonalat. Ha nem tölt be, állítsd le a konténert, majd a `state/config/qBittorrent/qBittorrent.conf` fájlban állítsd vissza a `WebUI\AlternativeUIEnabled=false` értéket, és indítsd újra.

## 3. Adatok

| Gazdagép | Konténer | Rendeltetés |
| --- | --- | --- |
| ./state/config | /config | Beállítások, torrentek, folytatási állapot |
| ./state/vuetorrent | /vuetorrent | Csak olvasható webes felület |
| $disk/home-control/incomplete | /data/incomplete | Félkész fájlok |
| $disk/home-control/movies | /data/movies | Kész filmek, alapértelmezett cél |
| $disk/home-control/series | /data/series | Kész epizódok, kézzel választható cél |

A qBittorrentben a mentési útvonalat válaszd ki hozzáadáskor. A fájlokat a qBittorrent mozgassa végleges helyükre. A desktop áthelyezős importját ne használd a seedelt példányokra. A Jetsonra költöző Jellyfin később csak a két kész mappát kapja meg olvasásra. A konfigurációt és a .env fájlt mentsd külön, bizalmasan, álló konténer mellett. A repót ne töröld a helyi state könyvtárral együtt.

## 4. Próba és leállítás

- Szabadon terjeszthető próbafájllal ellenőrizd, hogy letöltés közben csak az incomplete mappában van adat. Zárd be a böngészőt és az SSH-alagutat. A letöltésnek a Jetsonon kell folytatódnia.
- Ellenőrizd a kész fájl helyét, a seed állapotot és újraindítás után a folytatást. Nincs automatikus törlés, idő- vagy aránylimit beállítva. Nincs nyitott bejövő peer-port, ezért a visszatöltés korlátozott lehet.
- Leállításra `docker compose down`, ismételt indításra `bash setup.sh up` használható. Hiányzó lemeznél először a csatolást állítsd helyre. A check ellenőrzi az UUID-t, az automatikus konténerindulás a lemezjelölőt és a célmappákat.
- Távoli elérés külön lépés. A Jetson gazdarendszerén Tailscale Serve és csak a jóváhagyott eszközöknek adott hozzáférés javasolt. A tényleges privát gépnevet majd fel kell venni a Web UI engedélyezett kiszolgálóneveihez. Ne használj Funnel szolgáltatást vagy nyilvános porttovábbítást. A privát kezelőkapcsolat nem rejti el a torrentpartnerek elől az otthoni IP-címet.

## Verziók

- [LinuxServer qBittorrent 5.3.2_v2.1.3-ls497](https://github.com/linuxserver/docker-qbittorrent/releases/tag/5.3.2_v2.1.3-ls497), a Compose fájlban a linux/arm64 manifest digestje szerepel.
- [VueTorrent v2.41.0](https://github.com/VueTorrent/VueTorrent/releases/tag/v2.41.0), a setup.sh a kiadás ellenőrzőösszegét tartalmazza.
- Frissítéskor ellenőrizd újra mindkét azonosítót. Meglévő állapotot a prepare nem ír felül.

## Önálló desktop és Seerr

A Jetsonon már beállított médialemez esetén a két konténer együtt is indítható. A qBittorrent konfigurációja és a VueTorrent fájljai előzetesen legyenek a fenti lépések szerint előkészítve. Csak az adott Jetson saját kötetazonosítóját használd.

    docker compose --env-file /etc/home-control-media.env -f compose.yaml -f seerr.yaml up -d

A Seerr beállításait külön Docker-kötet tárolja. Mindkét webes felület csak a Jetson loopback címén figyel. A desktop a Jetsonra párosított közvetlen import SSH-aliasát használja helyi módban. A központi API-val működő kliens továbbra is az API-hoz fordul.

Másold a services/media könyvtárból az adapters.py, jobs.py és ssh_transfers.py fájlokat a Jetson ~/.local/share/home-control/transfers/ könyvtárába. A qBittorrent admin felhasználó egyedi jelszava a ~/.config/home-control/qb-password fájlba kerül, kizárólag a tulajdonosnak olvasható módon (0600). A jelszót ne commitold. A médiakötet beállításait az /etc/home-control-media.env tartalmazza. Ellenőrzés a Jetsonon:

    echo media/transfers | python3 ~/.local/share/home-control/transfers/ssh_transfers.py

A Letöltések lapon a Seerr megnyitása gomb a desktop futásáig a 127.0.0.1:15055 címen biztosít böngészős hozzáférést. Az első belépéskor a Jellyfin Jetsonon elérhető LAN-címét add meg. A Seerr konténerben a localhost magára a konténerre mutat. Az automatikus kérésteljesítéshez külön Radarr vagy Sonarr kapcsolat szükséges.

A Seerr saját hc-seerr Docker-hídján a 172.30.55.2 címet használja. Telepítés előtt ellenőrizd, hogy a 172.30.55.0/29 tartomány szabad-e. Ha a Jellyfin csak helyi hálózatokat engedélyez, a meglévő helyi tartományok mellé add hozzá a 172.30.55.2/32 címet. A gép tűzfalán a hc-seerr interfészről csak ennek az egy címnek engedélyezd a Jellyfin LAN-címén a TCP 8096 elérését. A távoli elérés maradhat kikapcsolva.

## Radarr, Sonarr és Prowlarr

A Jetsonon a compose.yaml és a seerr.yaml mellett használd az arr.yaml fájlt is. A HDD csatolását és azonosítóját indítás előtt ellenőrizd. Az állapotkönyvtárakat a MEDIA_UID felhasználó számára hozd létre 0700 jogosultsággal a state/radarr, state/sonarr és state/prowlarr útvonalakon.

    docker compose --env-file /etc/home-control-media.env -f compose.yaml -f seerr.yaml -f arr.yaml up -d --no-deps radarr sonarr prowlarr

A beállításokat a szolgáltatások saját adatbázisai őrzik. Új telepítéskor állíts be külön adminjelszavakat és űrlapos hitelesítést. Az API-kulcsokat ne tedd a repóba. A kezelőfelületek csak a Jetsonon figyelnek, a laptopról SSH-val érhetők el.

    ssh -N -L 127.0.0.1:7878:127.0.0.1:7878 -L 127.0.0.1:8989:127.0.0.1:8989 -L 127.0.0.1:9696:127.0.0.1:9696 jetson

| Alkalmazás | Docker-cím | Médiamappa | qBittorrent kategória és mentési út |
| --- | --- | --- | --- |
| Radarr | http://radarr:7878 | /data/movies | radarr → /data/downloads/radarr |
| Sonarr | http://sonarr:8989 | /data/series | sonarr → /data/downloads/sonarr |

A qBittorrent engedélyezett kiszolgálóneveihez add hozzá a qbittorrent nevet, és a két kliensben a qbittorrent:8080 címet add meg. A félkész fájlok a /data/incomplete mappába kerülnek. A Seerr mindkét alkalmazást alapértelmezettként használja a HD - 720p/1080p profillal. A Prowlarr saját címe http://prowlarr:9696, az alkalmazások szinkronizálása Add Only módban történik. A kereséshez külön beállított indexelő kell.

## Kézi kiadásválasztás

A párosított desktop élő kereséséhez az ssh_releases.py fájlt is másold a Jetson ~/.local/share/home-control/transfers/ könyvtárába az ssh_transfers.py mellett. A szolgáltatás a helyi Prowlarr konfigurációjából olvassa a kulcsot, az engedélyezett nCore indexelőt a neve alapján azonosítja. A tízperces találatokat a Jetson tárolja. A végleges választáskor ismét ellenőrzi a találatot. A letöltés a qBittorrent listáján követhető.

A Seerrhez rendelt HD - 720p/1080p profilban mindkét szolgáltatásnál a Hungarian nyelvi feltétel 100 pontot ér, és 100 a szükséges minimum. A Radarr nyelvi alapértéke Any, így a többnyelvű változatokat is a pontszám szűri. A 1080p megelőzi a 720p-t, az automatikus minőségcsere ki van kapcsolva. A desktop a kiadás nevéből becsli a nyelvet és kézi választást enged a feltételektől eltérő kiadásokra is.

## Automatikus beszerzés a Felfedezés oldalon

A párosított desktop a Jetson SSH-munkafolyamatán át éri el a helyi Seerr API-t. A telepítéshez a többi Media modul mellé másold az acquisition.py fájlt is. A Seerr API-kulcsot kizárólag a Jetson ~/.config/home-control/seerr-api-key fájljában tárold 0600 jogosultsággal. Kulcscsere után ezt a fájlt is frissítsd. A kliens az aktív Jellyfin-adminprofilt ellenőrzi, és az igény csak a Seerr API-kulcsához tartozó Jellyfin-fiókkal működik.

A gomb filmhez vagy egy kiválasztott normál évadhoz küld igényt. Egyedi epizódot továbbra is a kézi választóval keress. A beküldés előtt a Jetson újra ellenőrzi a Seerr állapotát és a Home Controlon át kézzel indított, qBittorrentben még szereplő teljes kiadásokat. Az igény elfogadása után a Seerr, a Radarr és a Sonarr beállításai határozzák meg a jóváhagyást és a keresést. A tényleges átvitel a Letöltések lapon látszik.

### A Felfedezés oldalon kézzel választott kiadások rendezése

A Jetson SSH-s változatához együtt telepítsd a jobs.py, ssh_releases.py és publish_media.py fájlokat a fenti transfers mappába. A qBittorrent és a Jellyfin ugyanazon a köteten lássa a /data könyvtárat. A Jellyfin csak a movies és series mappát figyelje valós időben. A downloads/home-control/{movies,series} mappák legyenek írhatók a qBittorrent és a feldolgozó számára.

Az első keresés és letöltés után az admin saját crontabjában futtasd percenként az alábbi sort. Más felhasználónál módosítsd a saját könyvtár útvonalát.

    * * * * * cd /home/admin/.local/share/home-control/transfers && /usr/bin/flock -n publish.lock /usr/bin/python3 -B publish_media.py >publish.log 2>&1

A feldolgozó csak a selections.sqlite3 alatt nyilvántartott, befejezett kiadásokat kezeli. A seed helyén az eredeti név megmarad. A médiatár az egyfilmes kiadásokhoz és az SxxEyy jelölésű részekhez hardlinket kap, az azonos alapnevű külső feliratokkal együtt. A Sonarr és Radarr saját importja változatlan. A közvetlen .torrent fájlfeltöltéshez nincs katalógusadat, azt ez a feladat kihagyja.

Eltérő célfájl vagy bizonytalan azonosítás esetén nincs felülírás. Ellenőrizd a publish.log legutóbbi futását. A sikeres tételeket a published.sqlite3 tartja nyilván, így a később kézzel eltávolított médiát nem hozza létre újra. A hardlinkek ugyanazt a tartalmat használják, a videó helyben szerkesztése a seedet is módosítaná.

### Letöltéskövetés a párosított desktopon

A transfers könyvtárban a jobs.py, ssh_transfers.py és publish_media.py mellé a transfer_status.py is szükséges. A Jetsonon a Jellyfin helyi állapotjelzése a http://127.0.0.1:8096/health címen érhető el. Az admin a /opt/home-control/jellyfin/config/data/data/jellyfin.db adatbázist csak olvasásra nyitja meg. Jellyfin-frissítéskor ellenőrizd a BaseItems mezőket. A feldolgozó a /data médiakötet útvonalát vagy a merevlemezen egyező fájlazonosítót használja. Az eltérő útvonalra másolt, külön fájlként tárolt videókat nem párosítja cím alapján.

A Letöltések oldalon a százalék a qBittorrent állapota. A Nézhető jelzéshez minden várt videóhoz szükséges egy beolvasott, nem virtuális Jellyfin-tétel pozitív játékidővel. A tévés indítás az aktív profil hozzáférését használja. A Rendezés újra csak a kiválasztott, befejezett Home Control-kiadást kezeli, a meglévő eltérő fájlokat érintetlenül hagyja. A trackerlistában kizárólag gépnév, állapot és DNS-hibajelzés szerepel.

Az Electron felületi teszt a clients/desktop könyvtárban a build után a node_modules/.bin/electron tests/transfers-ui.cjs paranccsal futtatható. A teszt nem indít lejátszást.
