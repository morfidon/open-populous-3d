"""A small stand-in for GitHub: offers one package as version 99.0.0.

python update_feed.py <OpenPopulous3D-....zip> [port] [damaged]

Then: OpenPopulous3D --headless -- --update-now --update-feed=http://127.0.0.1:8123
"""
import hashlib, http.server, json, os, shutil, sys

path = sys.argv[1]
port = int(sys.argv[2]) if len(sys.argv) > 2 else 8123
name = os.path.basename(path)
digest = hashlib.sha256()
with open(path, "rb") as f:
    for part in iter(lambda: f.read(1 << 20), b""):
        digest.update(part)
sha = digest.hexdigest() if "damaged" not in sys.argv else "0" * 64
latest = json.dumps({"tag_name": "v99.0.0", "draft": False, "prerelease": False, "assets": [
    {"name": name, "size": os.path.getsize(path), "digest": "sha256:" + sha}]}).encode()


class Feed(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        file = self.path == "/download/v99.0.0/" + name
        self.send_response(200 if file or self.path == "/latest" else 404)
        self.send_header("Content-Length", str(os.path.getsize(path) if file else len(latest) if self.path == "/latest" else 0))
        self.end_headers()
        if file:
            with open(path, "rb") as f:
                shutil.copyfileobj(f, self.wfile, 1 << 20)
        elif self.path == "/latest":
            self.wfile.write(latest)

    def log_message(self, *_):
        pass


print("feed ready", flush=True)
http.server.ThreadingHTTPServer(("127.0.0.1", port), Feed).serve_forever()
