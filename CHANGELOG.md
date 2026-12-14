# Mudanças do OpenGeoSGB

As versões seguem o `version` do `src/pyproject.toml` e as tags `vX.Y.Z`. Cada versão publicada tem a imagem `ghcr.io/nds-cprm/opengeosgb-geonode:X.Y.Z` e notas completas, com os passos de atualização, na [release do GitHub](https://github.com/nds-cprm/opengeosgb/releases). Aqui fica o resumo.

## 1.0.3 (14/12/2026)

GeoNode 5.0.3. [Notas da release](https://github.com/nds-cprm/opengeosgb/releases/tag/v1.0.3).

- **Página de contas sociais do perfil (`/account/3rdparty/`) sem erro 500.** Com qualquer provedor social configurado (Google, ORCID, gov.br), a página quebrava com `SocialApp.DoesNotExist`. É um bug do GeoNode, que existe também no `5.0.x` e no `master`: a tag `get_other_social_providers` devolve as classes de provedor do allauth, e não instâncias, e no template `provider.id` vira `""`. A nova tag `get_remaining_social_providers` (`opengeosgb_tags`) devolve uma instância por SocialApp configurada, sem as que o usuário já conectou. Ela é usada pelos overrides de `socialaccount/connections.html` e `socialaccount/snippets/remaining_providers_list.html`. Com isso, o título "Adicionar conta de terceiros" também some quando todos os provedores já estão conectados. Proposta para o upstream: item G16 de [`docs/AVALIACAO_PARA_PR.md`](docs/AVALIACAO_PARA_PR.md).

## 1.0.2 (14/12/2026)

GeoNode 5.0.3. Muda só o Celery. [Notas da release](https://github.com/nds-cprm/opengeosgb/releases/tag/v1.0.2).

- **Papéis do Celery separáveis (`CELERY__ROLE`):** `all` (padrão, os três processos no mesmo container), `beat`, `worker` ou `harvester`. É usado pelo `services.celery.splitRoles` do chart geonode-helm.
- **O Celery passa a receber o SIGTERM** e termina as tarefas em andamento antes de sair. O beat também grava o `celerybeat-schedule` a cada parada.
- **Pidfile do beat opcional** (`CELERY__BEAT_PIDFILE` vazio).
- **Override do compose `docker-compose.celery-split.yml`**, que separa o Celery em três containers.

## 1.0.1 (14/12/2026)

GeoNode 5.0.3. [Notas da release](https://github.com/nds-cprm/opengeosgb/releases/tag/v1.0.1).

- **Segurança:** Django 5.2.20, PyJWT 2.14.0, urllib3 2.8.0 e cryptography 50.0.2 por override, e a imagem base com a `libc6` corrigida. Credenciais fora do `/tmp`: a task `cleanup` apaga os fixtures do OAuth2 e do admin a cada boot.
- **`local_settings.py` unificado no `settings.py`.** O complemento opcional passa a ser o `local_settings.py.sample`, com `DJANGO_SETTINGS_MODULE=opengeosgb.local_settings`.
- **Crons do uWSGI desativados.** As tarefas agendadas passam para CronJobs do Kubernetes.
- **Correções:** o `.override_env` não cresce mais a cada boot; saiu o loop de resolução do hostname `geonode` na task `update`; saiu o suporte ao Haystack.
- **Bandeiras na seleção de idiomas.**

## 1.0.0 (27/11/2026)

Primeira versão publicada, sobre o GeoNode 5.0.3. [Notas da release](https://github.com/nds-cprm/opengeosgb/releases/tag/v1.0.0).

- Catálogo CSW em ISO 19115-3, só com recursos aprovados e publicados.
- Campo "Escala" no editor, no painel de informações, no XML e num filtro do catálogo.
- Página de metadados própria.
- Login com Google, ORCID e gov.br, com reCAPTCHA opcional.
- Páginas institucionais (flatpages) e aviso de cookies (LGPD) com o Google Tag Manager só depois do aceite.
- Ações em lote no admin para aprovar e publicar recursos.
- Traduções em português do GeoNode, do MapStore e do allauth.
- Imagem sem root e com filesystem somente leitura. Segredos fora dos logs.
