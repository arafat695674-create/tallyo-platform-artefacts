"""Unit tests (fast, no network) and integration tests (real HTTP, ephemeral port)."""
import json
import threading
import unittest
import urllib.error
import urllib.request

from app import main


class ValidationTests(unittest.TestCase):          # base of the test pyramid
    def test_valid_booking(self):
        self.assertEqual(main.validate_booking({"customer": "A", "slot": "09:00"}), (True, ""))

    def test_missing_customer(self):
        ok, msg = main.validate_booking({"slot": "09:00"})
        self.assertFalse(ok)
        self.assertIn("customer", msg)

    def test_blank_slot_rejected(self):
        self.assertFalse(main.validate_booking({"customer": "A", "slot": "  "})[0])

    def test_non_object_rejected(self):
        self.assertFalse(main.validate_booking(["not", "an", "object"])[0])


class ApiIntegrationTests(unittest.TestCase):      # middle of the pyramid
    @classmethod
    def setUpClass(cls):
        cls.server = main.make_server(0)           # port 0 = any free port
        cls.base = f"http://127.0.0.1:{cls.server.server_address[1]}"
        threading.Thread(target=cls.server.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()

    def _post(self, payload):
        req = urllib.request.Request(
            f"{self.base}/api/v1/bookings", data=json.dumps(payload).encode(),
            headers={"Content-Type": "application/json"}, method="POST")
        return urllib.request.urlopen(req)

    def test_health_and_readiness(self):
        for path in ("/healthz", "/readyz"):
            with urllib.request.urlopen(self.base + path) as resp:
                self.assertEqual(resp.status, 200)

    def test_not_ready_returns_503_but_stays_alive(self):
        main._state["ready"] = False
        try:
            with self.assertRaises(urllib.error.HTTPError) as ctx:
                urllib.request.urlopen(self.base + "/readyz")
            self.assertEqual(ctx.exception.code, 503)
            with urllib.request.urlopen(self.base + "/healthz") as resp:
                self.assertEqual(resp.status, 200)   # liveness unaffected
        finally:
            main._state["ready"] = True

    def test_create_booking_returns_201(self):
        with self._post({"customer": "Maria", "slot": "2027-01-10T10:00"}) as resp:
            self.assertEqual(resp.status, 201)
            self.assertEqual(json.load(resp)["customer"], "Maria")

    def test_invalid_booking_returns_400(self):
        with self.assertRaises(urllib.error.HTTPError) as ctx:
            self._post({"customer": ""})
        self.assertEqual(ctx.exception.code, 400)

    def test_metrics_exposes_sli_counters(self):
        with urllib.request.urlopen(self.base + "/metrics") as resp:
            text = resp.read().decode()
        self.assertIn('http_requests_total{code="2xx"}', text)
        self.assertIn("tallyo_build_info", text)


if __name__ == "__main__":
    unittest.main()
