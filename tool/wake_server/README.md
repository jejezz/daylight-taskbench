# 깨우기 서버 설치 (Linux + nginx)

집 밖의 Taskbench가 부르면 댁내 서버가 PC로 WOL 신호를 보낸다. 배경과 보안은 [계획서](../../docs/REMOTE_WAKE.md)에 있다.

```
Taskbench ──HTTPS──▶ nginx ──▶ wake_server.py (127.0.0.1:8790) ──WOL──▶ PC
```

**필요한 것**
- PC와 **같은 네트워크**에 있는 Linux 서버. Python 3.7 이상, systemd 247 이상(Ubuntu 22.04, Debian 11부터). `systemctl --version`으로 본다.
- 정식 인증서로 HTTPS가 되는 nginx. 443 포트가 밖에서 서버로 들어와야 한다.
- 공유기에서 WOL로 켜지는 것을 이미 확인한 PC.

아래의 `home.example.com`과 PC 주소는 자기 것으로 바꾼다. 실제 값과 토큰은 이 저장소에 올리지 않는다.

## 1. 프로그램 놓기

서버에서:

```bash
sudo mkdir -p /opt/wake-server /etc/wake-server
cd /tmp
base=https://raw.githubusercontent.com/jejezz/daylight-taskbench/staging/tool/wake_server
curl -fsSO $base/wake_server.py -O $base/wake.conf.example -O $base/wake-server.service
sudo install -m 644 wake_server.py /opt/wake-server/
sudo install -m 600 wake.conf.example /etc/wake-server/wake.conf
sudo install -m 644 wake-server.service /etc/systemd/system/
```

## 2. 설정하기

토큰을 만들어 설정 파일에 넣는다.

```bash
sudo sed -i "s/^token =.*/token = $(openssl rand -hex 32)/" /etc/wake-server/wake.conf
```

PC의 `ip`와 `mac`을 고친다. 공유기의 WOL 목록에 있는 MAC과 같아야 한다.

```bash
sudo nano /etc/wake-server/wake.conf
```

## 3. 켜고, 서버 안에서 시험하기

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now wake-server
systemctl status wake-server
```

`listening on 127.0.0.1:8790`이 보이면 된다. 안 뜨면 `journalctl -u wake-server`에 이유가 나온다.

이제 **PC를 끄고** 시험한다. nginx를 거치기 전에 여기서 켜지는지 먼저 본다.

```bash
TOKEN=$(sudo sed -n 's/^token = //p' /etc/wake-server/wake.conf)
curl -i -X POST -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8790/wake
```

`204`가 오고 PC가 켜져야 한다. 1~2분 뒤 켜졌는지 확인한다.

```bash
curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:8790/status
```

`{"on": true}`면 PC가 켜지고 Vibepollo까지 답한 것이다.

**`204`인데 켜지지 않으면** 신호가 PC에 닿지 않은 것이다.
- `ip route get <PC의 IP>`에 `via`가 보이면 서버와 PC가 다른 네트워크다.
- `mac`이 공유기의 WOL 목록과 같은지 본다.
- 서브넷이 /24가 아니면 `broadcast`를 적는다. `ip -4 addr`의 `brd` 뒤 주소다.

설정을 고쳤으면 `sudo systemctl restart wake-server`를 한다.

## 4. nginx에 연결하기

`/etc/nginx/conf.d/wake-limit.conf`를 새로 만든다. 토큰을 마구 넣어 보는 것을 막는다.

```nginx
limit_req_zone $binary_remote_addr zone=wake:1m rate=30r/m;
```

이미 쓰는 HTTPS `server { … }` 블록(`listen 443 ssl`이 있는 곳) 안에 넣는다.

```nginx
location /pc/ {
    limit_req zone=wake burst=10 nodelay;
    limit_req_status 429;
    client_max_body_size 1k;
    proxy_pass http://127.0.0.1:8790/;
}
```

`proxy_pass` 끝의 `/`를 빼면 안 된다. `/pc/wake`를 `/wake`로 바꿔 넘기는 역할이다. 80 포트의 `server` 블록에는 넣지 않는다.

```bash
sudo nginx -t && sudo systemctl reload nginx
```

## 5. 밖에서 시험하기

맥을 휴대폰 핫스팟에 연결하고, PC를 끈 뒤 시험한다. 토큰을 물으면 붙여 넣는다(화면에 보이지 않는다).

```bash
read -rs TOKEN
```

```bash
curl -i -X POST -H "Authorization: Bearer $TOKEN" https://home.example.com/pc/wake
```

| 결과 | 뜻 |
|---|---|
| `204` | 신호를 보냈다. PC가 켜지면 끝이다 |
| `401` | 토큰이 다르다 |
| `404` | `location`이 다른 `server` 블록에 있거나 `proxy_pass` 끝의 `/`가 빠졌다 |
| `429` | 너무 자주 불렀다. 잠시 뒤 다시 한다 |
| `500` | 서버가 신호를 보내지 못했다. `journalctl -u wake-server`를 본다 |
| `502` | 깨우기 프로그램이 꺼졌다. RHEL 계열이면 `sudo setsebool -P httpd_can_network_connect 1`도 확인한다 |
| 인증서 오류 | 정식 인증서가 아니다. `-k`로 넘기지 말고 인증서를 고친다. Taskbench도 받지 않는다 |

## 토큰 바꾸기

2의 토큰 만들기를 다시 하고 `sudo systemctl restart wake-server`를 한다. 이전 토큰은 바로 막힌다.

## nginx가 Docker 안에 있을 때

컨테이너의 `127.0.0.1`은 서버가 아니라서 위 설정으로는 `502`가 난다. 깨우기 프로그램은 컨테이너에 넣지 말고, 설정의 `listen`을 Docker 브리지 주소(`ip -4 addr show docker0`, 보통 `172.17.0.1`)로, `proxy_pass`도 같은 주소로 바꾼다. compose로 만든 네트워크면 주소가 다를 수 있다. `0.0.0.0`으로 열지 않는다.
