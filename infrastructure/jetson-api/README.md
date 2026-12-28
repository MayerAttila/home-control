# Központi API

A [home-control-api](../../services/api/README.md) a Media és a Monitor előtt fut. A desktop átállítása külön fázis. Az API indítása nem változtat a meglévő klienseken.

## Ellenőrzés Jetson nélkül

A parent gyökeréből, Python 3.11+ környezetben, szabad 8787-es és 8765-ös helyi portokkal futtasd. A teszt idejére zárd be az ezeket használó SSH-alagutakat. A próba valódi HTTP-kezelőkkel, tesztmetrikákkal és memóriabeli adatbázissal fut. Nem tölt le médiát.

```powershell
git submodule update --init --recursive
python -m venv services/api/.venv
services/api/.venv/Scripts/python.exe -m pip install -r services/api/requirements.txt
services/api/.venv/Scripts/python.exe -m unittest discover -s services/api
services/api/.venv/Scripts/python.exe -B infrastructure/jetson-api/test_stack.py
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
