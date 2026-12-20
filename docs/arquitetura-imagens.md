# Arquitetura das imagens (amd64 e arm64)

O stack roda na arquitetura nativa do host: amd64 (Linux x86_64) ou arm64 (por exemplo, Mac com Apple Silicon e Podman). Confira com `uname -m`. O `docker-compose.opengeosgb.yml` não define `platform` nem `TARGETPLATFORM`: a imagem do django é construída na arquitetura do host, e as prontas são multiarquitetura, com o `pull` baixando a variante do host.

| Imagem | Origem | Base | amd64 | arm64 |
|---|---|---|---|---|
| `django`, `celery` | `ghcr.io/nds-cprm/opengeosgb-geonode` (GitHub Actions, multiarquitetura) ou build local (tag `local`) | `docker.io/ndscprm/geonode-base:ubuntu-24.04-pg17` | sim | sim |
| `geonode` (nginx) | `ghcr.io/nds-cprm/opengeosgb-nginx` (geonode-docker, multiarquitetura) | `docker.io/nginx/nginx-unprivileged:<versão>-alpine` | sim | sim |
| `geoserver` | `ghcr.io/nds-cprm/opengeosgb-geoserver` (geonode-docker, multiarquitetura) | `docker.io/library/tomcat:9.0.123-jdk17-temurin-jammy` | sim | sim |
| `letsencrypt` | `ghcr.io/nds-cprm/opengeosgb-letsencrypt` (geonode-docker, multiarquitetura) | `docker.io/library/alpine` | sim | sim |
| `db` (postgis) | `ghcr.io/nds-cprm/opengeosgb-postgis` (geonode-docker, multiarquitetura) | `docker.io/postgis/postgis:<pg>-<postgis>-alpine` (amd64) e `docker.io/imresamu/postgis:<pg>-<postgis>-alpine3.22` (arm64) | sim | sim |
| `memcached`, `redis`, `mailserver` | imagens oficiais | — | sim | sim |

As colunas amd64 e arm64 dizem se a variante é publicada.

**PostGIS em arm64.** A imagem oficial `postgis/postgis` só existe para amd64. Por isso o workflow do geonode-docker constrói a variante arm64 da `opengeosgb-postgis` sobre a `docker.io/imresamu/postgis`, uma build multiarquitetura da mesma imagem. O `pull` baixa a variante do host, sem nenhuma configuração aqui.

Em 23/11/2026, um volume `dbdata` do PG 17 criado em amd64 abriu sem erro no postgis arm64, conferido com a leitura completa das tabelas e o `bt_index_check` de todos os índices btree. Mesmo assim, copie o volume antes de trocar a arquitetura.

**Imagem publicada.** A imagem do django e do celery, `ghcr.io/nds-cprm/opengeosgb-geonode`, é publicada pelo GitHub Actions como um manifesto multiarquitetura (amd64 e arm64). O `docker pull` (ou `podman pull`) baixa a variante do host, sem precisar de `--platform`.
- Cada arquitetura é construída num runner nativo do GitHub (`ubuntu-24.04` e `ubuntu-24.04-arm`), sem emulação, sobre a variante da base com a mesma arquitetura.
- Só é publicada a variante pg17 da base.
- O Trivy só verifica a variante amd64.

As outras imagens do stack (nginx, geoserver, postgis, letsencrypt) são publicadas pelo [nds-cprm/geonode-docker](https://github.com/nds-cprm/geonode-docker), também como manifestos multiarquitetura. Para conferir as arquiteturas de uma tag publicada:

```bash
docker buildx imagetools inspect ghcr.io/nds-cprm/opengeosgb-geonode:1.0.0
```

Ver também [Versões e imagens publicadas](versoes-e-publicacao.md).

**Forçar outra arquitetura.** Com o Docker, defina `platform: linux/<arch>` no serviço, num override local. Fora da arquitetura nativa, a imagem roda emulada (QEMU), bem mais lenta. O `podman compose` delega ao `docker-compose` e, nesse caminho, ignora o `platform` na build. No Podman, construa a imagem do django à parte com `podman build --platform linux/<arch>`; as prontas são baixadas com `podman pull --platform linux/<arch> <imagem>`.

Se uma imagem já baixada estiver na arquitetura errada, baixe-a de novo com `podman pull --platform linux/<arch> <imagem>` (ou `docker pull`). Um `podman run --platform linux/amd64` com uma tag local também pode substituir essa tag pela de outra arquitetura. Nesse caso, rode `geonode-docker pull <serviço>` (ou, para o django, `geonode-docker build django`) de novo.

Para conferir a arquitetura de uma imagem: `podman image inspect <imagem> --format '{{.Architecture}}'` (ou `docker image inspect`).

**Tags das imagens do geonode-docker.** As imagens de nginx, geoserver, postgis e letsencrypt são publicadas pelos workflows do `nds-cprm/geonode-docker` (`.github/workflows/docker-image.yml`, com `lint.yml` e Trivy). A tag é a versão do software embarcado, por exemplo `nginx` 1.31.10, `geoserver` 2.28.6, `postgis` 17-3.4 e `letsencrypt` 5.6.0, sem `latest` nem tags git. Um push no branch republica a mesma tag: nos ambientes, faça o `pull` só numa atualização planejada.
