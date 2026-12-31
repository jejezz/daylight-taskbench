import 'dart:io';

import 'package:daylight_taskbench/remote_pc/remote_pc_controller.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _pc = RemotePcSettings(host: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF');

void main() {
  late Directory dir;
  late File file;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('remote_pc_store');
    file = File('${dir.path}/app/remote_pc.json');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  RemotePcController controller(RemotePcStore store) {
    final c = RemotePcController(
      store,
      answering: (_) async => true,
      probe: (_, _) async => false,
      installed: (_) async => true,
      addresses: () async => const [],
      paired: (_) async => true,
      readThisPc: (_) async => null,
      moonlightPcs: () async => const [],
      throughVpn: (_) async => null,
    );
    addTearDown(c.dispose);
    return c;
  }

  test('설정과 믿은 인증서가 저장되고, 깨진 파일은 기본값이 된다', () {
    final store = RemotePcStore(file)..save(_pc);
    store.trustCertificate('a:1', 'AAA');
    store.trustCertificate('b:2', 'BBB');
    store.save(const RemotePcSettings(host: 'x', mac: 'AA:BB:CC:DD:EE:FF'), was: _pc);
    final again = RemotePcStore(file);
    expect((again.load()!.host, again.load()!.mac), ('x', _pc.mac));
    expect((again.certificateOf('a:1'), again.certificateOf('b:2'), again.certificateOf('c:3')), ('AAA', 'BBB', null));
    expect(file.parent.listSync(), hasLength(1));
    for (final broken in ['{oops', '[]', '{"settings":[],"certificates":1}']) {
      file.writeAsStringSync(broken);
      expect(again.load()!.isEmpty, isTrue);
      expect(again.certificateOf('a:1'), isNull);
    }
  });

  test('역할은 파일에 기억되고, 역할이 없는 예전 파일도 그대로 읽는다', () async {
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('{"settings":{"host":"192.168.0.10","mac":"AA:BB:CC:DD:EE:FF","app":"parsec"}}');
    final a = controller(RemotePcStore(file)), b = controller(RemotePcStore(file));
    expect((a.role, a.settings.host, a.settings.app), (null, _pc.host, RemoteApp.parsec));
    await a.chooseRole(PcRole.client);
    expect(RemotePcStore(file).load()!.role, PcRole.client);
    expect((a.settings.host, a.settings.app), (_pc.host, RemoteApp.parsec));
    // 다른 창에서 고른 역할은 보던 화면을 바꾸지 않는다.
    await b.chooseRole(PcRole.host);
    await a.check();
    expect(a.role, PcRole.client);
    expect(controller(RemotePcStore(file)).role, PcRole.host);
    file.writeAsStringSync('{"settings":{"role":"later"}}');
    expect(RemotePcStore(file).load()!.role, isNull);
  });

  test('창이 여럿이어도 서로 바꾼 칸을 지우지 않는다', () async {
    final a = controller(RemotePcStore(file)), b = controller(RemotePcStore(file));
    await a.save(_pc);
    await b.save(b.settings.copyWith(connectWhenOn: false));
    expect((b.settings.host, b.settings.connectWhenOn), (_pc.host, false));
    await a.check();
    expect((a.settings.mac, a.settings.connectWhenOn), (_pc.mac, false));
    // 비운 칸도 바꾼 것이다.
    await a.save(a.settings.copyWith(host: ''));
    expect(RemotePcStore(file).load()!.host, isEmpty);
  });

  test('저장하지 못하면 알리고, 이 창에서는 바꾼 값을 계속 쓴다', () async {
    // 폴더 자리에 파일이 있어 만들 수 없다.
    final blocker = File('${dir.path}/app')..writeAsStringSync('');
    final c = controller(RemotePcStore(file));
    await c.save(_pc);
    expect((c.notice, c.settings.host), (PcNotice.saveFailed, _pc.host));
    blocker.deleteSync();
    await c.save(c.settings.copyWith(connectWhenOn: false));
    expect(c.notice, isNull);
    final saved = RemotePcStore(file).load()!;
    expect((saved.host, saved.mac, saved.connectWhenOn), (_pc.host, _pc.mac, false));
  });

  test('예전 자리의 값을 한 번만 옮긴다', () async {
    SharedPreferences.setMockInitialValues({
      RemotePcStore.settingsKey: '{"host":"192.168.0.10","mac":"AA:BB:CC:DD:EE:FF"}',
      RemotePcStore.certificatesKey: '{"a:1":"AAA"}',
    });
    final legacy = await SharedPreferences.getInstance();
    final store = RemotePcStore(file, legacy: legacy);
    expect((store.load()!.host, store.certificateOf('a:1')), (_pc.host, 'AAA'));
    store.save(const RemotePcSettings(host: 'new'), was: store.load()!);
    expect(RemotePcStore(file, legacy: legacy).load()!.host, 'new');
  });

  test('파일 자리는 공용 설정과 같은 폴더다', () {
    expect(
      remotePcFile(environment: {'APPDATA': r'C:\Users\me\AppData\Roaming'}, windows: true).path,
      r'C:\Users\me\AppData\Roaming\Jongyun Ahn\Daylight Taskbench\remote_pc.json',
    );
    expect(
      remotePcFile(environment: {'HOME': '/Users/me'}, windows: false).path,
      '/Users/me/Library/Application Support/art.zoomon.daylighttaskbench.dev/remote_pc.json',
    );
    final rc = File('windows/runner/Runner.rc').readAsStringSync();
    expect(rc, allOf(contains('"CompanyName", "Jongyun Ahn"'), contains('"ProductName", "Daylight Taskbench"')));
  });
}
