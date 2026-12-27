#!/bin/bash
# =============================================================================
#  arthouse-chat entrypoint: Open WebUI, its setup, and the Danbooru and Civitai
#  searches. arthouse is in the container beside this one that is named arthouse, or on
#  a pod (ARTHOUSE_MCP_URL), and the LLM is at LLM_BASE_URL.
#  What must last is in /data/open-webui, laid out as on the pod's volume.
# =============================================================================
set -uo pipefail

say() { echo "[chat] $*"; }
stop() { say "$*"; exit 1; }
trim() { local v="$1"; v="${v#"${v%%[![:space:]]*}"}"; printf '%s' "${v%"${v##*[![:space:]]}"}"; }

for var in ARTHOUSE_MCP_URL ARTHOUSE_HTTP_TOKEN LLM_BASE_URL LLM_API_KEY LLM_ALIAS LLM_CTX \
           WEBUI_ADMIN_EMAIL WEBUI_ADMIN_PASSWORD CIVITAI_TOKEN HF_TOKEN CHAT_PORT; do
    export "$var=$(trim "${!var:-}")"
done
# On a pod, or beside this container (compose.yaml) when no address is given.
if [[ -n "$ARTHOUSE_MCP_URL" ]]; then
    [[ -n "$ARTHOUSE_HTTP_TOKEN" ]] || stop "ARTHOUSE_HTTP_TOKEN is not set: the pod's. To use the arthouse beside this chat, leave ARTHOUSE_MCP_URL empty instead"
fi
[[ -z "$ARTHOUSE_HTTP_TOKEN" ]] || (( ${#ARTHOUSE_HTTP_TOKEN} >= 24 )) \
    || stop "ARTHOUSE_HTTP_TOKEN is too short: arthouse asks for 24 characters or more"
# The arthouse beside this container gets its token from here, in a volume that only the
# two mount: made once, on the first start, and kept, since arthouse reads it only as it
# starts and signs the pictures' links with it. A .env of 0.25.0 brings the token it had. It
# reads the file as another user. With arthouse on a pod this one starts too, unused, and
# needs a token of its own all the same.
token_file="${ARTHOUSE_TOKEN_FILE:-/arthouse-token/token}"
if [[ ! -s "$token_file" ]]; then
    new_token=
    [[ -z "$ARTHOUSE_MCP_URL" ]] && new_token="$ARTHOUSE_HTTP_TOKEN"
    [[ -n "$new_token" ]] || new_token="$(python3 -c 'import secrets; print(secrets.token_urlsafe(32))')"
    (umask 022; printf '%s\n' "$new_token" > "$token_file.new" && mv "$token_file.new" "$token_file") \
        || stop "cannot write $token_file: compose.yaml has to be of the same release as this image"
fi
if [[ -z "$ARTHOUSE_MCP_URL" ]]; then
    export ARTHOUSE_MCP_URL=http://arthouse:8765/mcp ARTHOUSE_HTTP_TOKEN="$(cat "$token_file")"
fi
[[ -n "$LLM_BASE_URL" ]] || stop "LLM_BASE_URL is not set: where the LLM answers, ending in /v1 (see .env.example)"
# The token runs code where arthouse is: over plain http it only goes to this computer.
[[ "$ARTHOUSE_MCP_URL" =~ ^https://[^[:space:]]+$ \
   || "$ARTHOUSE_MCP_URL" =~ ^http://(host\.docker\.internal|arthouse)(:[0-9]+)?/ ]] \
    || stop "ARTHOUSE_MCP_URL must start with https:// (http:// only on this computer: host.docker.internal, or the container named arthouse)"
# An arthouse beside this container opens the pictures attached in the chat, with the
# session of who asks. One on a pod cannot reach this Open WebUI, and gets no session.
export ARTHOUSE_SHARES_ATTACHMENTS=
[[ "$ARTHOUSE_MCP_URL" == http://arthouse[:/]* ]] && ARTHOUSE_SHARES_ATTACHMENTS=1
[[ "$LLM_BASE_URL" =~ ^https?://[^[:space:]]+$ ]] || stop "LLM_BASE_URL must start with http:// or https://"
[[ ! "$LLM_BASE_URL" =~ ^https?://(localhost|127\.0\.0\.1)([:/]|$) ]] \
    || stop "LLM_BASE_URL: from inside the container this computer is host.docker.internal, not localhost"
export LLM_ALIAS="${LLM_ALIAS:-arthouse-llm}" LLM_CTX="${LLM_CTX:-98304}"
[[ "$LLM_CTX" =~ ^[1-9][0-9]{0,8}$ ]] || stop "LLM_CTX must be a whole number, not '$LLM_CTX'"
CHAT_PORT="${CHAT_PORT:-3000}"

export OWUI_DATA=/data/open-webui
mkdir -p "$OWUI_DATA"
[[ -s "$OWUI_DATA/secret-key" ]] \
    || (umask 077; python3 -c "import secrets; print(secrets.token_urlsafe(32))" > "$OWUI_DATA/secret-key")
DANBOORU_HTTP_TOKEN="$(python3 -c 'import secrets; print(secrets.token_urlsafe(32))')"

# Only this computer opens the chat (compose.yaml), so it asks for a login only with a
# password in .env, or on a volume that already has accounts.
account="$(/opt/open-webui/bin/python /usr/local/bin/arthouse-provision-webui account)" || exit 1
serve=(--host 0.0.0.0 --port 8080) admin=()
if [[ "$account" == no-login ]]; then
    export ARTHOUSE_CHAT_LOGIN=off
    # arthouse reaches it as "chat"; the health check and the setup, as 127.0.0.1.
    serve=("--no-login=localhost,127.0.0.1,chat" "${serve[@]}")
elif [[ -z "$WEBUI_ADMIN_PASSWORD" && ! -s "$OWUI_DATA/admin-credentials.txt" ]]; then
    account=unknown   # the password was in .env once, and no longer is
else
    # The admin account exists before the chat can be opened: Open WebUI makes it as it
    # starts, from these two, so nobody else can take the first sign-up.
    /opt/open-webui/bin/python /usr/local/bin/arthouse-provision-webui credentials || exit 1
    admin_email="${WEBUI_ADMIN_EMAIL:-admin@arthouse.local}" admin_password="$WEBUI_ADMIN_PASSWORD"
    if [[ -z "$admin_password" ]]; then
        admin_email="$(sed -n 's/^email=//p' "$OWUI_DATA/admin-credentials.txt")"
        admin_password="$(sed -n 's/^password=//p' "$OWUI_DATA/admin-credentials.txt")"
    fi
    admin=(WEBUI_ADMIN_EMAIL="$admin_email" WEBUI_ADMIN_PASSWORD="$admin_password")
fi

keep_running() {  # keep_running <name> <command...>: restart on exit, log with its name
    local name="$1"; shift
    (
        while true; do
            "$@" 2>&1 | sed -u "s/^/[$name] /"
            say "$name stopped, starting it again in 5 s"
            sleep 5
        done
    ) &
}
# On a stop, Open WebUI gets to finish what it is saving: this process, the container's
# first, waits until no other is left (Docker ends it after 10 s in any case).
finish() {
    trap "" TERM INT
    kill 0
    while kill -0 -1 2>/dev/null; do wait; read -rt 0.2 <> <(:); done
    exit 0
}
trap finish TERM INT

# Neither search needs the keys of the rest. Civitai's gets the account's key with each
# call, and follows the browsing level saved in that account.
no_secrets=(env -u ARTHOUSE_HTTP_TOKEN -u LLM_API_KEY -u WEBUI_ADMIN_EMAIL -u WEBUI_ADMIN_PASSWORD -u CIVITAI_TOKEN -u HF_TOKEN)
keep_running civitai "${no_secrets[@]}" \
    MCP_TRANSPORT=http PORT=8767 CIVITAI_API_KEY= CIVITAI_WEB_URL=https://civitai.com \
    CIVITAI_BROWSE_ONLY=true LOCAL_USER_BROWSING_LEVEL=true \
    node /opt/arthouse/vendor/civitai-mcp-server.mjs
keep_running danbooru "${no_secrets[@]}" \
    DANBOORU_TRANSPORT=http DANBOORU_HTTP_HOST=127.0.0.1 DANBOORU_HTTP_PORT=8766 \
    DANBOORU_HTTP_TOKEN="$DANBOORU_HTTP_TOKEN" /opt/mcp-danbooru/bin/mcp-danbooru
# No WEBUI_URL: it opens at both localhost and 127.0.0.1, and Open WebUI takes only one.
keep_running open-webui "${no_secrets[@]}" \
    DATA_DIR="$OWUI_DATA" HF_HOME=/data/hf \
    WEBUI_SECRET_KEY="$(cat "$OWUI_DATA/secret-key")" \
    "${admin[@]}" \
    WEBUI_URL= \
    CORS_ALLOW_ORIGIN="http://localhost:$CHAT_PORT;http://127.0.0.1:$CHAT_PORT" \
    OPENAI_API_BASE_URL="$LLM_BASE_URL" OPENAI_API_KEY="${LLM_API_KEY:-none}" \
    arthouse-run-open-webui "${serve[@]}"

# The setup, again on every start. It waits for a pod that is off (provision-webui.py).
export DANBOORU_HTTP_TOKEN OWUI_INTERNAL_URL=http://127.0.0.1:8080 ARTHOUSE_SKILLS_FROM=mcp
export ARTHOUSE_SKILL=/opt/arthouse/skills/generate-image/SKILL.md
[[ "$account" == unknown ]] || (
    for _ in 1 2 3 4 5; do
        /opt/open-webui/bin/python -u /usr/local/bin/arthouse-provision-webui && exit 0
        sleep 10
    done
    say "the setup of Open WebUI failed: see the lines above, then restart the container"
) &

if [[ "$account" == no-login ]]; then
    say "the chat opens at http://localhost:$CHAT_PORT"
elif [[ "$account" == unknown ]]; then
    say "the chat opens at http://localhost:$CHAT_PORT, with the account it has. Its password is not in .env (WEBUI_ADMIN_PASSWORD), so nothing else that changes there reaches the chat"
else
    say "the chat opens at http://localhost:$CHAT_PORT, as $admin_email"
fi
[[ "$account" == login && -z "$WEBUI_ADMIN_PASSWORD" ]] && say "its password: docker compose exec chat cat $OWUI_DATA/admin-credentials.txt"
wait
