# Registro de testes

Testes manuais feitos durante o desenvolvimento, com a data, o ambiente e o resultado. As regras e a configuração que saíram deles estão no `CLAUDE.md` e nos outros documentos de `docs/`; aqui fica a evidência. Ao repetir um teste, acrescente a nova data e o resultado, sem apagar os anteriores.

## Proxy externo (HAProxy em `mode http`)

**26/11/2026, HAProxy descartável na rede do compose.** A configuração foi testada nos dois modos: nginx em HTTP e nginx em TLS com `verify required`. Passaram:
- páginas, estáticos, GeoServer e API;
- redirecionamentos em https;
- IP real do cliente, com o cabeçalho forjado descartado;
- POST do login, com e sem `EXTERNAL_PROXY_ENABLED`.

O teste foi repetido no mesmo dia com o stack sem root e somente leitura, e passou nos dois modos. O GeoServer também registrou o IP real do cliente, conferido pela API do módulo de monitoramento.

**`EXTERNAL_PROXY_ENABLED` e o uWSGI.** Direto na porta 8000 do Django, o login passa com `X-Forwarded-Proto: https` e falha com 403 "Origin checking failed" sem o cabeçalho, mesmo com `EXTERNAL_PROXY_ENABLED=False`. Com `http-socket`, o próprio uWSGI define o esquema da requisição pelo `X-Forwarded-Proto`.

**`GEOSERVER_TRUSTED_PROXIES` com a sub-rede do container (26/11/2026).** A sub-rede inclui o gateway. Quem chega pela porta 8080 publicada passa pelo gateway e é tratado como proxy confiável: no Docker, o próprio host; conforme o motor (Docker ou Podman sem root), também clientes externos. Por isso a 8080 deixou de ser publicada no `docker-compose.opengeosgb.yml`.

## nginx: downloads e uploads grandes

**27/11/2026, quatro anexos diferentes de 424 MB, baixados a 2 MB/s.**
- Com 32 downloads simultâneos, o worker do uWSGI ficou preso em média 11 s com o temporário em disco, contra 25 s sem ele (o tempo todo do cliente).
- Com 130 downloads sem o temporário e sem limite por IP, os 128 workers lotaram, e a home chegou a 24 s. Com o limite de 8 por IP, foram 122 respostas 429, e a home não passou de 0,17 s.
- `aio threads` não ajudou e ficou de fora.

**Arquivos de 2 GB.**
- Os downloads, testados um a um, conferiram o hash.
- 2 GB enviados ao GeoServer pelo nginx, com e sem chunked, não ocuparam o `/tmp` (`proxy_request_buffering off`).
- Na rota do Django, com o limite do GeoNode aumentado só para o teste (`UploadSizeLimit`), 2 GB passaram pelo nginx em 12 s, também sem ocupar o `/tmp`.

**GeoTIFF real de 1,68 GB** (20000×20000, RGB, com overviews). O caminho completo funcionou sem ocupar o `/tmp`: upload pelo importador, publicação, download do original (zip, conferido byte a byte), WMS e recorte pelo WCS. Duas exceções:
- o WCS do raster inteiro, que é o link "GeoTIFF" do GeoNode, falha por causa do limite de leitura do WCS no GeoServer (cerca de 586 MB);
- o importador deixa a cópia do upload em `uploaded/tmp*/`, mesmo depois de o recurso ser apagado.

**Buffers.**
- Com `proxy_buffers 8 16k` na rota do Django (padrão 4/8 KB), o download pelo nginx foi de cerca de 545 para 760 MB/s, perto dos 800 MB/s direto no uWSGI.
- No `/geoserver`, buffers maiores deixaram o download cerca de 12% mais lento, por isso ficou o padrão.
- Os uploads têm a mesma velocidade pelo nginx e direto.

**Observações.**
- Upload chunked (sem `Content-Length`) não funciona no Django, nem direto no uWSGI: ele recebe o corpo vazio.
- Um arquivo só de zeros deixa o parser multipart do Django em cerca de 1,3 MB/s, com 100% de CPU, até o `harakiri`. Para testar upload, use dados aleatórios.

## Arquitetura e banco de dados

**23/11/2026, volume do PostgreSQL 17 entre arquiteturas.** Um volume `dbdata` do PG 17 criado em amd64 abriu sem problema no postgis arm64. A leitura completa das tabelas e o `bt_index_check` de todos os índices btree não acusaram erro.

**23/11/2026, migração do PG 15 para o 17.** O ambiente de desenvolvimento foi migrado pelo procedimento de dump e restore de [Banco de dados](banco-de-dados.md). A queda do PostGIS de 3.5 para 3.4 não afetou os dados.

## Segredos e credenciais

**27/11/2026, segredos nos logs, stack de dev** (imagem reconstruída, django e celery recriados). Antes da correção, os logs tinham 12 nomes de variáveis sensíveis distintos e 12 URLs com senha. Depois dela, o `docker logs` do django (4681 linhas) e do celery (90 linhas) não trazia nenhum nome `*PASSWORD*`, `SECRET*`, `*API_KEY`, `*TOKEN` ou `DATABASE_URL`/`GEODATABASE_URL`, nem URL com `usuário:senha@`. A conferência foi feita só por nomes e contagens, sem exibir valores:

```bash
docker logs <container> 2>&1 | grep -a -o -E '\b[A-Z][A-Z0-9_]*(PASSWORD|SECRET|API_KEY|TOKEN|DATABASE_URL)[A-Z0-9_]*=' | sort | uniq -c
```

**27/11/2026, imagem publicada `ghcr.io/nds-cprm/opengeosgb-geonode:1.0.0`** (depois do push forçado da tag `v1.0.0`). Primeiro boot completo num stack descartável (db, redis, memcached e geoserver novos), com o django e o celery da imagem, sem o bind mount de `./src`, sem root e somente leitura.
- O django passou por `update`, `migrations`, `prepare`, `fixtures`, `initialized`, `updateadmin` e `statics` e subiu o uWSGI; o celery subiu com o `celery-cmd`.
- Nos logs (1071 e 118 linhas), não apareceu nenhum nome sensível, nenhuma URL com senha, nenhum dos valores de 9 variáveis sensíveis e nenhum traceback.
- Não coberto: o caminho com `INVOKE_LOG_STDOUT=false` (log em `/tmp/invoke.log`).

**12/12/2026, credenciais no `/tmp`** (imagem local `cred`, stack do `./opengeosgb-tests`, dois boots).
- smoke OK;
- nos dois boots, nenhum fixture ficou no `/tmp`;
- `.override_env` com permissão 600, 16 linhas e nenhuma senha;
- a aplicação OAuth do GeoServer e o superusuário `admin` foram criados.

## Settings

**12/12/2026, `local_settings.py` unificado no `settings.py`** (`d6a4d39`). As settings carregadas na imagem 1.0.0 saíram idênticas antes e depois da mudança. Com a imagem `devel` desse commit no minikube, pelo chart geonode-helm (item 29), funcionaram:
- o complemento num Secret;
- o django e o celery com `opengeosgb.local_settings`;
- as settings do projeto preservadas;
- o backup pelo CronJob.

Com a imagem 1.0.0, o complemento do chart não funciona: o `settings.py` antigo importa o `local_settings`, o import fica circular, e o django não sobe (`NameError: SITEURL`).

## Atualizações de dependências

Testes do GeoNode pelo `./opengeosgb-tests`. No grupo `main`, 27 casos falham desde 25/11/2026: 13 falhas e 14 erros, todos vindos das customizações do projeto:
- facet de escala;
- handlers de metadados;
- catálogo ISO 19115-3;
- formulários do allauth.

Destes, 16 são dos testes do provider `geonode_openid_connect`, em que o login social não cria o usuário. Uma atualização passa quando não acrescenta falhas a esse conjunto.

| Data | Mudança | Resultado |
|---|---|---|
| 25/11/2026 | Pillow 12.1.1 → 13.0.0 | `smoke` e `main` sem falha ligada ao Pillow; as miniaturas passaram. |
| 12/12/2026 | Django 5.2.20 e PyJWT 2.14.0 | Mesmas 27 falhas. |
| 13/12/2026 | PyJWT 2.8.0 → 2.14.0 | Build com o smoke test ok. `smoke` 43 OK; `main` 750 testes, as mesmas 13 falhas e 14 erros. O `test_wrong_id_token_claim_values` do provider OIDC, que passa pelo `jwt.decode` do GeoNode, passa. |
| 13/12/2026 | urllib3 2.6.3 → 2.8.0 e cryptography 47.0.0 → 50.0.2, juntos | Build com o smoke test ok. `smoke` 43 OK; `main` 750 testes, as mesmas 13 falhas e 14 erros. Um token Fernet cifrado com a 47 (senhas de serviços remotos) é decifrado na 50.0.2; PyJWT RS256 e jwcrypto funcionam. Não testados: serviço remoto e harvesting reais. |
