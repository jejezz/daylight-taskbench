"""python3 -m unittest discover tool/wake_server"""

import http.client
import json
import os
import socket
import tempfile
import threading
import unittest

import wake_server as w

TOKEN = "a" * 64
CONFIG = w.Config(TOKEN, bytes.fromhex("AABBCCDDEEFF"), "192.168.0.10", "192.168.0.255")


def load(text):
    with tempfile.TemporaryDirectory() as d:
        path = os.path.join(d, "wake.conf")
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        return w.load_config(path)


class ConfigTest(unittest.TestCase):
    def test_reads_and_fills_defaults(self):
        c = load(f"[server]\ntoken = {TOKEN}\n[pc]\nip = 192.168.0.10\nmac = aa-bb-cc-dd-ee-ff\n")
        self.assertEqual(c, CONFIG)

    def test_refuses_missing_or_wrong_values(self):
        good = {"token": TOKEN, "ip": "192.168.0.10", "mac": "AA:BB:CC:DD:EE:FF"}
        for change in ({"token": ""}, {"token": "short"}, {"ip": ""}, {"ip": "my-pc"}, {"mac": ""}, {"mac": "AA:BB"}):
            v = {**good, **change}
            with self.subTest(change), self.assertRaises(ValueError):
                load(f"[server]\ntoken = {v['token']}\n[pc]\nip = {v['ip']}\nmac = {v['mac']}\n")

    def test_example_is_refused_until_filled(self):
        with self.assertRaises(ValueError):
            w.load_config(os.path.join(os.path.dirname(os.path.abspath(__file__)), "wake.conf.example"))


class PacketTest(unittest.TestCase):
    def test_sends_magic_packet_three_times(self):
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.bind(("127.0.0.1", 0))
            s.settimeout(2)
            w.send_wake(CONFIG._replace(broadcast="127.0.0.1"), port=s.getsockname()[1])
            for _ in range(3):
                self.assertEqual(s.recv(200), b"\xff" * 6 + CONFIG.mac * 16)

    def test_status_follows_the_port(self):
        with socket.socket() as s:
            s.bind(("127.0.0.1", 0))
            s.listen()
            port = s.getsockname()[1]
            self.assertTrue(w.is_on(CONFIG._replace(ip="127.0.0.1"), port))
        self.assertFalse(w.is_on(CONFIG._replace(ip="127.0.0.1"), port))


class ServerTest(unittest.TestCase):
    def setUp(self):
        self.woken = []
        self.error = None

        def wake(config):
            if self.error:
                raise self.error
            self.woken.append(config.mac)

        self.server = w.make_server(CONFIG, 0, wake=wake, status=lambda _: True)
        self.server.RequestHandlerClass.log_message = lambda *_: None
        threading.Thread(target=self.server.serve_forever, daemon=True).start()
        self.addCleanup(self.server.server_close)
        self.addCleanup(self.server.shutdown)

    def ask(self, method, path, auth=f"Bearer {TOKEN}", body=None):
        c = http.client.HTTPConnection("127.0.0.1", self.server.server_port, timeout=5)
        try:
            c.request(method, path, body=body, headers={"Authorization": auth} if auth else {})
            r = c.getresponse()
            return r.status, r.read()
        finally:
            c.close()

    def test_wakes_only_the_configured_pc(self):
        self.assertEqual(self.ask("POST", "/wake", body='{"mac":"11:22:33:44:55:66"}'), (204, b""))
        self.assertEqual(self.woken, [CONFIG.mac])

    def test_refuses_without_the_right_token(self):
        for auth in (None, "", "Bearer ", f"Bearer {TOKEN}x", TOKEN, "Bearer \xe9"):
            with self.subTest(auth):
                self.assertEqual(self.ask("POST", "/wake", auth)[0], 401)
                self.assertEqual(self.ask("GET", "/status", auth)[0], 401)
        self.assertEqual(self.woken, [])

    def test_status(self):
        code, body = self.ask("GET", "/status")
        self.assertEqual((code, json.loads(body)), (200, {"on": True}))

    def test_health_needs_no_token_and_says_nothing_about_the_pc(self):
        code, body = self.ask("GET", "/health", None)
        health = json.loads(body)
        self.assertEqual((code, health["service"], health["status"]), (200, "pc-wake", "ok"))
        self.assertIsInstance(health["timestamp"], str)
        self.assertNotIn(CONFIG.ip, body.decode())

    def test_other_paths_do_nothing(self):
        for method, path in (("GET", "/wake"), ("POST", "/status"), ("GET", "/"), ("POST", "/wake/x")):
            with self.subTest(path):
                self.assertEqual(self.ask(method, path)[0], 404)
        self.assertEqual(self.woken, [])

    def test_send_failure_is_reported(self):
        self.error = OSError("network is unreachable")
        self.assertEqual(self.ask("POST", "/wake")[0], 500)


if __name__ == "__main__":
    unittest.main()
