# Banco de dados (PostgreSQL 17)

O padrão do projeto é `POSTGRES_BASE_IMAGE_VERSION=17` (postgis `17-3.4`, sobre `imresamu/postgis:17-3.4-alpine3.22`). A versão major precisa ser a mesma que inicializou o volume `<COMPOSE_PROJECT_NAME>-dbdata`. Se não for, o container `db` reinicia em loop com `database files are incompatible with server` (`initialized by PostgreSQL version 15`). Volumes antigos, criados com a imagem `geonode/postgis:15-3.5-latest`, estão no PG 15. Para migrar um desses volumes para o 17, use dump e restore (exemplo com Podman; com Docker os comandos são os mesmos):

```bash
P=<COMPOSE_PROJECT_NAME>
# 1. cópia de segurança do volume
podman volume create $P-dbdata-pg15-backup
podman run --rm -v $P-dbdata:/from:ro -v $P-dbdata-pg15-backup:/to alpine cp -a /from/. /to/
# 2. dump com um PostgreSQL 15 temporário sobre o volume; o arquivo fica no volume dbbackups.
#    A geonode/postgis:15-3.5-latest só existe para amd64 (nativa em amd64, emulada em arm64), e o
#    dump SQL não depende de arquitetura
geonode-docker stop db
podman run -d --name pgmig15 --platform linux/amd64 -v $P-dbdata:/var/lib/postgresql/data \
  -v $P-dbbackups:/pg_backups docker.io/geonode/postgis:15-3.5-latest
podman exec pgmig15 pg_dumpall -U postgres -f /pg_backups/migracao-pg15-para-pg17.sql
podman rm -f pgmig15
# 3. volume novo no 17 (o geonode.sh da imagem cria os papéis e os bancos vazios) e restore
geonode-docker rm -f db && podman volume rm $P-dbdata
geonode-docker up -d db
geonode-docker exec db psql -U postgres -d postgres -q -f /pg_backups/migracao-pg15-para-pg17.sql
```

No restore, os erros "already exists" de papéis, bancos e dos schemas `topology` e `tiger` são esperados, porque a imagem nova já os cria. Depois do restore, compare as contagens de tabelas e de `base_resourcebase` com as do banco antigo. O PostGIS cai de 3.5 para 3.4 (`CREATE EXTENSION` não fixa a versão), o que não afetou os dados na migração do ambiente de desenvolvimento. O dump fica no volume `dbbackups` e contém os hashes de senha dos papéis: apague-o, junto com o volume de backup, depois de validar a migração.

O teste da migração do ambiente de desenvolvimento e o do volume entre arquiteturas estão no [Registro de testes](registro-de-testes.md).
