# Everything on this computer

The chat and [arthouse](https://github.com/tcpassos/arthouse) in Docker, beside the
ComfyUI you already have. For a computer whose graphics card runs your image models. When a
pod does the drawing, use [`lite/`](../lite/README.md) instead.

```
your computer
  Docker     chat (Open WebUI, localhost:3000) ──> arthouse (localhost:8765)
                 │                                     │
  outside    the LLM: an API, or a program here     ComfyUI (localhost:8188)
```

ComfyUI stays outside Docker, as you installed it. Nothing here listens to other
computers.

It needs release 0.25.0 or newer of both images.

## Start

1. Install [Docker Desktop](https://docs.docker.com/desktop/), or Docker Engine on Linux,
   with Docker Compose 2.30 or newer.
2. Put `compose.yaml` and `.env.example` of this folder in a folder of yours, and copy
   `.env.example` to `.env`. Fill in `ARTHOUSE_HTTP_TOKEN` (make one up), the LLM and,
   if the chat may install models, `COMFYUI_MODELS`.
3. Open ComfyUI, run `docker compose up -d` in that folder, and open
   <http://localhost:3000>. The login is `admin@arthouse.local` with your
   `WEBUI_ADMIN_PASSWORD`, or the one in
   `docker compose exec chat cat /data/open-webui/admin-credentials.txt`. The first start
   takes a few minutes.

From then on both start with Docker. ComfyUI can be opened later: it is only needed to
draw. After a change to `.env`, run `docker compose up -d` again.

On **Linux**, ComfyUI also has to listen on Docker's own address, which other computers
do not reach: start it with `--listen 127.0.0.1,172.17.0.1` (`ip addr show docker0` says
the address on yours). A firewall may have to let Docker's networks reach port 8188. With
`COMFYUI_MODELS`, user id 1000, which arthouse runs as, must be able to write in that
folder.

## The LLM

Any server with the OpenAI API works, with a model that **sees images** and **calls
tools**. `.env` names the first one; add more in the chat, in Admin > Settings >
Connections, and switch between them in any conversation
([Any LLM in the chat](../README.md#any-llm-in-the-chat)).

An LLM on this computer is at `http://host.docker.internal:<port>/v1`, and on Linux it has
to listen on Docker's address too. It shares the memory with ComfyUI: with less than 24 GB
of VRAM, an API is the easier choice.

## Models and custom nodes

With `COMFYUI_MODELS`, the chat installs models and LoRAs into ComfyUI's folder, after
you agree to each. Without it, it draws with the ones you have. Custom nodes are always
installed in ComfyUI itself, with ComfyUI-Manager: the chat says which one is missing.
When the chat mentions `ARTHOUSE_COMFYUI_MODELS_DIR`, `COMFYUI_MODELS` is what to fill in.

## Settings

| Variable | Default | Meaning |
|---|---|---|
| `ARTHOUSE_HTTP_TOKEN` | none, **required** | What the chat and arthouse know each other by: 24 or more letters and digits. Pictures in older chats stop opening when it changes |
| `LLM_BASE_URL` | none, **required** | Where the LLM answers, ending in `/v1` |
| `LLM_API_KEY`, `LLM_ALIAS`, `LLM_CTX` | none, `arthouse-llm`, `98304` | Its key, the model's name there, and the context of a conversation |
| `COMFYUI_URL` | `http://host.docker.internal:8188` | Your ComfyUI, as the containers see it. Change the port if yours uses another. An address you had the chat connect to is remembered and comes first |
| `COMFYUI_MODELS` | none | The full path of ComfyUI's `models` folder, which must exist, for installing models |
| `CHAT_PORT`, `ARTHOUSE_PORT` | `3000`, `8765` | The ports on this computer. Pictures in older chats stop opening when `ARTHOUSE_PORT` changes |
| `ARTHOUSE_CHAT_VERSION` | `latest` | The release of both images |
| `WEBUI_ADMIN_PASSWORD`, `CIVITAI_TOKEN`, `HF_TOKEN`, `CIVITAI_ACCOUNT_LEVEL` | | As in [`lite/`](../lite/README.md#settings) |

A variable of the same name set on your computer, such as `HF_TOKEN`, wins over `.env` for
arthouse.

The chats are in the volume `arthouse-chat`, the same as `lite/`'s, so changing from one to
the other keeps them: run `docker compose down` in the old folder first, and copy
`WEBUI_ADMIN_PASSWORD` from its `.env`. The pictures are in `arthouse-data`. `docker compose down` keeps
both; `docker compose down -v` deletes them.

To update, `docker compose pull`, then `docker compose up -d`.
