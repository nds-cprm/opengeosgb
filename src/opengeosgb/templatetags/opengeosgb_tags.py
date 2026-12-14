from functools import lru_cache

from allauth.socialaccount.adapter import get_adapter
from django import template
from django.contrib.staticfiles import finders
from django.templatetags.static import static
from django.utils.translation import to_locale

register = template.Library()

FLAG_PATH = "opengeosgb/img/flags/{}.png"


@lru_cache(maxsize=None)
def _flag_url(language_code):
    path = FLAG_PATH.format(language_code)
    # só monta a URL se a imagem existir: com o storage de manifesto (DEBUG=False e
    # CACHE_BUSTING_STATIC_ENABLED), {% static %} de um arquivo ausente levanta erro e quebraria o menu
    return static(path) if finders.find(path) else ""


@register.simple_tag
def language_flag(language_code):
    """URL da bandeira do idioma (static/opengeosgb/img/flags/<código>.png), ou "" se não houver imagem."""
    return _flag_url(str(language_code or "").lower())


@register.simple_tag(takes_context=True)
def get_remaining_social_providers(context, user):
    """Provedores sociais configurados (SocialApp) que o usuário ainda não conectou.

    Substitui o get_other_social_providers do GeoNode (socialaccount_extra), que devolve as classes do
    registry do allauth: o template do Django chama a classe ao resolver provider.id, a chamada falha sem
    argumentos e o id vira "", e o {% provider_login_url "" %} levanta SocialApp.DoesNotExist (erro 500 em
    /account/3rdparty/). Aqui vêm as instâncias do adapter, uma por SocialApp. O SocialAccount grava em
    provider o sub_id da instância: o provider_id da app (ex.: "govbr", "cprm") ou, sem ele, o id da classe.
    """
    request = context.get("request")
    connected = set()
    if user is not None and user.is_authenticated:
        connected = set(user.socialaccount_set.values_list("provider", flat=True))
    return [p for p in get_adapter(request).list_providers(request) if p.sub_id not in connected]


@register.filter
def language_code_label(language_code):
    """Código do idioma no formato de exibição: "es-es" -> "es-ES", "pt-br" -> "pt-BR" (usado sem bandeira)."""
    return to_locale(str(language_code or "")).replace("_", "-")
