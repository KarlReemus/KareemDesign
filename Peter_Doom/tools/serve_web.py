#!/usr/bin/env python3
"""Serve build/web locally so you can test in a browser, including on your phone.

    python3 tools/serve_web.py          # then open http://localhost:8000
"""
import http.server, os, socket, functools

ROOT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "build", "web")
PORT = 8000

class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {**http.server.SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm"}
    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

def lan_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1)); return s.getsockname()[0]
    except Exception:
        return "your-computer-ip"
    finally:
        s.close()

if not os.path.isdir(ROOT):
    raise SystemExit("build/web not found. Export the Web preset from Godot first (Project > Export).")
print(f"Serving {ROOT}\n  this computer : http://localhost:{PORT}\n  your phone    : http://{lan_ip()}:{PORT}  (same Wi-Fi)")
http.server.ThreadingHTTPServer(("0.0.0.0", PORT), functools.partial(Handler, directory=ROOT)).serve_forever()
