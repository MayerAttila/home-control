# LG TV a Jetsonról

A Jetson és az LG legyen ugyanazon az otthoni hálózaton. A hálózatnak támogatnia kell az eszközfelderítéshez szükséges multicastot és a Wake-on-LAN csomagokat. A tévén legyen engedélyezve a hálózati bekapcsolás.

Telepítsd a [Media](../jetson-media) modult, majd Node.js 22.12+ és npm mellett normál felhasználóként futtasd a parent gyökeréből a következő parancsokat.

```bash
git submodule update --init --recursive
bash infrastructure/jetson-devices/setup.sh up
bash infrastructure/jetson-api/setup.sh up
systemctl --user status home-control-devices home-control-api
```

A telepítő létrehozza a privát devices.env fájlt a ~/.config/home-control könyvtárban. A devices-media.env kizárólag a Media belső kulcsát kapja meg. Ennek cseréjekor ismételd meg a telepítést. A 8791-es portot hagyd belső használatra. A desktop a [központi API](../jetson-api) kapcsolatát használja.

A PC-n a HC_MODE=local megtartja a helyi párosítást. HC_MODE=remote esetén az első párosítást bekapcsolt tévével indítsd a Kapcsolat ellenőrzése gombbal, és hagyd jóvá az LG képernyőjén. A Jetson saját kulcsot tárol. A PC-n futó Miracast és a PC-s fájlmegosztás továbbra is igényli a PC-t. A hálózati szolgáltatás az LG-vezérlést önállóan is kiszolgálja.

A tesztkörnyezet a `bash infrastructure/jetson-devices/setup.sh check-source` paranccsal ellenőrizheti a modul meglétét telepítés nélkül.
