#!/usr/bin/env python3
import json
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, HTTPServer


class Receiver(BaseHTTPRequestHandler):
    def do_POST(self):
        size = int(self.headers["Content-Length"])
        message = json.loads(self.rfile.read(size))
        for alert in message["alerts"]:
            print(
                datetime.now(timezone.utc).isoformat(),
                alert["labels"]["alertname"],
                alert["status"],
                flush=True,
            )
        self.send_response(200)
        self.end_headers()

    def log_message(self, format, *args):
        return


HTTPServer(("127.0.0.1", 19195), Receiver).serve_forever()
