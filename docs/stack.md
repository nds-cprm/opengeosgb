# Repositórios e stack

## Repositórios relacionados

| Repositório | Papel |
|---|---|
| [`GeoNode/geonode`](https://github.com/GeoNode/geonode) (tag `5.0.3`) | Núcleo do GeoNode, sem fork, instalado via `src/requirements.txt`. Personalizações são feitas por override no app `opengeosgb`. |
| [`nds-cprm/geonode-docker`](https://github.com/nds-cprm/geonode-docker) (branch `unifica-opengeosgb`) | Dockerfiles e publicação das imagens de nginx, GeoServer, PostGIS e letsencrypt. O clone de trabalho fica em `./docker/`, fora do git deste repositório e do contexto de build (antes era o submódulo `docker/`, removido). É compartilhado com o geosdc (Defesa Civil de SC). |
| [`GeoNode/geonode-mapstore-client`](https://github.com/GeoNode/geonode-mapstore-client) | Frontend (React/MapStore). Os templates sobrescritos ficam em `src/opengeosgb/templates/geonode-mapstore-client/`. |
| [`GeoNode/geonode-project`](https://github.com/GeoNode/geonode-project) | Template de origem, útil para comparar com a versão upstream. |

## Stack

| Serviço | Imagem | Função |
|---|---|---|
| `django` | `ghcr.io/nds-cprm/opengeosgb-geonode`, publicada pelo GitHub Actions ou construída localmente do `Dockerfile` (tag `local`) | GeoNode (uWSGI, porta 8000) |
| `celery` | mesma imagem do `django` | Workers de tarefas assíncronas e harvesting |
| `geonode` | `ghcr.io/nds-cprm/opengeosgb-nginx` | nginx (portas 8080/8443 no container) |
| `geoserver` | `ghcr.io/nds-cprm/opengeosgb-geoserver` | GeoServer 2.28 sobre Tomcat 9 (Java 17), com as extensões `excel` e `geopkg-output` e as fontes do SGB. No primeiro boot, com o volume sem `global.xml`, a própria imagem extrai o data dir do GeoNode (não há mais o `data-dir-conf`) |
| `db` | `ghcr.io/nds-cprm/opengeosgb-postgis` | PostgreSQL + PostGIS |
| `letsencrypt` | `ghcr.io/nds-cprm/opengeosgb-letsencrypt` | Certificados (desativado: `replicas: 0`) |
| `memcached`, `redis` | oficiais | Cache e broker do celery |
| `mailserver` | `python:3.11-alpine` | SMTP de depuração (porta 1025), só para desenvolvimento |

As imagens de nginx, geoserver, postgis e letsencrypt vêm prontas do [nds-cprm/geonode-docker](https://github.com/nds-cprm/geonode-docker) (branch `unifica-opengeosgb`, compartilhado com o geosdc), publicadas no GHCR com a versão do software embarcado como tag (as do `.env`, `*_BASE_IMAGE_VERSION`), sem `latest`. Mudanças nelas são feitas naquele repositório: Dockerfiles, templates do nginx, extensões `excel`/`geopkg-output` e fontes do SGB no GeoServer, letsencrypt.

As tags do `.env` (`NGINX_BASE_IMAGE_VERSION`, `GEOSERVER_BASE_IMAGE_VERSION`, `POSTGRES_BASE_IMAGE_VERSION` e `POSTGIS_BASE_IMAGE_VERSION`, `LETSENCRYPT_BASE_IMAGE_VERSION`) precisam já estar publicadas. Para conferir sem login, peça um token anônimo em `https://ghcr.io/token?scope=repository:nds-cprm/opengeosgb-<imagem>:pull` e liste `https://ghcr.io/v2/nds-cprm/opengeosgb-<imagem>/tags/list`. Não ponha `GEOSERVER_VERSION` nem `POSTGIS_VERSION` no `.env`: ele é `env_file` de todos os serviços e sobrescreveria as variáveis homônimas das imagens.

O compose base (`docker-compose.yml`) é sempre combinado com o override `docker-compose.opengeosgb.yml`. Toda customização do stack vai no override; o arquivo base fica igual ao do template (o override troca as imagens dele pelas do GHCR e apaga os builds com `build: !reset null`).

### Celery em containers separados (opcional)

Por padrão, o container `celery` roda o beat, o worker comum e o worker de harvesting (`CELERY__ROLE=all`). O `docker-compose.celery-split.yml` separa os três, como o `services.celery.splitRoles` do chart geonode-helm:

```sh
geonode-docker -f docker-compose.celery-split.yml up -d
```

- **Containers:** `celery` (worker, `CELERY__ROLE=worker`), `celery-beat` e `celery-harvester`. Os dois novos herdam do `celery` a imagem, os volumes, o usuário e o `read_only`.
- **Sempre com o `-f`:** passe o arquivo também no `down`, `logs`, `ps` etc., senão o compose trata o beat e o harvester como órfãos.
- **Desligamento:** worker e harvester têm `stop_grace_period: 5m` para terminar as tarefas em andamento; o beat roda sem pidfile, porque o `/tmp` é compartilhado.
- **Imagem:** precisa do `celery-cmd` com `CELERY__ROLE`, ou seja, a `local` deste repositório ou a publicada 1.0.2 ou mais nova. Com uma imagem anterior, cada container subiria os três processos, com três beats.
- **`extends`:** o beat e o harvester estendem o `celery` do `docker-compose.opengeosgb.yml`, e não o serviço já combinado com o compose base, que o `extends` não enxerga.
- **Escala:** nunca escale o `celery-beat`, porque as tarefas periódicas rodariam uma vez por beat.
