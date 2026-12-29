#!/usr/bin/env python3
"""Serves the exported web build for the Arena preview.

Usage: python3 tools/serve_web.py [directory] [port]

Directory defaults to build/, port to 8600. Binds 0.0.0.0 so the sandbox
preview proxy can reach it, and makes sure .wasm is served as
application/wasm (Godot's loader requires it).
"""
import http.server
import os
import sys

DIR = sys.argv[1] if len(sys.argv) > 1 else "build"
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 8600


class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        ".wasm": "application/wasm",
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".pck": "application/octet-stream",
        ".png": "image/png",
        ".html": "text/html",
    }

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIR, **kwargs)

    def end_headers(self):
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        self.send_header("Cross-Origin-Resource-Policy", "cross-origin")
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, fmt, *args):
        sys.stderr.write("%s - %s\n" % (self.address_string(), fmt % args))


if __name__ == "__main__":
    os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    if not os.path.isdir(DIR):
        os.makedirs(DIR, exist_ok=True)
    server = http.server.ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    print("Serving %s on http://0.0.0.0:%d" % (DIR, PORT))
    server.serve_forever()
