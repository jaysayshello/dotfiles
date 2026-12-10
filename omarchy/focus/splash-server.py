#!/usr/bin/env python3
"""Focus mode splash: answers every request for a blocked site with one page.

Usage: splash-server.py ADDRESS CERT KEY THEME_COLORS_TOML

Serves HTTP on ADDRESS:80 and HTTPS on ADDRESS:443. The page takes its colors
from the current Omarchy theme each time it is shown.
"""
import html
import re
import ssl
import sys
import threading
import tomllib
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

DEFAULT_COLORS = {
    "background": "#1a1b26",
    "foreground": "#a9b1d6",
    "bright_foreground": "#c0caf5",
    "accent": "#7aa2f7",
    "muted": "#414868",
}
HEX_COLOR = re.compile(r"^#[0-9a-fA-F]{3,8}$")

PAGE = """<!doctype html>
<html lang="en">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Focus mode</title>
<style>
  html, body {{ height: 100%; margin: 0; }}
  body {{
    display: grid; place-items: center;
    background: {background}; color: {foreground};
    font: 18px/1.6 system-ui, sans-serif;
  }}
  main {{ text-align: center; padding: 2rem; }}
  .ring {{
    width: 72px; height: 72px; margin: 0 auto 2rem;
    border: 6px solid {accent}; border-radius: 50%;
    box-shadow: 0 0 48px {accent}55;
  }}
  h1 {{
    margin: 0 0 .75rem; color: {bright_foreground};
    font-size: 3.5rem; font-weight: 600; letter-spacing: -.02em;
  }}
  p {{ margin: .25rem 0; }}
  strong {{ color: {accent}; font-weight: 600; }}
  .hint {{ margin-top: 2.5rem; opacity: .7; font-size: .9rem; }}
  code {{ background: {muted}; padding: .1em .45em; border-radius: 4px; }}
</style>
<main>
  <div class="ring"></div>
  <h1>You are in focus mode</h1>
  <p><strong>{host}</strong> is blocked until focus mode ends.</p>
  <p class="hint">To end focus mode, run <code>unblock</code> in a terminal.</p>
</main>
</html>
"""


def theme_colors(path):
    try:
        with open(path, "rb") as file:
            theme = tomllib.load(file)
    except (OSError, tomllib.TOMLDecodeError):
        return DEFAULT_COLORS
    colors = {}
    for name, default in DEFAULT_COLORS.items():
        value = str(theme.get(name, default))
        colors[name] = value if HEX_COLOR.match(value) else default
    return colors


class Splash(BaseHTTPRequestHandler):
    server_version = "focus-mode"
    sys_version = ""
    timeout = 10

    def do_GET(self):
        self.reply(body=True)

    def do_HEAD(self):
        self.reply(body=False)

    do_POST = do_PUT = do_PATCH = do_DELETE = do_OPTIONS = do_GET

    def reply(self, body):
        host = (self.headers.get("Host") or "This site").split(":")[0]
        page = PAGE.format(host=html.escape(host), **theme_colors(self.server.theme)).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(page)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("Content-Security-Policy", "default-src 'none'; style-src 'unsafe-inline'")
        self.end_headers()
        if body:
            self.wfile.write(page)

    def log_message(self, format, *args):
        pass


class SplashServer(ThreadingHTTPServer):
    def __init__(self, address, theme):
        super().__init__(address, Splash)
        self.theme = theme

    def handle_error(self, request, client_address):
        # Clients that drop the connection or refuse the certificate are expected.
        pass


class TLSSplashServer(SplashServer):
    def __init__(self, address, theme, context):
        super().__init__(address, theme)
        # The handshake runs in the request's thread, so a slow client does not
        # hold up the others.
        self.socket = context.wrap_socket(self.socket, server_side=True, do_handshake_on_connect=False)

    def finish_request(self, request, client_address):
        request.settimeout(Splash.timeout)
        request.do_handshake()
        super().finish_request(request, client_address)


def main():
    if len(sys.argv) != 5:
        sys.exit(__doc__)
    address, cert, key, theme = sys.argv[1:]
    context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
    context.load_cert_chain(cert, key)
    context.set_alpn_protocols(["http/1.1"])
    plain = SplashServer((address, 80), theme)
    secure = TLSSplashServer((address, 443), theme, context)
    threading.Thread(target=plain.serve_forever, daemon=True).start()
    secure.serve_forever()


if __name__ == "__main__":
    main()
