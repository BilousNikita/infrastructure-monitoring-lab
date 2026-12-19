"""Small demo web service to monitor.

Endpoints:
  /         - simple page
  /health   - health check used by the Blackbox Exporter probe
  /metrics  - request counter in Prometheus text format

Failure switches (environment variables, used by the failure simulations):
  DEMO_FAIL=1     - /health returns HTTP 500
  DEMO_DELAY=2.5  - every response waits 2.5 seconds
"""

import logging
import os
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

FAIL = os.environ.get("DEMO_FAIL", "0") == "1"
DELAY = float(os.environ.get("DEMO_DELAY", "0"))

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(message)s")
log = logging.getLogger("demo-app")

requests_total = {}
lock = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if DELAY:
            time.sleep(DELAY)
        path = self.path.split("?", 1)[0]
        with lock:
            requests_total[path] = requests_total.get(path, 0) + 1

        if path == "/":
            self._reply(200, "demo-app is running\n")
        elif path == "/health":
            if FAIL:
                self._reply(500, "unhealthy\n")
            else:
                self._reply(200, "ok\n")
        elif path == "/metrics":
            self._reply(200, render_metrics(), "text/plain; version=0.0.4")
        else:
            self._reply(404, "not found\n")

    def log_message(self, *args):
        pass  # no access log, probes would flood it

    def _reply(self, code, text, content_type="text/plain"):
        body = text.encode()
        self.send_response(code)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


def render_metrics():
    lines = [
        "# HELP demo_requests_total Requests handled, by path.",
        "# TYPE demo_requests_total counter",
    ]
    with lock:
        for path, count in sorted(requests_total.items()):
            lines.append(f'demo_requests_total{{path="{path}"}} {count}')
    return "\n".join(lines) + "\n"


if __name__ == "__main__":
    log.info("demo-app listening on :8000 (fail=%s, delay=%ss)", FAIL, DELAY)
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()