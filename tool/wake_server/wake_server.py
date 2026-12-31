#!/usr/bin/env python3
"""집 밖의 Taskbench 대신 WOL 신호를 보내는 작은 서버.

HTTPS 는 앞의 nginx 가 맡고, 이 프로그램은 서버 안(127.0.0.1)에서만 받는다. 설정 파일에 적은 PC 한 대만 깨운다.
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
from datetime import datetime, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from typing import NamedTuple

STREAM_PORT = 47989  # Vibepollo 가 켜져 있으면 답하는 포트
WAKE_PORT = 9
NAME = "pc-wake"  # nginx-conf 의 [service] name, pm2-conf 의 [app] name 과 같아야 한다


class Config(NamedTuple):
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


def make_server(config, port, wake=send_wake, status=is_on):
    expected = b"Bearer " + config.token.encode()
    started = time.monotonic()

    class Handler(BaseHTTPRequestHandler):
        server_version = "wake-server"
        sys_version = ""
        timeout = 10

        def do_GET(self):
            # 관리 화면이 토큰 없이 자주 부른다. PC 에 관한 것은 담지 않는다.
            if self.path == "/health":
                self._reply(200, {
                    "service": NAME,
                    "status": "ok",
                    "uptimeSec": int(time.monotonic() - started),
                    "pid": os.getpid(),
                    "timestamp": datetime.now(timezone.utc).isoformat(),
                })
            elif self._allowed():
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

        def log_request(self, code="-", size="-"):
            if self.path != "/health":
                super().log_request(code, size)

        def _reply(self, code, body=None):
            data = b"" if body is None else json.dumps(body).encode()
            self.send_response(code)
            self.send_header("Cache-Control", "no-store")
            if code != 204:
                self.send_header("Content-Type", "application/json")
                self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

    return ThreadingHTTPServer(("127.0.0.1", port), Handler)


def main():
    default = os.path.join(os.path.dirname(os.path.abspath(__file__)), "secrets", "wake.conf")
    args = argparse.ArgumentParser(description="WOL wake server")
    args.add_argument("--config", default=default)
    args.add_argument("--port", type=int, default=int(os.environ.get("PORT", 28091)))
    args = args.parse_args()
    try:
        config = load_config(args.config)
    except (OSError, KeyError, ValueError, configparser.Error) as e:
        sys.exit(f"{args.config}: {e}")
    server = make_server(config, args.port)
    print(f"listening on 127.0.0.1:{args.port}", flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == "__main__":
    main()
