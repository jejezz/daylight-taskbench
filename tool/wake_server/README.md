# 깨우기 서버 (pc-wake)

집 밖의 Taskbench가 부르면 댁내 서버가 PC로 WOL 신호를 보낸다. 배경과 보안은 [계획서](../../docs/REMOTE_WAKE.md)에 있다.

```
Taskbench ──HTTPS──▶ nginx /pc-wake/ ──▶ wake_server.py (127.0.0.1:28091) ──WOL──▶ PC
```

이 폴더는 댁내 서버의 서비스 저장소(WebServices)에 `services/pc-wake/`로 넣는 **plug-in**이다. 경로는 `nginx-conf/`, 실행은 `pm2-conf/`에 선언하고, 그 저장소의 도구가 nginx 설정과 pm2 앱을 만든다. **생성된 nginx 설정 파일은 손으로 고치지 않는다.**

**필요한 것**: PC와 같은 네트워크의 서버, `/usr/bin/python3`(3.7 이상), 정식 인증서, 공유기에서 WOL로 켜지는 것을 확인한 PC.

아래 명령은 모두 서버의 **WebServices 저장소 폴더에서** 실행한다. 실제 주소와 토큰은 어느 저장소에도 올리지 않는다.

## 1. 지금 상태 확인

넣기 전에 본다. nginx 반영은 모든 서비스의 경로를 다시 쓰므로, 이미 어긋난 것이 있으면 그것까지 함께 반영된다.

```bash
./check-all.sh -q
./nginx/install_nginx_stack.sh --check
ss -ltn | grep ':28091 '
```

어긋난 것이 있거나 28091을 이미 쓰고 있으면 먼저 해결한다. 포트를 바꾸려면 `nginx-conf/service.ini`와 `pm2-conf/app.ini` 두 곳을 같이 고친다.

## 2. 넣고 설정하기

```bash
mkdir -p services/pc-wake
curl -fsSL https://codeload.github.com/jejezz/daylight-taskbench/tar.gz/refs/heads/staging | tar xz --strip-components=3 -C services/pc-wake daylight-taskbench-staging/tool/wake_server
install -d -m 700 services/pc-wake/secrets
install -m 600 services/pc-wake/wake.conf.example services/pc-wake/secrets/wake.conf
sed -i "s/^token =.*/token = $(openssl rand -hex 32)/" services/pc-wake/secrets/wake.conf
```

PC의 `ip`와 `mac`을 적는다. MAC은 공유기의 WOL 목록과 같아야 한다.

```bash
nano services/pc-wake/secrets/wake.conf
```

## 3. pm2로 켜기

```bash
node pm2/ecosystem.config.js --check
(cd pm2 && pm2 start ecosystem.config.js --only pc-wake)
curl -s http://127.0.0.1:28091/health
```

`"service": "pc-wake"`가 보이면 저장한다. 안 뜨면 `pm2 logs pc-wake`에 이유가 나온다.

```bash
pm2 save
```

## 4. PC를 끄고 깨워 보기

nginx에 연결하기 전에 여기서 켜지는지 먼저 본다. PC를 완전히 끈 뒤:

```bash
TOKEN=$(sed -n 's/^token = //p' services/pc-wake/secrets/wake.conf)
curl -i -X POST -H "Authorization: Bearer $TOKEN" http://127.0.0.1:28091/wake
```

`204`가 오고 PC가 켜져야 한다. 1~2분 뒤:

```bash
curl -H "Authorization: Bearer $TOKEN" http://127.0.0.1:28091/status
```

`{"on": true}`면 PC가 켜지고 Vibepollo까지 답한 것이다.

**`204`인데 켜지지 않으면** 신호가 PC에 닿지 않은 것이다. nginx로 넘어가지 않는다.
- `ip route get <PC의 IP>`에 `via`가 보이면 서버와 PC가 다른 네트워크다.
- `mac`이 공유기의 WOL 목록과 같은지 본다.
- 서브넷이 /24가 아니면 `broadcast`를 적는다.

설정을 고쳤으면 `pm2 restart pc-wake`를 한다.

## 5. nginx에 연결하기

```bash
./nginx/install_nginx_stack.sh --check
```

충돌이 없고 달라진 것이 `pc-wake`뿐이면 반영한다.

```bash
sudo ./nginx/install_nginx_stack.sh --skip-install
```

```bash
./nginx/install_nginx_stack.sh --check
./check-all.sh -q
```

1에서 본 것보다 나빠지지 않았는지 확인한다.

## 6. 밖에서 시험하기

맥을 휴대폰 핫스팟에 연결하고 PC를 끈다. 토큰은 붙여 넣어도 화면에 보이지 않는다.

```bash
read -rs TOKEN
```

```bash
curl -i -X POST -H "Authorization: Bearer $TOKEN" https://home.example.com/pc-wake/wake
```

| 결과 | 뜻 |
|---|---|
| `204` | 신호를 보냈다. PC가 켜지면 끝이다 |
| `401` | 토큰이 다르다 |
| `404` | 5의 nginx 반영이 안 됐다 |
| `500` | 서버가 신호를 보내지 못했다. `pm2 logs pc-wake`를 본다 |
| `502` | 깨우기 서버가 꺼졌다. `pm2 list`를 본다 |
| 인증서 오류 | 정식 인증서가 아니다. `-k`로 넘기지 말고 인증서를 고친다. Taskbench도 받지 않는다 |

## 바꾸기와 지우기

- **새 버전**: 2의 `curl … | tar …` 줄만 다시 실행하고 `pm2 restart pc-wake`. `secrets/`는 그대로 남는다. 선언 파일이 바뀌었으면 3과 5를 다시 한다.
- **토큰 바꾸기**: 2의 `sed` 줄을 다시 실행하고 `pm2 restart pc-wake`. 이전 토큰은 바로 막힌다.
- **지우기**: `pm2 delete pc-wake && pm2 save`, `services/pc-wake` 폴더를 지운 뒤 5의 nginx 반영을 다시 한다.
