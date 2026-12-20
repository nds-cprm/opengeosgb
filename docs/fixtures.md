# Fixtures do projeto

`src/fixtures/opengeosgb/` contém licenças e regiões do Brasil, além do tesauro `labels-i18n.rdf` (rótulos pt do editor de metadados do GeoNode: títulos e descrições dos campos como sobrescritas `<campo>__ovr`/`<campo>__descr__ovr`, e mensagens `metadata_*` do editor). Ele não é carregado automaticamente; para carregar ou atualizar em um ambiente:

```bash
geonode-docker exec django python manage.py thesaurus load -i labels-i18n \
  -f /usr/src/project/fixtures/opengeosgb/labels-i18n.rdf --action update   # use --action create na primeira carga
```

O editor guarda os rótulos em cache, mas invalida o cache sozinho quando o tesauro muda, então não é preciso reiniciar.

O arquivo `opengeosgb-flatpages.json` traz as flatpages institucionais: Sobre/About e Política de cookies/Cookie policy, ids 10 a 13. Os ids são fixos porque os endereços das imagens (`/uploaded/flatpages/<id>/…`) dependem deles. Carregar o fixture sobrescreve flatpages que já tenham esses ids. As páginas Sobre (10) e About (12) ainda têm o texto de exemplo do editor e usam as imagens `/uploaded/flatpages/10/faixas-geologicas.png` e `/uploaded/flatpages/12/geological-bands.png`, que deveriam estar em `flatpages_media/<id>/`. Essa pasta nunca foi versionada, então o `cp` abaixo falha e as imagens só existem onde foram enviadas (pendência "Conteúdo e imagens das páginas Sobre/About" do `CLAUDE.md`). Para carregar em um ambiente:

```bash
geonode-docker exec django python manage.py loaddata /usr/src/project/fixtures/opengeosgb/opengeosgb-flatpages.json
geonode-docker exec django bash -c 'mkdir -p /mnt/volumes/statics/uploaded/flatpages && cp -r /usr/src/project/fixtures/opengeosgb/flatpages_media/* /mnt/volumes/statics/uploaded/flatpages/'
```

Para regerar o fixture depois de editar as páginas: `python manage.py dumpdata flatpages.flatpage --pks 10,11,12,13 --indent 2`, copiando também as pastas `uploaded/flatpages/10` e `12` para `flatpages_media/`.

O `opengeosgb-legacy-menu.json` (seção "Serviços legados do GeoSGB" da home) está comentado em `PROJECT_FIXTURES`, no `settings.py`, e não é carregado.
