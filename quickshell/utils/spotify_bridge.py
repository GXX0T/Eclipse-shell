import json
from http.server import BaseHTTPRequestHandler, HTTPServer

state = {
    "isLiked": False,
    "isShuffle": False,
    "isDj": False
}
pending_commands = []

class BridgeHandler(BaseHTTPRequestHandler):
    def _send(self, data, code=200):
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Methods", "GET, POST, OPTIONS")
        self.send_header("Access-Control-Allow-Headers", "Content-Type")
        self.end_headers()
        self.wfile.write(json.dumps(data).encode("utf-8"))

    def do_OPTIONS(self):
        self._send({})

    def do_GET(self):
        if self.path == "/state":
            self._send(state)
        elif self.path == "/poll":
            cmds = list(pending_commands)
            pending_commands.clear()
            self._send({"commands": cmds})
        else:
            self._send({"error": "not found"}, 404)

    def do_POST(self):
        length = int(self.headers.get("Content-Length", 0))
        body = json.loads(self.rfile.read(length).decode("utf-8")) if length else {}

        if self.path == "/state":
            state.update(body)
            self._send({"ok": True})
        elif self.path == "/cmd":
            cmd = body.get("action")
            if cmd:
                pending_commands.append(cmd)
            self._send({"ok": True})
        else:
            self._send({"error": "not found"}, 404)

    def log_message(self, format, *args):
        pass

if __name__ == "__main__":
    HTTPServer(("127.0.0.1", 9095), BridgeHandler).serve_forever()
