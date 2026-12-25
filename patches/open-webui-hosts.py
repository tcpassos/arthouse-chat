"""Let Open WebUI answer only requests made to the addresses it is known by.

Without a login (WEBUI_AUTH=False) whoever reaches Open WebUI gets the admin's session.
Published on 127.0.0.1 that is this computer, but a web page can also come to it by giving
its own name the address 127.0.0.1 (DNS rebinding): to the browser it is then the page's
own site, and CORS has no say. Such a request still names the page's site in `Host`, so
Starlette's TrustedHostMiddleware refuses it. OPEN_WEBUI_ALLOWED_HOSTS lists the names to
answer to, comma-separated, without ports; unset, nothing changes.

Usage: python open-webui-hosts.py <site-packages>/open_webui
Fails the build when the target is not found exactly once.
"""
import sys
from pathlib import Path

path = Path(sys.argv[1]) / "main.py"
text = path.read_text(encoding="utf-8")
target = "app.mount('/ws', socket_app)\n"
if "OPEN_WEBUI_ALLOWED_HOSTS" not in text:
    if text.count(target) != 1:
        sys.exit("patch target not found once in main.py: app.mount('/ws', socket_app)")
    # Added last, it is the first to see a request, and it sees websockets too.
    path.write_text(text.replace(target, """\
if os.environ.get('OPEN_WEBUI_ALLOWED_HOSTS'):
    from starlette.middleware.trustedhost import TrustedHostMiddleware

    app.add_middleware(
        TrustedHostMiddleware,
        allowed_hosts=os.environ['OPEN_WEBUI_ALLOWED_HOSTS'].split(','),
        www_redirect=False,
    )

""" + target), encoding="utf-8")
