# Jetson felügyelet és privát Jellyfin

A [szolgáltatás forrása](../../services/monitor/README.md) külön Git submodule. Telepítés előtt a parent gyökerében futtasd a `git submodule update --init --recursive` parancsot.

A Windows PC-n csak a Home Control és az SSH-kliens kell. A következő telepítési lépések a Jetson ARM64 Linux rendszerére vonatkoznak. A monitor Python 3 standard könyvtárat használ. Nem kap Docker socketet, nem indít vagy állít le konténereket.

## Állapotfigyelés

A [letöltések előkészítése](../jetson-downloads/README.md) után ugyanazzal a normál felhasználóval lépj be a Jetsonra. Az infrastructure/jetson-monitor könyvtárból futtasd az alábbiakat.

    bash setup.sh monitor
    systemctl --user status home-control-monitor
    curl -fsS http://127.0.0.1:8765/status

A felhasználói szolgáltatás bejelentkezés nélkül is futhat, ha engedélyezed a felhasználónak a lingering funkciót a Jetsonon a `sudo loginctl enable-linger "$USER"` paranccsal. A telepítés csak a lemez útvonalát és azonosítóját olvassa ki a letöltések .env fájljából. Lemezcsere után ismételd meg a monitor telepítését.

Távoli módban a desktop a [központi API alagútját](../jetson-api/README.md) használja. Helyi módban a [közvetlen importhoz párosított desktop](../../clients/desktop/docs/jellyfin-lan.md) a jetson SSH-aliason keresztül kéri le az állapotot. A 8765-ös port mindkét esetben a Jetsonon marad.

Ha a Jellyfin HDD már be van állítva, a letöltési szolgáltatások nélkül is telepítheted a Monitort. A parent gyökeréből futtasd az alábbi parancsokat. A Jetsonon a curl és a Python 3 szükséges. A volume.env fájlba csak a csatolási pont és a kötet UUID-je kerül.

    ssh jetson 'mkdir -p ~/.config/systemd/user ~/.config/home-control ~/.local/share/home-control'
    scp services/monitor/monitor.py jetson:.local/share/home-control/
    scp infrastructure/jetson-monitor/home-control-monitor.service jetson:.config/systemd/user/
    ssh jetson 'grep -E "^MEDIA_(UUID|MOUNT)=" /etc/home-control-media.env > ~/.config/home-control/volume.env && systemctl --user daemon-reload && systemctl --user enable --now home-control-monitor'

A Szerver lap 15 másodpercenként frissül. A GPU-terhelés a JetPack és az elérhető érzékelők függvénye. A hőmérséklet a legmelegebb elérhető hőzóna. A szolgáltatásoknál helyi TCP-kapcsolatot vizsgálunk a 8096, 8080 és 5055 portokon, a lejátszás és a hitelesítés külön tesztelendő. A monitor leállítása a Jetsonon a `systemctl --user disable --now home-control-monitor` paranccsal történik.

## Mobilnet a Jetsonon futó Jellyfinhez

A PC jelenlegi Jellyfinjét ez nem költözteti át. A Jetsonon futó Jellyfinnek a 127.0.0.1 címen a 8096-os porton kell válaszolnia. A kliens mobilneten a Jetsonhoz kapcsolódik, a Windows gép kikapcsolható.

1. Telepítsd a Jetsonon a [hivatalos Linux-klienst](https://tailscale.com/kb/1031/install-linux), majd a `sudo tailscale up` paranccsal jelentkezz be. A telefon Tailscale kliensében ugyanazt a privát hálózatot válaszd.
2. Ellenőrizd a tailnet hozzáférési szabályait. Csak a kívánt felhasználók és eszközök érhessék el a Jetson 443-as TCP-portját. A Serve önmagában nem korlátozza az elérést egyetlen telefonra. A MagicDNS és HTTPS legyen engedélyezve. A tanúsítvány kiadásakor a gép DNS-neve bekerülhet nyilvános tanúsítványnaplókba.
3. A Jetsonon ebben a könyvtárban futtasd a `bash setup.sh mobile` parancsot. A parancs ellenőrzi a Jellyfin helyi válaszát és a Tailscale kapcsolatot. Meglévő Serve vagy Funnel konfiguráció esetén megáll. Kövesd a Tailscale által felajánlott HTTPS engedélyezési lépést, ha szükséges.
4. A `tailscale serve status` kimenetében ellenőrizd a privát HTTPS-címet. Ezt a Szerver oldalon is megtalálod, ha a monitor felhasználója látja a beállításokat. A telefonon kapcsold ki a Wi-Fit, hagyd bekapcsolva a Tailscale-t, add meg a HTTPS-címet a Jellyfinben, és próbálj elindítani egy videót. Tailscale nélkül a privát címnek elérhetetlennek kell lennie.
5. Az itt létrehozott átirányítás leállításához a Jetsonon futtasd a `sudo tailscale serve --https=443 off` parancsot.

A [Tailscale Serve](https://tailscale.com/kb/1242/tailscale-serve) nem igényel publikus routeres portnyitást. Ne kapcsolj be Funnelt. A monitor és a qBittorrent felülete nem kerül erre az átirányításra.
