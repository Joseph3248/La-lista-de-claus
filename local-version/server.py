"""Servidor local de Lista de Claus (solo librería estándar de Python).

Uso:  python server.py [puerto]
Los datos se guardan en data.json. Los celulares se conectan por la red WiFi
a la dirección que se muestra al arrancar.
"""
import json, os, socket, sys, threading
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote, urlparse

BASE = os.path.dirname(os.path.abspath(__file__))
DATA = os.path.join(BASE, "data.json")
PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
LOCK = threading.Lock()


def load():
    try:
        with open(DATA, encoding="utf-8") as f:
            return json.load(f)
    except (FileNotFoundError, ValueError):
        return []


def store(kids):
    tmp = DATA + ".tmp"
    with open(tmp, "w", encoding="utf-8") as f:
        json.dump(kids, f, ensure_ascii=False, indent=2)
    os.replace(tmp, DATA)


def lan_ip():
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        s.connect(("10.255.255.255", 1))  # no envía nada, solo elige la interfaz
        return s.getsockname()[0]
    except OSError:
        return "127.0.0.1"
    finally:
        s.close()


class Handler(SimpleHTTPRequestHandler):
    def __init__(self, *a, **kw):
        super().__init__(*a, directory=BASE, **kw)

    def log_message(self, fmt, *args):
        pass

    def send_json(self, obj, code=200):
        body = json.dumps(obj, ensure_ascii=False).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def read_json(self):
        n = int(self.headers.get("Content-Length") or 0)
        try:
            return json.loads(self.rfile.read(n) or b"{}")
        except ValueError:
            return {}

    def parts(self):
        return [unquote(p) for p in urlparse(self.path).path.split("/") if p]

    def do_GET(self):
        p = self.parts()
        if p == ["api", "info"]:
            return self.send_json({"lan": lan_ip(), "port": PORT})
        if p == ["api", "kids"]:
            with LOCK:
                return self.send_json(load())
        if len(p) == 3 and p[:2] == ["api", "kids"]:
            with LOCK:
                k = next((x for x in load() if x["id"] == p[2]), None)
            return self.send_json(k, 200) if k else self.send_json({"error": "No existe"}, 404)
        if p and p[-1] in ("data.json", "server.py"):
            return self.send_error(404)
        return super().do_GET()

    def do_POST(self):
        p = self.parts()
        d = self.read_json()
        with LOCK:
            kids = load()
            if p == ["api", "kids"]:  # crear o editar
                kid = {k: str(d.get(k, "")).strip() for k in ("id", "name", "zone", "gift")}
                old = str(d.get("oldId", ""))
                if not kid["id"] or not kid["name"] or not kid["zone"]:
                    return self.send_json({"error": "Faltan datos"}, 400)
                if any(k["id"] == kid["id"] and k["id"] != old for k in kids):
                    return self.send_json({"error": "Ese ID ya existe"}, 409)
                if old and any(k["id"] == old for k in kids):
                    kids = [{**k, **kid} if k["id"] == old else k for k in kids]
                else:
                    kids.insert(0, {**kid, "status": "pendiente"})
                store(kids)
                return self.send_json({"ok": True})
            if len(p) == 4 and p[:2] == ["api", "kids"] and p[3] == "status":
                status = d.get("status")
                if status not in ("pendiente", "entregado"):
                    return self.send_json({"error": "Estado inválido"}, 400)
                for k in kids:
                    if k["id"] == p[2]:
                        k["status"] = status
                        store(kids)
                        return self.send_json(k)
                return self.send_json({"error": "No existe"}, 404)
        self.send_json({"error": "Ruta no válida"}, 404)

    def do_DELETE(self):
        p = self.parts()
        if len(p) == 3 and p[:2] == ["api", "kids"]:
            with LOCK:
                store([k for k in load() if k["id"] != p[2]])
            return self.send_json({"ok": True})
        self.send_json({"error": "Ruta no válida"}, 404)


if __name__ == "__main__":
    ip = lan_ip()
    print("Lista de Claus en marcha. Deja esta ventana abierta.\n")
    print(f"  En esta PC:     http://localhost:{PORT}")
    print(f"  En el celular:  http://{ip}:{PORT}   (mismo WiFi)\n")
    ThreadingHTTPServer(("0.0.0.0", PORT), Handler).serve_forever()
