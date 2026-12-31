#!/usr/bin/env python3
"""집 밖의 Taskbench 대신 WOL 신호를 보내는 작은 서버.

HTTPS 는 앞의 nginx 가 맡고, 이 프로그램은 서버 안에서만 받는다. 설정 파일에 적은 PC 한 대만 깨운다.
설치 방법은 같은 폴더의 README.md.
"""

import argparse
import configparser
import hmac
import ipaddress
import json
import os
import re
import socket
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import NamedTuple

STREAM_PORT = 47989  # Vibepollo 가 켜져 있으면 답하는 포트
WAKE_PORT = 9


class Config(NamedTuple):
    listen: str
    port: int
    token: str
    mac: bytes
    ip: str
    broadcast: str


def load_config(path):
    parser = configparser.ConfigParser(interpolation=None)
    with open(path, encoding="utf-8") as f:
        parser.read_file(f)
    server, pc = parser["server"], parser["pc"]

    token = server.get("token", "").strip()
    if not re.fullmatch(r"[0-9A-Za-z_-]{32,}", token):
        raise ValueError("token: openssl rand -hex 32 로 만든 값을 적으세요")
    mac = re.sub(r"[\s:.\-]", "", pc.get("mac", ""))
    if not re.fullmatch(r"[0-9A-Fa-f]{12}", mac):
        raise ValueError("mac: AA:BB:CC:DD:EE:FF 처럼 적으세요")
    ip = str(ipaddress.IPv4Address(pc.get("ip", "").strip()))
    broadcast = pc.get("broadcast", "").strip() or ip.rsplit(".", 1)[0] + ".255"
    return Config(
        listen=server.get("listen", "127.0.0.1").strip(),
        port=server.getint("port", 8790),
        token=token,
        mac=bytes.fromhex(mac),
        ip=ip,
        broadcast=str(ipaddress.IPv4Address(broadcast)),
    )


def magic_packet(mac):
    return b"\xff" * 6 + mac * 16


def send_wake(config, port=WAKE_PORT):
    packet = magic_packet(config.mac)
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
        s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
        # UDP 는 잃어버릴 수 있어 세 번 보낸다.
        for i in range(3):
            if i:
                time.sleep(0.1)
            s.sendto(packet, (config.broadcast, port))


def is_on(config, port=STREAM_PORT):
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.settimeout(2)
        try:
            s.connect((config.ip, port))
            return True
        except OSError:
            return False


def make_server(config, wake=send_wake, status=is_on):
    expected = b"Bearer " + config.token.encode()

    class Handler(BaseHTTPRequestHandler):
        server_version = "wake-server"
        sys_version = ""
        timeout = 10

        def do_GET(self):
            if self._allowed():
                if self.path == "/status":
                    self._reply(200, {"on": status(config)})
                else:
                    self._reply(404)

        def do_POST(self):
            if self._allowed():
                if self.path == "/wake":
                    self._wake()
                else:
                    self._reply(404)

        def _wake(self):
            # 요청 본문은 읽지 않는다. 무엇이 와도 설정한 PC 만 깨운다.
            try:
                wake(config)
            except OSError as e:
                self.log_error("wake failed: %s", e)
                self._reply(500, {"error": "send"})
            else:
                self._reply(204)

        def _allowed(self):
            given = self.headers.get("Authorization", "").encode("latin-1", "replace")
            if hmac.compare_digest(given, expected):
                return True
            self._reply(401)
            return False

        def _reply(self, code, body=None):
            data = b"" if body is None else json.dumps(body).encode()
            self.send_response(code)
            self.send_header("Cache-Control", "no-store")
            if code != 204:
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

    return ThreadingHTTPServer((config.listen, config.port), Handler)


def main():
    # systemd 의 LoadCredential 로 넘긴 설정은 이 폴더에 있다.
    default = os.path.join(os.environ.get("CREDENTIALS_DIRECTORY", "/etc/wake-server"), "wake.conf")
    args = argparse.ArgumentParser(description="WOL wake server")
    args.add_argument("--config", default=default)
    path = args.parse_args().config
    try:
        config = load_config(path)
    except (OSError, KeyError, ValueError, configparser.Error) as e:
        sys.exit(f"{path}: {e}")
    server = make_server(config)
    print(f"listening on {config.listen}:{config.port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
