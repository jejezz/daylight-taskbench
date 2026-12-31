// "페어링 시작": 같은 PIN 을 Moonlight 와 Vibepollo 양쪽에 넣는다 (macOS).
// 로그인과 "보내기"는 사람이 한다 — PC 접속을 허락하는 일이라 대신 누르지 않는다.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

/// 네 자리 PIN. 한 번 쓰고 버린다.
String newPin([Random? random]) => (random ?? Random.secure()).nextInt(10000).toString().padLeft(4, '0');

/// Moonlight 가 [pin]으로 페어링을 시작하게 하는 `open` 인자.
List<String> pairArguments(String host, String pin) => ['-n', '-a', 'Moonlight', '--args', 'pair', host, '--pin', pin];

/// Moonlight 를 페어링 상태로 띄웠으면 true, 설치돼 있지 않으면 false.
Future<bool> launchPairing(String host, String pin) async {
  try {
    return (await Process.run('/usr/bin/open', pairArguments(host, pin))).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

Future<bool> isMoonlightRunning() async {
  try {
    if (Platform.isWindows) {
      final list = await Process.run('tasklist', ['/NH', '/FI', 'IMAGENAME eq Moonlight.exe']);
      return '${list.stdout}'.contains('Moonlight.exe');
    }
    return (await Process.run('/usr/bin/pgrep', ['-x', 'Moonlight'])).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

/// Vibepollo 에 등록할 이 컴퓨터의 이름.
String thisComputerName() {
  final name = Platform.localHostname.split('.').first;
  return name.isEmpty ? 'Taskbench' : name;
}

/// 로그인한 뒤 PIN 화면이 나타나면 두 칸을 채우는 스크립트. 사람이 적은 값은 바꾸지 않고, 보내지도 않는다.
/// 새 웹 화면은 PIN 입력이 `/clients`가 아니라 `/pair`에 있어 그쪽으로 옮겨 간다.
String fillPinScript(String pin, String name) =>
    '''
(() => {
  clearInterval(window.__taskbenchPair);
  const put = (input, value) => {
    if (input.value) return;
    Object.getOwnPropertyDescriptor(HTMLInputElement.prototype, 'value').set.call(input, value);
    input.dispatchEvent(new Event('input', { bubbles: true }));
  };
  window.__taskbenchPair = setInterval(() => {
    if (location.pathname === '/clients' && document.querySelector('a[href="/devices"]')) {
      location.replace('/pair');
      return;
    }
    if (location.pathname !== '/clients' && location.pathname !== '/pair') return;
    const pin = document.querySelector('form input[autocomplete="one-time-code"]');
    if (!pin) return;
    clearInterval(window.__taskbenchPair);
    const name = [...pin.closest('form').querySelectorAll('input')].find((i) => i !== pin && i.type !== 'hidden');
    put(pin, ${jsonEncode(pin)});
    if (name) put(name, ${jsonEncode(name)});
    pin.scrollIntoView({ block: 'center' });
  }, 400);
})();
''';
