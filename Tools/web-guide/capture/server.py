"""Local capture server: serves the site repo, plus /__capture/ from this folder,
and saves POST /__save?name=<file> bodies into ./shots/.

    python3 server.py <site-root> [port]
"""
import http.server, io, os, re, sys, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = os.path.abspath(sys.argv[1])
PORT = int(sys.argv[2]) if len(sys.argv) > 2 else 4174
SHOTS = os.path.join(HERE, 'shots')
os.makedirs(SHOTS, exist_ok=True)


class Handler(http.server.SimpleHTTPRequestHandler):
    def translate_path(self, path):
        p = urllib.parse.urlparse(path).path
        if p.startswith('/__capture/'):
            return os.path.join(HERE, p[len('/__capture/'):] or 'index.html')
        return os.path.join(SITE, p.lstrip('/'))

    def send_head(self):
        """A part of a file when the browser asks for one, as GitHub Pages does: films cannot jump without it."""
        want = re.fullmatch(r'bytes=(\d+)-(\d*)', self.headers.get('Range', ''))
        path = self.translate_path(self.path)
        if not want or not os.path.isfile(path):
            return super().send_head()
        size = os.path.getsize(path)
        first, last = int(want[1]), min(int(want[2] or size - 1), size - 1)
        if first > last:
            self.send_error(416)
            return None
        with open(path, 'rb') as f:
            f.seek(first)
            part = f.read(last - first + 1)
        self.send_response(206)
        self.send_header('Content-type', self.guess_type(path))
        self.send_header('Content-Range', f'bytes {first}-{last}/{size}')
        self.send_header('Content-Length', str(len(part)))
        self.end_headers()
        return io.BytesIO(part)

    def do_POST(self):
        q = urllib.parse.parse_qs(urllib.parse.urlparse(self.path).query)
        name = q.get('name', [''])[0]
        if not re.fullmatch(r'[a-z0-9-]+\.(png|json|hdr)', name):
            self.send_error(400)
            return
        data = self.rfile.read(int(self.headers['Content-Length']))
        with open(os.path.join(SHOTS, name), 'wb') as f:
            f.write(data)
        self.send_response(204)
        self.end_headers()

    def log_message(self, *a):
        pass


class Server(http.server.ThreadingHTTPServer):
    request_queue_size = 256  # a page asks for dozens of pictures at once


Server(('127.0.0.1', PORT), Handler).serve_forever()
