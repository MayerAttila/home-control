# Home Control média a Jetsonon

A [szolgáltatás forrása](../../services/media/README.md) külön Git submodule. Telepítés előtt a parent gyökerében futtasd a `git submodule update --init --recursive` parancsot.

## Kipróbálás PC-n

API-beállítások nélkül a desktop kiadásválasztója szimulált találatokat ad. A Felfedezés oldalon nyiss meg egy filmet vagy epizódot, majd válaszd az **Elérhető verziók** és a **Próbaletöltés** lehetőséget. Évadhoz válaszd az **Évadcsomagok** gombot. A demó nem tölt le fájlt. Az ablak újraindításakor a feladatok elvesznek. A kézi feltöltéshez a központi API kell.

## Felfedezés és TMDB

Központi API nélkül a desktop indítja a Media saját Node.js katalógusfolyamatát. A meglévő titkosított kulcs helyben marad, csak folyamatközi üzenetben jut el hozzá. A fejlesztői változatot a rekurzívan klónozott parentből indítsd. Az Electron csomagolása a services/media/catalog könyvtárból veszi át a helyi futtatáshoz szükséges fájlokat.

Szerveres használathoz a Jetsonon Node.js 22+ kell a /usr/bin/node útvonalon. A Media előkészítése után a ~/.config/home-control/catalog.env privát fájlban állítsd be a HC_TMDB_TOKEN változót a saját TMDB-kulccsal vagy olvasási tokennel. Alternatívaként SEERR_API_KEY használható a helyi Seerrhez. A desktop nem küldi fel a mentett kulcsot.

```bash
cd infrastructure/jetson-media
umask 077
touch ~/.config/home-control/catalog.env
chmod 600 ~/.config/home-control/catalog.env
nano ~/.config/home-control/catalog.env
bash setup.sh catalog
systemctl --user status home-control-catalog
```

A telepítő a media.env fájlból külön átveszi a belső hitelesítést. Kulcscsere után ismételd meg a catalog lépést. A 8789-es port kizárólag helyi. A PC a központi API-t használja, és kieséskor nem vált át a PC-n tárolt kulcsra. A katalógus önállóan leállítható a `systemctl --user disable --now home-control-catalog` paranccsal. A valódi ARM64 indítás ellenőrzése még hátravan.

## Telepítés

ARM64 Linux, Python 3.10+, felhasználói systemd, Docker Compose v2 és külön csatolt lemez szükséges. Normál felhasználóként dolgozz. Az első két parancsot csak új qBittorrent-telepítéskor futtasd, a [lemez beállításai](../jetson-downloads/) szerint. Helyettesítsd a csatolási pontot és az UUID-t.

```bash
cd infrastructure/jetson-media
bash ../jetson-downloads/setup.sh prepare /mnt/media UUID
bash ../jetson-downloads/setup.sh up
bash setup.sh prepare
```

A prepare elindítja a Prowlarr és a Jellyfin konténert, és létrehozza a privát ~/.config/home-control/media.env fájlt. A PC-n külön terminálban nyiss SSH-alagutat.

```powershell
ssh -N -o ExitOnForwardFailure=yes -L 127.0.0.1:9696:127.0.0.1:9696 -L 127.0.0.1:8080:127.0.0.1:8080 -L 127.0.0.1:18096:127.0.0.1:8096 FELHASZNALO@JETSON_IP
```

1. [qBittorrent](http://127.0.0.1:8080) alatt állíts be saját jelszót és engedélyezd a félkész fájloknak a `/data/incomplete` mappát. Írd a Jetson privát fájljába a QB_USER és QB_PASSWORD értékét.
2. [Prowlarr](http://127.0.0.1:9696) alatt állíts be hitelesítést és add hozzá az nCore indexelőt. A fiókadatok maradjanak a Prowlarrban. Töltsd ki a PROWLARR_KEY és a numerikus INDEXER_ID mezőt. A szolgáltatás csak a helyi Prowlarr letöltési hivatkozását fogadja el.
3. [Jellyfin](http://127.0.0.1:18096) alatt hozz létre film és sorozat könyvtárat a `/data/movies` és `/data/series` útvonalakon. Adj meg külön API-kulcsot a JELLYFIN_KEY sorban. Ez új szerver. A PC meglévő médiatára és profilja nem kerül át automatikusan.
4. Hagyd meg a generált HC_MEDIA_TOKEN értékét. Ne küldd el és ne tedd a repóba. A Jetsonon futtasd az alábbiakat.

```bash
bash setup.sh up
systemctl --user status home-control-media
# Ha kijelentkezés után is futnia kell
sudo loginctl enable-linger "$USER"
```

A PC-n a [központi API beállításait](../jetson-api/README.md) használd. A HC_MEDIA_TOKEN kizárólag a szerveren marad. A tévé közvetlen hálózati elérését ez a telepítés nem nyitja meg.

## Ellenőrzés és korlátok

A helyi teszt parancsa `(cd ../../services/media && python3 -B -m unittest)`. Az éles nCore-fiók és az előfizetési feltételek ellenőrzése még hátravan. Ellenőrizd a szolgáltató szabályait, majd próbáld ki a Prowlarr kapcsolatpróbáját, egy ismert cím keresését és egy jogosultan letölthető tesztanyag átvételét a qBittorrentben. Ellenőrizd a végleges mappát, a visszaosztást és a Jellyfin találatát is.

Egy lemez támogatott. A szerver a típustól függően választ mappát. A találat tíz percig használható. Igazolatlan átvételt 90 másodperc után lehet kézzel újrapróbálni. A feladatok a ~/.local/share/home-control/media könyvtárban maradnak. Évadcsomagnál már egy azonosított epizód is lejátszható állapotot ad. A szolgáltatás nem töröl automatikusan és nem állítja le a visszaosztást.

Frissítéskor futtasd újra a prepare és az up lépést a jetson-media könyvtárból. Az API leállításához használd a `systemctl --user disable --now home-control-media` parancsot. A konténerek külön futnak.

## Jellyfin és profilok

A PC-n a Media Jellyfin modulja külön helyi folyamatban indul az első használatkor, ha nincs központi API beállítva. Ha már a Jetson kezeli a letöltéseket, de a Jellyfin még PC-n fut, állítsd be a desktop indítása előtt PowerShellben a `$env:HC_JELLYFIN_MODE = "local"` változót. A korábbi titkosított helyi munkamenet az első profil. A helyi import kizárólag helyi üzemmódban érhető el.

A Jetsonon a Media előkészítése után Node.js 22+ és egy elérhető Jellyfin kell a 127.0.0.1:8096 címen. A parent gyökeréből futtasd az alábbiakat.

```bash
bash infrastructure/jetson-media/setup.sh jellyfin
systemctl --user status home-control-jellyfin
```

A 8790-es port belső. A desktop a szokásos 8780-as API-alagutat használja. A Media kulcsának cseréjekor ismételd meg a telepítést. Az LG alkalmazás és a külső böngésző közvetlenül elérhető Jellyfin-címet igényel. Ha ez már rendelkezésre áll, a ~/.config/home-control/jellyfin.env fájlban állítsd be a HC_JELLYFIN_PUBLIC_URL változót a helyi szerver eredetére (protokoll, gépnév vagy IP, port, útvonal nélkül), majd indítsd újra a szolgáltatást. A telepítés nem teszi elérhetővé a Jellyfint a hálózaton.

Szerveres módban külön Gyorskapcsolat kell. A PC-n mentett tokenek nem kerülnek át. A Jetsonon a ~/.local/share/home-control/media/jellyfin/profiles könyvtár kliensenkénti munkameneteket tartalmaz. Ezek titkosítatlan, csak a tulajdonosnak olvasható fájlok. Kezeld a mentésüket titokként. A profilválasztó nem kér PIN-t. Csak megbízható eszközön köss hozzá több fiókot.

A helyi próba és a szimulált HTTP-integráció nem helyettesíti a valódi Jetson és LG lejátszás ellenőrzését.

## Távoli médiatár és import

A Jetsonon a ~/.config/home-control/jellyfin.env fájlban add meg a ténylegesen csatolt lemez meglévő célmappáit. Csak a használt típusokat állítsd be. Például

```dotenv
HC_LIBRARY_MOVIES=/mnt/media/Movies
HC_LIBRARY_SERIES=/mnt/media/Series
HC_LIBRARY_MUSIC=/mnt/media/Music
```

A Media folyamatnak írási jog kell. A mappákat a Jellyfinben is vedd fel, és a Jellyfin ugyanazon Linux-felhasználóként olvassa a fájlokat, mert a szolgáltatás privát jogosultságokkal hozza létre őket. A céllemezen hard link támogatás szükséges. A beállítások módosítása után a systemctl --user restart home-control-jellyfin paranccsal indítsd újra a szolgáltatást.

A távoli tárhely és import Jellyfin-adminisztrátori profilhoz kötött. A desktop a kiválasztott fájlokat 512 KiB-os részekben küldi az API-n keresztül. A szerver a véglegesítés előtt összeveti a méretet és a SHA-256 ellenőrzőösszeget. Meglévő célfájlt nem ír felül. A PC-s forrás megmarad. A Jellyfin frissítését a Media kezdeményezi.

Megszakításkor a folyamatban lévő fájlt újra ki kell választani. A futó szolgáltatás fél óra tétlenség után takarítja el a félbemaradt feltöltést. Szerverleállás után rejtett .partial fájl maradhat. Újrapróbálás előtt ellenőrizd a már elkészült fájlokat.
