# arthouse-chat

The chat of [comfyui-cloud-chat](../README.md) on your own computer. The parts it works
with may each be somewhere else:

| Part | Where it may run | What says so in `.env` |
|---|---|---|
| The chat (Open WebUI) | this computer, `localhost:3000` | |
| arthouse, which runs ComfyUI for it | this computer, or a pod | `ARTHOUSE_MCP_URL`: empty for this computer |
| ComfyUI | this computer, another computer, or a pod | `COMFYUI_URL`, or the pod of `ARTHOUSE_MCP_URL` |
| The LLM | this computer, another computer, or a provider | `LLM_BASE_URL` |

```
arthouse here      chat ──> arthouse ──> ComfyUI: here, on another computer, or on a pod
arthouse on a pod  chat ──MCP, token──>  arthouse ──> ComfyUI, both on the pod
in both            chat ──> the LLM: here, on another computer, or a provider
```

It is the same Open WebUI as on the pod, with the same patches and arthouse already set
up. Neither image has CUDA, ComfyUI or an LLM. The chats stay on your computer and open
with ComfyUI or the pod off: they are only needed to draw. Nothing here answers other
computers.

## Start

1. **Docker.** Install [Docker Desktop](https://docs.docker.com/desktop/), or Docker
   Engine on Linux.
2. **The files.** Download
   [arthouse-chat.zip](https://github.com/tcpassos/arthouse-chat/releases/latest/download/arthouse-chat.zip)
   and extract it. In its folder, copy `.env.example` to `.env`.
3. **Fill in `.env`** with a text editor. With ComfyUI on this computer, only the three
   lines of [the LLM](#the-llm) are needed.
4. **Start it.** Open a terminal in that folder (on Windows 11, right-click it and choose
   Open in Terminal), run `docker compose up -d`, and open <http://localhost:3000>. The
   first start downloads the images and takes a few minutes. The chat opens without a
   login, unless you [choose a password](#a-login).

From then on it starts with Docker. After a change to `.env`, run `docker compose up -d`
again.

### ComfyUI on this computer

Nothing to fill in, unless the chat may install models: then `COMFYUI_MODELS`. ComfyUI
stays outside Docker, as you installed it, and has to be open when you draw.

- **Models.** With `COMFYUI_MODELS`, the chat installs models and LoRAs into ComfyUI's
  folder, after you agree to each. Without it, it draws with the ones you have. When the
  chat mentions `ARTHOUSE_COMFYUI_MODELS_DIR`, `COMFYUI_MODELS` is what to fill in.
- **Models from the start.** `ARTHOUSE_PACKAGES=anima,wan22` has the model files of those
  packages downloaded when the chat starts, one package after another, without asking
  again; `krea2:turbo_nvfp4` picks a variant. [Custom build](https://comfyforge.app/build#chat=here)
  lets you tick them and writes the line. ComfyUI has to be open for it to begin, files
  already there stay as they are, and `docker compose logs arthouse` or the chat ("what is
  installing?") say how it goes. A file you delete comes back at the next start while its
  package is named.
- **Your own checkpoint.** `+model=<file>` after a package uses your file in place of the
  package's model, which is then not downloaded: `anima+model=mine.safetensors` for one
  already in ComfyUI's folder (`anima+model=styles/mine.safetensors` in a subfolder), or
  `anima+model=mine.safetensors@https://civitai.com/api/download/models/123` to download it
  under that name from Civitai or Hugging Face. Wan 2.2 takes a pair, `+model_high=...` and
  `+model_low=...`, or one `+checkpoint=...`. Custom build writes these too, with the
  characters a list cannot hold encoded (a comma is `%2C`, a space `%20`, a `+` `%2B`). With
  ComfyUI on another computer, name a file that is there, without a link. A file you choose
  in the chat later stays until this line changes. When the file cannot be had, the chat
  says why and the package's own model is not downloaded in its place.
  To replace a file downloaded this way, give the new link another name.
- **Custom nodes** are always installed in ComfyUI itself, as the page of each one says:
  the chat tells which one is missing when a feature needs it.
- **Linux.** ComfyUI also has to listen on Docker's own address, which other computers do
  not reach: start it with `--listen 127.0.0.1,172.17.0.1` (`ip addr show docker0` says
  the address on yours). A firewall may have to let Docker's networks reach port 8188.
  With `COMFYUI_MODELS`, user id 1000, which arthouse runs as, must be able to write in
  that folder.

### ComfyUI on another computer

As above, with `COMFYUI_URL=http://<its IP address>:8188`, and `COMFYUI_MODELS` empty: that
folder is only for a ComfyUI on this computer, and models are installed on the other one.

On the other computer, start ComfyUI with `--listen` and let port 8188 through its
firewall. ComfyUI has no password, and whoever reaches it can use it: do this only on a
network you trust. Use the IP address, since containers do not find names such as
`my-pc.local`, and keep it fixed in the router if it changes.

### A pod with only ComfyUI

Fill in `COMFYUI_URL=https://<pod id>-8188.proxy.runpod.net` and `COMFYUI_AUTH=Bearer <the
pod's token>`: its `COMFYUI_TOKEN`, or the one in the pod's log, in the line `ComfyUI: open
...?token=...`. Leave `COMFYUI_MODELS` empty. The pictures are kept here, also after the pod
is gone, and a picture attached in the chat can be edited. The chat cannot install models on
that pod: for that, use the next option. `COMFYUI_AUTH` is only sent over https.

### A pod with ComfyUI and arthouse

1. Deploy comfyui-cloud-chat with `CHAT=off` (comfyforge.app writes it in the config when
   you choose your own app) and `ARTHOUSE_HTTP_TOKEN` from a Runpod secret
   ([how](../README.md#arthouse-for-a-client-outside-the-pod)). Its arthouse must be the
   one of this release or newer.
2. In `.env`, fill in the pod's address in `ARTHOUSE_MCP_URL` and its token in
   `ARTHOUSE_HTTP_TOKEN`. The arthouse of this computer starts all the same, and nothing
   uses it.

A new pod has a new address: change `ARTHOUSE_MCP_URL` and run `docker compose up -d`
again. Pictures in older chats are links to the pod they were made on, and open only
while that pod is on.

With the pod off on the first start, arthouse's instructions are missing, and its skill in
Workspace > Skills says so; they are asked for once a minute and arrive by themselves when
the pod answers. Afterwards they are read again each time the container starts, so restart
it after updating the pod.

arthouse, on the pod, cannot open a picture attached in the chat, though the LLM sees it.
To edit one, ask for it: the chat shows arthouse's page for choosing a picture, and the
browser sends the file straight to the pod.

### A login

Only this computer opens the chat, so it asks for no login: anyone who uses this computer,
and any program on it, can open it, read the conversations and change its settings. To have
a login, fill in `WEBUI_ADMIN_PASSWORD` and run `docker compose up -d`. You sign in as
`admin@arthouse.local`, and the conversations stay. Open WebUI does not go back to no login
afterwards: emptying the password later leaves the login on, and other changes to `.env` then
stop reaching the chat.

A chat set up with 0.25.0 or older has an account, and keeps its login for the same reason.
If you never chose its password, it is in
`docker compose exec chat cat /data/open-webui/admin-credentials.txt`.

### Changing it later

Change `.env` and run `docker compose up -d`. The chats stay. To move arthouse to a pod, fill
in `ARTHOUSE_MCP_URL` and `ARTHOUSE_HTTP_TOKEN`; to bring it back, empty both. A ComfyUI
address you asked the chat to connect to is remembered and comes before `COMFYUI_URL`: ask it to connect to the new one.

## Updating

Read the notes below for your version first. In the folder with your `.env`, run these
two lines, one after the other (on Linux and macOS, write `curl` in place of `curl.exe`):

```
curl.exe -fLO https://github.com/tcpassos/arthouse-chat/releases/latest/download/compose.yaml
docker compose up -d
```

The first replaces `compose.yaml` with the one of the newest release, and the second
downloads its images and restarts the chat. If the first shows an error, run it again
before the second: the chat that is running is not affected. Your `.env`, the chats and the
pictures stay. Changes of your own to `compose.yaml` are lost: keep them in a
`compose.override.yaml` beside it, which Docker Compose adds by itself. Open WebUI's
database does not go back to an older version. After an update of Open WebUI, a chat with a
password may ask you to sign in again.

Settings that are new are listed under [Settings](#settings), and all have a default.

**From 0.26.0:** Open WebUI goes from 0.14.0 to 0.14.3 and changes its database. To be able to go
back, copy the volume `arthouse-chat` first, with the chat stopped.

**From 0.25.0:** `COMPOSE_PROFILES` and `CIVITAI_ACCOUNT_LEVEL` are no longer needed, nor is
`ARTHOUSE_HTTP_TOKEN` with arthouse here. A filled-in `.env` works as it is, and the token in
it is kept. `ARTHOUSE_MCP_URL` alone now says where arthouse is: with arthouse here, make sure
it is empty. Civitai searches now always follow the browsing level of the `CIVITAI_TOKEN`
account. With arthouse on a pod, the one of this computer now starts too and takes port 8765:
change `ARTHOUSE_PORT` if another program has it.

**From 0.24.0 or older:** `.env` is now read by Docker Compose, which gives quotes, `$` and a
`#` after a space their own meaning. If your password has one of them, change it in the chat
first, and then in `.env`.

## The LLM

Any server with the OpenAI API works, with a model that **sees images** and **calls
tools**. `.env` names the first one, and changing it there changes the chat's connection on
the next `docker compose up -d`. Add more in the chat itself, in Admin > Settings >
Connections, and switch between them in any conversation: all of them have arthouse
([Any LLM in the chat](../README.md#any-llm-in-the-chat)).

| | `LLM_BASE_URL` | Good to know |
|---|---|---|
| An API | the provider's address, ending in `/v1` | `LLM_ALIAS` is the model's name there. The instructions and tools (about 20,000 tokens) go with every call: a provider with prompt caching costs much less, and so does a smaller `LLM_CTX` |
| A serverless endpoint of yours | the endpoint's address, ending in `/v1` | Paid while it runs; the first reply after a pause waits for it to start |
| Another computer | `http://<its IP address>:<port>/v1` | The server there has to listen on the network, with a key, on a network you trust: the conversation and the key cross it unencrypted |
| This computer | `http://host.docker.internal:8000/v1`, with its port | Free, but it needs the computer's memory almost to itself (below) |

### On this computer (Windows)

[`llama-server.bat`](llama-server.bat), to put beside your `.env`, starts [llama.cpp](https://github.com/ggml-org/llama.cpp/releases)
(v1.2.0, build b13368 or newer, the CUDA zip and its `cudart` zip in one folder) with the settings below. Write
the folder of llama.cpp and the model's files at its top. The rest it reads from `.env`. Set
`LLM_API_KEY` too: without a key, a web page open in your browser could use the LLM.

The model is the pod's default,
[Qwen4-35B-A3B abliterated, `unsloth/UD-IQ3_XXS`](https://huggingface.co/huihui-ai/Huihui-Qwen4-35B-A3B-abliterated-GGUF/tree/main/unsloth/UD-IQ3_XXS)
(two files, 28.7 GB, side by side) and `unsloth/mmproj-BF16.gguf`. Measured on 2026-12-21
on an RTX 3070 8 GB limited to 100 W, with a Ryzen 5 9600X and 32 GB of DDR5-4800:

- It writes about 30 tokens a second. Alone on the computer, the first message reads the
  instructions in 12 to 17 s; the next ones start in about a second, and now and then it reads them again.
- In 14 test requests with simulated tool results it always chose a sensible tool and
  made no malformed call.
- **Memory is the limit, so give Docker less of it.** By default Docker Desktop may take
  half of the computer's memory, and with 32 GB the first message ran out of it. Put this
  in `%UserProfile%\.wslconfig` (it applies to everything that runs in WSL), run
  `wsl --shutdown` and open Docker again; the chat itself uses about 1 GB:

  ```
  [wsl2]
  memory=4GB
  ```

  With that, the whole path worked with a pod: a drawing, an edit and a question about an
  attached picture. The first message took about 50 s to be read and the next ones 3 s,
  and it wrote 20 to 29 tokens a second. Free memory still went down to 0.2 GB for
  moments, since Windows keeps the model's file in it. A long
  conversation (47,000 tokens) with a browser open ran short of memory even without
  Docker. ComfyUI does not fit beside it.

If the computer becomes slow, use an API or a serverless endpoint instead. An LLM here also
shares the graphics card with your ComfyUI: with less than 24 GB of
VRAM and ComfyUI here too, an API is the easier choice. On Linux, the LLM too has to listen on
Docker's address.

## Settings

| Variable | Default | Meaning |
|---|---|---|
| `COMFYUI_URL` | `http://host.docker.internal:8188` | Only with arthouse here: ComfyUI, as the containers see it. An address you had the chat connect to is remembered and comes first |
| `COMFYUI_AUTH` | none | Only with arthouse here, for a ComfyUI over https that asks for a token: `Bearer <token>` |
| `COMFYUI_MODELS` | none | Only with ComfyUI on this computer: the full path of its `models` folder, which must exist, for installing models |
| `ARTHOUSE_PACKAGES` | none | Packages whose missing model files are downloaded to `COMFYUI_MODELS` at start, such as `anima,krea2:turbo_nvfp4`, each with your own checkpoint if you like: `anima+model=mine.safetensors` |
| `LLM_BASE_URL` | none, **required** | Where the LLM answers |
| `LLM_API_KEY` | none | Its key |
| `LLM_ALIAS` | `arthouse-llm` | The model's name there |
| `LLM_CTX` | `98304` | Context of a conversation with this LLM; older messages are summarised near its end |
| `WEBUI_ADMIN_PASSWORD`, `WEBUI_ADMIN_EMAIL` | none, `admin@arthouse.local` | With a password, the chat asks for a [login](#a-login). The setup signs in with it on every start: after changing it in the chat, change it here too, or changes to this file stop reaching the chat (the log says so) |
| `CHAT_PORT`, `ARTHOUSE_PORT` | `3000`, `8765` | The ports on this computer. Pictures in older chats stop opening when `ARTHOUSE_PORT` changes |
| `CIVITAI_TOKEN`, `HF_TOKEN` | none | Your accounts, for downloads that ask for one. Civitai searches follow the browsing level saved in yours; without the token, they show what anyone sees |
| `ARTHOUSE_MCP_URL`, `ARTHOUSE_HTTP_TOKEN` | none | Only with arthouse on a pod, and then both: `https://<pod id>-8080.proxy.runpod.net/mcp` and the pod's token |

Write the values without quotes, `$` or ` #`. A variable of the same name set on your computer,
such as `HF_TOKEN`, wins over `.env`. The file may also be elsewhere, or have another name:
`docker compose --env-file <file> up -d`, with the same option in every other command.

The chats are in the volume `arthouse-chat`, the pictures made here in `arthouse-data`, and
the token the two containers share in `arthouse-token`. `docker compose down` keeps them;
`docker compose down -v` deletes them.

**Security.** `.env` holds your keys and, with a pod, a token that runs code there: keep it
out of git and of synced folders such as OneDrive. The ports only answer this computer.
Without a login, the chat also refuses every address but `localhost` and `127.0.0.1`, so
that a web page cannot pass for it.

## Moving the chats of a pod here

Open WebUI's database only moves to the same or a newer version: use the image of the
pod's release, or a newer one, and the other way round on the way back.

1. Restart the pod with `CHAT=off`, so nothing writes to the database.
2. In the pod's terminal: `tar czf /workspace/owui.tgz -C /workspace open-webui`, then
   `runpodctl send /workspace/owui.tgz`. On this computer, `runpodctl receive <code>`.
3. In the folder with `owui.tgz`, with the chat stopped (`docker compose down`) and
   **before its first start**, since this overwrites the chats in the volume (in
   PowerShell; in the Command Prompt write `%cd%` for `${PWD}`):

   ```
   docker run --rm -v arthouse-chat:/data -v "${PWD}:/in" --entrypoint tar tcpassos/arthouse-chat xzf /in/owui.tgz -C /data
   ```
4. Set `WEBUI_ADMIN_PASSWORD` to the pod's chat password and start the chat. Its setup
   points the volume at the pod's arthouse and at your LLM. If you had made another LLM
   the default on the pod, it stays so: pick yours in the chat. Then delete both copies of
   `owui.tgz`: they hold your account and the chat's secret key.

## Build

From the root of the repository:

```bash
docker build -f lite/Dockerfile -t tcpassos/arthouse-chat:<version> .
```

This image and the pod's share `install-open-webui.sh`, `patches/`,
`run-open-webui.sh` and `provision-webui.py`. Build arguments: `OPEN_WEBUI_VERSION`,
`ARTHOUSE_REF`, `DANBOORU_REF`; keep them the same as the pod image's of the release.
