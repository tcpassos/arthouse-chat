#!/bin/bash
# Open WebUI with the settings both chat images share. The caller gives, in the
# environment: DATA_DIR, HF_HOME, WEBUI_URL, WEBUI_SECRET_KEY and the first LLM connection
# (OPENAI_API_BASE_URL, OPENAI_API_KEY). Its arguments go to `open-webui serve`, but for a
# first one, --no-login=<hosts>: no account to sign in to, for the chat on one's own
# computer, which then answers only requests made to those hosts
# (patches/open-webui-hosts.py). An argument, so that no variable set on a pod does it.
# The extra calls to the LLM (titles, tags, follow-ups, autocomplete) are off: each one
# would push the chat's instructions out of a local LLM's cache.
# An access token lasts 12 hours, not the default 15 minutes: arthouse reads the pictures
# attached in the chat with the token the reply started with, and a reply that renders video
# can take longer than 15 minutes. Signing out still ends it at once.
login=(WEBUI_AUTH=True OPEN_WEBUI_ALLOWED_HOSTS=)
if [[ "${1:-}" == --no-login=?* ]]; then
    login=(WEBUI_AUTH=False OPEN_WEBUI_ALLOWED_HOSTS="${1#*=}")
    shift
fi
exec env \
    "${login[@]}" \
    ENABLE_OLLAMA_API=False \
    ACCESS_TOKEN_MAX_AGE="${ACCESS_TOKEN_MAX_AGE:-12h}" \
    OPEN_WEBUI_TRUSTED_APP_MESSAGES="${OPEN_WEBUI_TRUSTED_APP_MESSAGES-arthouse,danbooru}" \
    ENABLE_TITLE_GENERATION=False ENABLE_TAGS_GENERATION=False \
    ENABLE_FOLLOW_UP_GENERATION=False ENABLE_AUTOCOMPLETE_GENERATION=False \
    /opt/open-webui/bin/open-webui serve "$@"
