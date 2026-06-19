# poc-osrm-arm64

Immagine Docker **OSRM (osrm-backend v5.27.1) compilata nativa per linux/arm64**.

L'immagine ufficiale `osrm/osrm-backend` è solo amd64; questa la compila da sorgente
per arm64 (es. Oracle Ampere) tramite GitHub Actions su runner ARM nativo, e la
pubblica su GHCR.

Repo pubblico **dedicato alla sola build OSRM**: contiene solo `Dockerfile` + workflow,
nessun dato applicativo o credenziale.

## Uso
```bash
docker pull ghcr.io/phdevpro/poc-osrm-arm64:latest
```
Binari in `/usr/local/bin` (osrm-extract/partition/customize/routed), profili in `/opt`
(`/opt/car.lua`). Pipeline MLD:
```
osrm-extract -p /opt/car.lua /data/x.osm.pbf
osrm-partition /data/x.osrm
osrm-customize /data/x.osrm
osrm-routed --algorithm mld /data/x.osrm
```
