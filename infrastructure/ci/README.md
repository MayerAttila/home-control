# Home Control ellenőrzés és kiadás

A parent a hat rögzített submodule-commitot együtt ellenőrzi main push, pull request, v* tag és kézi indítás esetén. Egy különálló szolgáltatás push után frissítsd a parent referenciáját is. A workflow csak olvasási jogosultságot kap.

## Tiszta Windows-másolat

A parent gyökeréből, Node 24, Python 3.13 és Chrome mellett futtasd. Az --install újratelepíti az npm függőségeket, ezért futó dev szerver mellett hagyd el, ha már telepítetted a csomagokat.

```powershell
git submodule update --init --recursive
python -m venv services/api/.venv
$env:PYTHON = (Resolve-Path services/api/.venv/Scripts/python.exe).Path
& $env:PYTHON -m pip install -r services/api/requirements.txt
& $env:PYTHON -B infrastructure/ci/verify.py --install
```

A `--quick` a verziókat, a generált klienst, a desktop buildet és az egységteszteket ellenőrzi. A teljes teszt ideiglenes helyi szervereket használ. A 8765 és 8787 port legyen szabad. A szolgáltatások HTTP-tesztjeihez valódi tévé és API-kulcs nem szükséges.

Linuxon a `bash infrastructure/ci/jetson.sh` szintaxist, forrásokat, lemezvédelmet és a két ARM64 Compose-konfigurációt ellenőrzi szimulált beállításokkal. Docker nélkül a `--scripts-only` kapcsoló használható. A Docker Compose ellenőrzés nem indít konténert. Az API, a Media, a Devices és a Monitor továbbra is a saját systemd telepítőjét használja.

## API és naplók

API-változás után a fenti PYTHON beállítással futtasd a `node infrastructure/ci/client.mjs` parancsot. A frontendben commitold a src/api/generated.ts fájlt. A generátor az OpenAPI leírásból típusokat és fix útvonalú JSON-metódusokat készít. A bináris feltöltés, a videó és a speciális adapterek külön maradnak. A CI újragenerálás nélkül összehasonlítja a várt kimenetet a commitolt fájllal.

A hibás kérésekhez az API X-Request-ID fejlécet ad, és a belső HTTP-hívásokra is átviszi az azonosítót. A négy szolgáltatás HTTP-hibáit a request_id alapján keresd. A naplózást a HC_LOG_REQUESTS=1 minden kérésre kiterjeszti. A webes kliens az azonosítót a konzolon mutatja. A készüléknevek, kulcsok és a kérések tartalma nem részei a HTTP-naplóformátumnak.

## Kiadás

A VERSION és a két kliens package.json és package-lock.json verziója egyezzen. Mindkét kliens könyvtárában `npm version X.Y.Z --no-git-tag-version` használható. A parent kiadási címkéje vX.Y.Z. Az API saját OpenAPI-verziót használ. A szolgáltatások pontos állapotát a parent gitlinkjei rögzítik.

A `clients/desktop` mappában az `npm run package` helyben csomagol. Kiadáshoz konfigurálj megbízható Windows kódaláírást az electron-builder számára, és futtasd a `npm run package -- --config.forceCodeSigning=true` parancsot. Ellenőrizd az aláírást és az app-update.yml publisherName értékét. A stabil MayerAttila/home-control GitHub Release mellékletei a telepítő, a .blockmap és a latest.yml. Titkos kulcsot ne tölts fel. A CI sem kiadást, sem taget nem publikál.

Aláírt NSIS telepítés után az alkalmazás induláskor és hatóránként keres stabil frissítést. Az újraindítás előtt jóváhagyást kér. A kiadás végső próbájához két egymást követő, azonos kiadóval aláírt verzió kell.
