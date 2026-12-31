import 'dart:io';

import 'package:daylight_taskbench/remote_pc/pc_probe.dart';
import 'package:daylight_taskbench/remote_pc/pin_pairing.dart';
import 'package:daylight_taskbench/remote_pc/remote_launcher.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_controller.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/wake_on_lan.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pc = RemotePcSettings(host: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF');

Future<RemotePcStore> _store([RemotePcSettings settings = _pc]) async {
  SharedPreferences.setMockInitialValues({});
  final store = RemotePcStore(await SharedPreferences.getInstance());
  await store.save(settings);
  return store;
}

void main() {
  group('입력값', () {
    test('MAC 은 여러 표기를 받아 한 가지로 맞춘다', () {
      for (final s in ['aa:bb:cc:dd:ee:ff', 'AA-BB-CC-DD-EE-FF', 'aabb.ccdd.eeff', ' aabbccddeeff ']) {
        expect(normalizeMac(s), 'AA:BB:CC:DD:EE:FF', reason: s);
      }
      for (final s in ['', 'aa:bb:cc:dd:ee', 'gg:bb:cc:dd:ee:ff', 'aa:bb:cc:dd:ee:ff:00']) {
        expect(normalizeMac(s), isNull, reason: s);
      }
    });

    test('공유기 주소는 http(s)만 받고, 앞이 없으면 http 로 본다', () {
      expect(parseWebAddress('192.168.0.1').toString(), 'http://192.168.0.1');
      expect(parseWebAddress('203.0.113.5:8080')?.port, 8080);
      expect(parseWebAddress('https://router.example')?.port, 443);
      for (final s in ['', 'a b', 'file:///etc/passwd', 'javascript://x']) {
        expect(parseWebAddress(s), isNull, reason: s);
      }
    });

    test('PC 주소에는 IP·이름만 된다', () {
      expect(isValidHost('192.168.0.10'), isTrue);
      expect(isValidHost('my-pc.local'), isTrue);
      for (final s in ['http://x', '-n', 'a b', 'x/y', '1.2.3.4:22']) {
        expect(isValidHost(s), isFalse, reason: s);
      }
    });
  });

  group('WOL', () {
    test('매직 패킷은 FF 여섯 번 + MAC 열여섯 번이다', () {
      final p = magicPacket('01-02-03-04-05-06');
      expect(p, hasLength(102));
      expect(p.sublist(0, 6), everyElement(0xFF));
      expect(p.sublist(6, 12), [1, 2, 3, 4, 5, 6]);
      expect(p.sublist(96), [1, 2, 3, 4, 5, 6]);
      expect(() => magicPacket('x'), throwsFormatException);
    });

    test('방송 주소', () {
      expect(subnetBroadcast('192.168.0.10'), '192.168.0.255');
      expect(subnetBroadcast('my-pc'), isNull);
    });
  });

  test('포트 확인: 열림은 true, 거절은 false', () async {
    final server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    expect(await probePort('127.0.0.1', server.port), isTrue);
    final port = server.port;
    await server.close();
    expect(await probePort('127.0.0.1', port), isFalse);
  });

  test('설정과 믿은 인증서는 저장되고, 깨진 값은 기본값이 된다', () async {
    final store = await _store();
    await store.trustCertificate('a:1', 'AAA');
    await store.trustCertificate('b:2', 'BBB');
    expect(store.certificateOf('a:1'), 'AAA');
    expect(store.certificateOf('c:3'), isNull);
    expect(store.load().mac, _pc.mac);
    SharedPreferences.setMockInitialValues({RemotePcStore.settingsKey: '{oops', RemotePcStore.certificatesKey: '[]'});
    final broken = RemotePcStore(await SharedPreferences.getInstance());
    expect(broken.load().isEmpty, isTrue);
    expect(broken.certificateOf('a:1'), isNull);
  });

  test('Moonlight 는 주소를 알면 바로 바탕 화면으로 붙는다', () {
    expect(macOpenArguments(RemoteApp.moonlight, '10.0.0.2'), ['-n', '-a', 'Moonlight', '--args', 'stream', '10.0.0.2', 'Desktop']);
    expect(macOpenArguments(RemoteApp.moonlight, ''), ['-a', 'Moonlight']);
    expect(macOpenArguments(RemoteApp.parsec, '10.0.0.2'), ['-a', 'Parsec']);
  });

  test('Windows 설치 위치: Parsec 은 사용자 폴더도 본다', () {
    const env = {'ProgramFiles': r'D:\Apps', 'APPDATA': r'C:\Users\me\AppData\Roaming'};
    expect(windowsExeCandidates(RemoteApp.moonlight, env), [r'D:\Apps\Moonlight Game Streaming\Moonlight.exe']);
    expect(windowsExeCandidates(RemoteApp.parsec, env), [
      r'D:\Apps\Parsec\parsecd.exe',
      r'C:\Users\me\AppData\Roaming\Parsec\parsecd.exe',
    ]);
  });

  test('연결 거절은 OS 마다 번호가 다르다', () {
    for (final code in [61, 111, 10061, 1225]) {
      expect(isRefused(code), isTrue);
    }
    expect(isRefused(10060), isFalse);
    expect(isRefused(null), isFalse);
  });

  group('켜기', () {
    late List<String> log;
    setUp(() => log = []);

    Future<RemotePcController> make({
      RemotePcSettings settings = _pc,
      List<bool> answers = const [false, false, true],
      List<bool?> stream = const [null, true],
      Object? wakeError,
      bool installed = true,
      bool? paired = true,
      List<bool?> pairedSteps = const [],
      List<bool> running = const [false],
      Duration limit = const Duration(seconds: 5),
    }) async {
      var a = 0, s = 0, p = 0, r = 0;
      final c = RemotePcController(
        await _store(settings),
        wake: (mac, host) async {
          log.add('wake $mac');
          if (wakeError != null) throw wakeError;
        },
        answering: (_) async => answers[a < answers.length ? a++ : answers.length - 1],
        probe: (_, port) async {
          log.add('probe $port');
          return stream[s < stream.length ? s++ : stream.length - 1];
        },
        launch: (app, host) async {
          log.add('open ${app.name} $host');
          return installed;
        },
        installed: (_) async => installed,
        paired: (_) async => p < pairedSteps.length ? pairedSteps[p++] : (pairedSteps.isEmpty ? paired : pairedSteps.last),
        moonlightRunning: () async => running[r < running.length ? r++ : running.length - 1],
        startPair: (host, pin) async {
          log.add('pair $host ${pin.length}');
          return installed;
        },
        addresses: () async => const ['192.168.0.20'],
        pollEvery: const Duration(milliseconds: 1),
        wakeLimit: limit,
      );
      addTearDown(c.dispose);
      return c;
    }

    test('켜질 때까지 기다리고, 스트리밍 서버가 뜨면 접속한다', () async {
      final c = await make();
      await c.wake();
      expect(c.status, PcStatus.on);
      expect(c.notice, isNull);
      expect(log, ['wake ${_pc.mac}', 'probe $streamHostPort', 'probe $streamHostPort', 'open moonlight 192.168.0.10',
        // 켜졌으니 못 했던 PC 쪽 점검을 이어서 한다.
        'probe $streamHostPort',
      ]);
      expect(c.checks, isNotEmpty);
    });

    test('바로 접속을 껐으면 켜기만 한다', () async {
      final c = await make(settings: _pc.copyWith(connectWhenOn: false));
      await c.wake();
      expect(c.status, PcStatus.on);
      expect(log.where((l) => l.startsWith('open')), isEmpty);
    });

    test('답이 없으면 시간이 지나 멈추고 알린다', () async {
      final c = await make(answers: [false], limit: const Duration(milliseconds: 20));
      await c.wake();
      expect(c.status, PcStatus.noAnswer);
      expect(c.notice, PcNotice.wakeTimeout);
      expect(log.where((l) => l.startsWith('open')), isEmpty);
    });

    test('기다리기를 그만두면 나중에 켜져도 접속하지 않는다', () async {
      final c = await make(answers: [false]);
      final waking = c.wake();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(c.status, PcStatus.waking);
      c.stopWaiting();
      await waking;
      expect(c.status, PcStatus.unknown);
      expect(log, ['wake ${_pc.mac}']);
    });

    test('신호를 보내지 못하면 이유를 알린다', () async {
      final c = await make(wakeError: const SocketException('No route to host'));
      await c.wake();
      expect(c.notice, PcNotice.wakeFailed);
      expect(c.noticeDetail, 'No route to host');
    });

    test('MAC 이 없으면 켤 수 없고, PC 주소가 없으면 신호만 보낸다', () async {
      final noMac = await make(settings: const RemotePcSettings(host: 'pc'));
      expect(noMac.canWake, isFalse);
      final noHost = await make(settings: const RemotePcSettings(mac: 'AA:BB:CC:DD:EE:FF'));
      await noHost.wake();
      expect(noHost.notice, PcNotice.wakeSent);
      expect(noHost.status, PcStatus.unknown);
    });

    test('페어링 전이면 접속하지 않고 알린다', () async {
      final c = await make(paired: false);
      await c.connect(RemoteApp.moonlight);
      expect(log, isEmpty);
      expect(c.notice, PcNotice.notPaired);
      await c.connect(RemoteApp.parsec);
      expect(log.last, 'open parsec 192.168.0.10');
      expect(c.notice, isNull);
    });

    test('페어링: PIN 을 넘기고, 인증서가 저장되면 끝낸다', () async {
      final c = await make(pairedSteps: [false, true], running: [false, true]);
      final done = c.startPairing();
      expect(c.pairingPin, matches(r'^\d{4}$'));
      await done;
      expect(log.first, 'pair 192.168.0.10 4');
      expect(c.pairingPin, isNull);
      expect(c.notice, PcNotice.paired);
    });

    test('페어링: Moonlight 가 떠 있으면 시작하지 않고, 닫히면 실패로 끝낸다', () async {
      final open = await make(paired: false, running: [true]);
      await open.startPairing();
      expect(log, isEmpty);
      expect(open.notice, PcNotice.moonlightOpen);
      final closed = await make(paired: false, running: [false, true, false]);
      await closed.startPairing();
      expect(closed.notice, PcNotice.pairFailed);
      expect(closed.pairingPin, isNull);
    });

    test('페어링: 취소하면 알림 없이 멈춘다', () async {
      final c = await make(paired: false, running: [false, true]);
      final done = c.startPairing();
      await Future<void>.delayed(const Duration(milliseconds: 5));
      c.cancelPairing();
      await done;
      expect(c.pairingPin, isNull);
      expect(c.notice, isNull);
    });

    test('페어링 인자와 PIN', () {
      expect(pairArguments('10.0.0.2', '0042'), ['pair', '10.0.0.2', '--pin', '0042']);
      for (var i = 0; i < 50; i++) {
        expect(newPin(), matches(r'^\d{4}$'));
      }
    });

    test('Moonlight 가 떠 있으면 하나 더 띄우지 않고 그 창을 연다', () async {
      final c = await make(running: [true, false]);
      await c.connect(RemoteApp.moonlight);
      expect(log, ['open moonlight ']);
      expect(c.notice, PcNotice.alreadyOpen);
      await c.connect(RemoteApp.moonlight);
      expect(log.last, 'open moonlight 192.168.0.10');
      expect(c.notice, isNull);
    });

    test('빠르게 두 번 눌러도 하나만 띄운다', () async {
      final c = await make();
      await Future.wait([c.connect(RemoteApp.moonlight), c.connect(RemoteApp.moonlight)]);
      expect(log, ['open moonlight 192.168.0.10']);
    });

    group('외부 주소', () {
      const both = RemotePcSettings(host: '192.168.0.10', wanHost: 'home.example.org', mac: 'AA:BB:CC:DD:EE:FF');

      /// [open]에 있는 주소에서만 Vibepollo 가 답한다.
      Future<RemotePcController> at({required bool answers, required Set<String> open}) async {
        final c = RemotePcController(
          await _store(both),
          answering: (_) async => answers,
          probe: (host, _) async => open.contains(host) ? true : null,
          launch: (_, host) async {
            log.add(host);
            return true;
          },
          installed: (_) async => true,
          paired: (_) async => true,
          moonlightRunning: () async => false,
          addresses: () async => const [],
        );
        addTearDown(c.dispose);
        await c.check();
        await c.connect(RemoteApp.moonlight);
        return c;
      }

      test('집 안에서는 집 안 주소로 접속한다', () async {
        final c = await at(answers: true, open: {both.host, both.wanHost});
        expect((c.status, c.away, log.last), (PcStatus.on, false, both.host));
      });

      test('집 밖에서는 외부 주소로 접속한다', () async {
        final c = await at(answers: false, open: {both.wanHost});
        expect((c.status, c.away, log.last), (PcStatus.on, true, both.wanHost));
      });

      test('밖에 같은 주소의 다른 기기가 있어도 외부 주소를 고른다', () async {
        final c = await at(answers: true, open: {both.wanHost});
        expect((c.away, log.last), (true, both.wanHost));
      });

      test('Vibepollo 가 꺼진 집 안의 PC 는 켜진 것으로 본다', () async {
        final c = await at(answers: true, open: {});
        expect((c.status, c.away), (PcStatus.on, false));
      });

      test('저장하고 다시 읽는다', () => expect(RemotePcSettings.fromJson(both.toJson()).wanHost, both.wanHost));
    });

    test('접속 앱이 없으면 알린다', () async {
      final c = await make(installed: false);
      await c.connect(RemoteApp.parsec);
      expect(c.notice, PcNotice.appMissing);
      expect(c.noticeDetail, 'Parsec');
    });
  });
}
