"""Minimal booking API used to demonstrate the DevOps delivery pipeline.

Standard library only, so the pipeline needs no dependency installation.
Twelve-factor style: configuration comes from environment variables and logs
are written to stdout as JSON lines.
"""
import json
import os
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

VERSION = os.environ.get("APP_VERSION", "dev")
PORT = int(os.environ.get("PORT", "8080"))

_lock = threading.Lock()
_bookings = []
_counters = {"2xx": 0, "4xx": 0, "5xx": 0}
_state = {"ready": True}   # set False while draining or when a dependency is down


def validate_booking(payload):
    """Return (is_valid, error_message) for a booking payload."""
    if not isinstance(payload, dict):
        return False, "payload must be a JSON object"
    for field in ("customer", "slot"):
        value = payload.get(field)
        if not isinstance(value, str) or not value.strip():
            return False, f"'{field}' is required"
    return True, ""


def render_metrics():
    """Prometheus text exposition format (used for SLI/SLO alerting)."""
    with _lock:
        lines = [
            "# HELP http_requests_total Requests by status class.",
            "# TYPE http_requests_total counter",
        ]
        for code, value in _counters.items():
            lines.append(f'http_requests_total{{code="{code}"}} {value}')
        lines += [
            "# HELP tallyo_bookings Stored bookings.",
            "# TYPE tallyo_bookings gauge",
            f"tallyo_bookings {len(_bookings)}",
            "# HELP tallyo_build_info Build information.",
            "# TYPE tallyo_build_info gauge",
            f'tallyo_build_info{{version="{VERSION}"}} 1',
        ]
    return "\n".join(lines) + "\n"


class Handler(BaseHTTPRequestHandler):
    def _send(self, status, body, content_type="application/json"):
        data = body if isinstance(body, bytes) else body.encode()
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)
        bucket = f"{status // 100}xx"
        with _lock:
            if bucket in _counters:
                _counters[bucket] += 1
        print(json.dumps({"ts": time.time(), "method": self.command,
                          "path": self.path, "status": status,
                          "version": VERSION}), flush=True)

    def do_GET(self):
        if self.path == "/healthz":      # liveness: process is up
            self._send(200, json.dumps({"status": "ok", "version": VERSION}))
        elif self.path == "/readyz":     # readiness: safe to receive traffic
            ready = _state["ready"]
            self._send(200 if ready else 503, json.dumps({"ready": ready}))
        elif self.path == "/metrics":
            self._send(200, render_metrics(), "text/plain; version=0.0.4")
        elif self.path == "/api/v1/bookings":
            with _lock:
                body = json.dumps(_bookings)
            self._send(200, body)
        else:
            self._send(404, json.dumps({"error": "not found"}))

    def do_POST(self):
        if self.path != "/api/v1/bookings":
            return self._send(404, json.dumps({"error": "not found"}))
        try:
            length = int(self.headers.get("Content-Length", "0"))
            payload = json.loads(self.rfile.read(length) or b"{}")
        except (ValueError, json.JSONDecodeError):
            return self._send(400, json.dumps({"error": "invalid JSON"}))
        ok, message = validate_booking(payload)
        if not ok:
            return self._send(400, json.dumps({"error": message}))
        booking = {"id": len(_bookings) + 1, **payload}
        with _lock:
            _bookings.append(booking)
        self._send(201, json.dumps(booking))

    def log_message(self, *args):  # silence default logging; JSON logs above
        pass


def make_server(port=PORT):
    return ThreadingHTTPServer(("0.0.0.0", port), Handler)


if __name__ == "__main__":
    make_server().serve_forever()
