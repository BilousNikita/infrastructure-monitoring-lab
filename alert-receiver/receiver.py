"""Tiny webhook receiver for Alertmanager.

Prints every alert it receives as one readable log line, so you can watch
alerts with `docker compose logs -f alert-receiver`.
"""

import json
import logging
from http.server import BaseHTTPRequestHandler, HTTPServer

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s")
log = logging.getLogger("alert-receiver")


def format_alert(channel, alert):
    labels = alert.get("labels", {})
    annotations = alert.get("annotations", {})
    line = (
        f"[{channel.upper()}] {alert.get('status', 'unknown').upper()} "
        f"{labels.get('alertname', '?')} instance={labels.get('instance', '?')} "
        f"- {annotations.get('summary', '')}"
    )
    if alert.get("status") == "firing" and annotations.get("runbook_url"):
        line += f" | runbook: {annotations['runbook_url']}"
    return line


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self._reply(200, "ok")
        else:
            self._reply(404, "not found")

    def do_POST(self):
        channel = self.path.rstrip("/").rsplit("/", 1)[-1] or "default"
        length = int(self.headers.get("Content-Length", 0))
        try:
            payload = json.loads(self.rfile.read(length))
        except json.JSONDecodeError:
            self._reply(400, "invalid JSON")
            return
        for alert in payload.get("alerts", []):
            log.info(format_alert(channel, alert))
        self._reply(200, "ok")

    def log_message(self, *args):
        pass  # keep the log clean: only alerts, no access log

    def _reply(self, code, text):
        body = text.encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    log.info("alert-receiver listening on :5001")
    HTTPServer(("0.0.0.0", 5001), Handler).serve_forever()