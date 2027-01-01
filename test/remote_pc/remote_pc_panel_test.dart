import 'dart:async';
import 'dart:io';

import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/remote_pc/lan_scan.dart';
import 'package:daylight_taskbench/remote_pc/moonlight_pairing.dart';
import 'package:daylight_taskbench/remote_pc/pc_probe.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_controller.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_store.dart';
import 'package:daylight_taskbench/remote_pc/this_pc.dart';
import 'package:daylight_taskbench/remote_pc/ui/remote_pc_panel.dart';
import 'package:daylight_taskbench/remote_pc/ui/remote_web_screen.dart';
import 'package:daylight_taskbench/remote_pc/ui/web_pane.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _full = RemotePcSettings(
  host: '192.168.0.10',
  mac: 'AA:BB:CC:DD:EE:FF',
  routerLan: 'http://192.168.0.1',
  routerWan: 'http://203.0.113.5:8080',
);

Future<RemotePcController> _pump(
  WidgetTester tester,
  RemotePcSettings settings, {
  Size size = const Size(900, 700),
  Locale locale = const Locale('ko'),
  bool on = true,
  bool atHome = true,
  Set<RemoteApp> installed = const {RemoteApp.moonlight, RemoteApp.parsec},
  bool streamHost = true,
  LanScan scan = const LanScan(),
  bool? paired = true,
  bool Function() moonlightRunning = _never,
  ThisPc? thisPc,
  PcRole? role = PcRole.client,
  List<MoonlightPc> known = const [],
  bool embed = false,
  void Function(WidgetBuilder)? onCover,
}) async {
  _opened.clear();
  final dir = Directory.systemTemp.createTempSync('remote_pc_screen');
  addTearDown(() => dir.deleteSync(recursive: true));
  final store = RemotePcStore(File('${dir.path}/remote_pc.json'))..save(settings.copyWith(role: role));
  final controller = RemotePcController(
    store,
    wake: (_, _) async {},
    answering: (_) async => on,
    probe: (_, port) async => port == streamHostPort ? streamHost : (atHome ? true : null),
    launch: (_, _) async => false,
    installed: (a) async => installed.contains(a),
    addresses: () async => ['192.168.0.20'],
    findPcs: () async => scan,
    paired: (_) async => paired,
    startPair: (_, _) async => true,
    moonlightRunning: () async => moonlightRunning(),
    readThisPc: (_) async => thisPc,
    moonlightPcs: () async => known,
    throughVpn: (_) async => null,
  );
  addTearDown(controller.dispose);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.light(),
    locale: locale,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: RemotePcPanel(
        controller: controller,
        active: true,
        onOpenCover: onCover ?? (_) => fail('덮는 화면을 열지 않아야 한다'),
        embedWeb: embed,
        openUrl: (uri) async {
          _opened.add('$uri');
          return true;
        },
      ),
    ),
  ));
  await tester.pumpAndSettle();
  return controller;
}

bool _never() => false;

/// 브라우저로 연 주소.
final _opened = <String>[];

/// 지금 있는 곳에서 열리는 쪽으로 도드라진 공유기 단추인가.
bool _emphasized(WidgetTester tester, String label) =>
    find.ancestor(of: find.text(label), matching: find.byWidgetPredicate((w) => w is FilledButton)).evaluate().isNotEmpty;

void main() {
  const me = ThisPc(
    name: 'MY-PC',
    ip: '192.168.0.10',
    mac: 'AA:BB:CC:DD:EE:FF',
    wired: true,
    magicPacket: true,
    deviceWake: true,
    fastStartup: false,
  );

  testWidgets('처음에는 역할만 고르고, 고르면 그 역할의 점검만 보인다', (tester) async {
    final c = await _pump(tester, _full, role: null, installed: {}, streamHost: false, size: const Size(900, 1600));
    expect(find.text('이 컴퓨터의 역할을 고르세요'), findsOneWidget);
    expect(c.checks, isEmpty);
    expect(find.text('1 점검'), findsNothing);
    expect(find.text('켜기'), findsNothing);

    await tester.tap(find.text('접속하는 PC'));
    await tester.pumpAndSettle();
    expect(c.store.load()!.role, PcRole.client);
    expect(find.text('Moonlight: 설치가 필요합니다'), findsOneWidget);
    expect(find.text('Vibepollo가 없거나 실행되고 있지 않습니다'), findsNothing);
    expect(find.text('PC 검사 명령 복사'), findsNothing);

    await tester.tap(find.text('역할 바꾸기'));
    await tester.pumpAndSettle();
    expect(find.text('Moonlight: 설치가 필요합니다'), findsNothing);
    await tester.tap(find.text('원격 PC'));
    await tester.pumpAndSettle();
    expect(c.store.load()!.role, PcRole.host);
    expect(find.text('Vibepollo가 없거나 실행되고 있지 않습니다'), findsOneWidget);
    expect(find.text('Moonlight: 설치가 필요합니다'), findsNothing);
    // 등록한 주소는 역할을 바꿔도 그대로다.
    expect((c.settings.host, c.settings.mac, c.settings.routerWan), (_full.host, _full.mac, _full.routerWan));
  });

  testWidgets('할 일이 남아 있어도 연결로 넘어갈 수 있고, 자동으로는 넘어가지 않는다', (tester) async {
    await _pump(tester, _full, installed: {}, size: const Size(900, 1200));
    expect(find.text('켜기'), findsNothing);
    await tester.tap(find.text('연결로 계속'));
    await tester.pumpAndSettle();
    expect(find.text('켜기'), findsOneWidget);
    expect(find.text('1 점검 · 할 일 1'), findsOneWidget);
    await tester.tap(find.text('1 점검 · 할 일 1'));
    await tester.pumpAndSettle();
    expect(find.text('켜기'), findsNothing);
  });

  testWidgets('원격 PC 자신에서는 등록하지 않아도 주소와 켜기 설정을 바로 보인다', (tester) async {
    const bad = ThisPc(name: 'MY-PC', ip: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF', wired: true, magicPacket: false, deviceWake: true);
    final c = await _pump(tester, const RemotePcSettings(), role: PcRole.host, thisPc: bad, installed: const {}, streamHost: false);
    expect(find.text('PC 주소: 192.168.0.10'), findsOneWidget);
    expect(find.text('켜기(WOL): 고칠 설정이 있습니다 (Wake on Magic Packet)'), findsOneWidget);
    // 켜기 설정과 Vibepollo.
    expect(c.missing, 2);
    expect(c.settings.isEmpty, isTrue);
  });

  testWidgets('원격 PC 의 연결 단계는 접속에 필요한 주소와 PIN 입력을 보인다', (tester) async {
    // 접속하는 역할로 쓰며 다른 PC 를 등록했어도 자기 주소를 보인다.
    await _pump(tester, const RemotePcSettings(host: '192.168.0.99', mac: '11:22:33:44:55:66'), role: PcRole.host, thisPc: me);
    expect(find.text('192.168.0.10'), findsOneWidget);
    expect(find.text('AA:BB:CC:DD:EE:FF'), findsOneWidget);
    expect(find.text('PIN 입력 화면 열기'), findsOneWidget);
    expect(find.text('켜기'), findsNothing);
  });

  testWidgets('접속하는 PC 인데 이 컴퓨터를 등록했으면 고치라고 한다', (tester) async {
    await _pump(tester, _full, thisPc: me);
    expect(find.text('등록한 PC가 이 컴퓨터입니다'), findsOneWidget);
  });

  testWidgets('주소를 잘못 등록했어도 점검에서 바로 바꿀 수 있다', (tester) async {
    final c = await _pump(tester, _full, installed: {}, size: const Size(900, 1600));
    await tester.tap(find.text('바꾸기').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'PC의 IP 또는 이름'), '192.168.0.30');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(c.settings.host, '192.168.0.30');
    expect(c.role, PcRole.client);
    expect(find.text('PC 주소: 192.168.0.30'), findsOneWidget);
  });

  testWidgets('Moonlight 에 연결된 PC 와 주소가 다르면 알리고, 한 번에 바꾼다', (tester) async {
    final c = await _pump(
      tester,
      _full,
      paired: false,
      size: const Size(900, 1600),
      known: const [MoonlightPc(name: 'MY-PC', address: '192.168.0.30', mac: '11:22:33:44:55:66')],
    );
    expect(find.text('PC 주소: 192.168.0.10 (Moonlight에 연결된 PC와 다릅니다)'), findsOneWidget);
    await tester.tap(find.text('이 PC로 등록: MY-PC · 192.168.0.30'));
    await tester.pumpAndSettle();
    expect((c.settings.host, c.settings.mac), ('192.168.0.30', '11:22:33:44:55:66'));
    expect(c.settings.routerLan, _full.routerLan);
  });

  testWidgets('PIN 입력 화면은 창 전체로 열리고, 페어링이 끝나면 위에 뜬 창까지 함께 닫힌다', (tester) async {
    final c = await _pump(tester, _full, paired: false, size: const Size(900, 1600), embed: true, moonlightRunning: _never, onCover: (_) {});
    unawaited(c.startPairing());
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(
      builder: (_) => RemotePairingScreen(pc: c, title: 'PIN 입력 화면', page: const Placeholder()),
    ));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(c.pairingPin!), findsOneWidget);
    showDialog<void>(context: tester.element(find.byType(Placeholder)), builder: (_) => const AlertDialog(content: Text('인증서')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    c.cancelPairing();
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    expect(navigator.canPop(), isFalse);
    expect(find.text('인증서'), findsNothing);
    expect(find.byType(RemotePcPanel), findsOneWidget);
  });

  testWidgets('웹 화면의 ← 와 Esc 는 패널로 돌아간다', (tester) async {
    await _pump(tester, _full);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    for (final leave in [
      () => tester.tap(find.byTooltip('작업 화면으로 돌아가기 (Esc)')),
      () => tester.sendKeyEvent(LogicalKeyboardKey.escape),
    ]) {
      navigator.push(MaterialPageRoute<void>(builder: (_) => const RemoteWebScreen(title: '공유기', page: Placeholder())));
      await tester.pumpAndSettle();
      expect(find.text('공유기'), findsOneWidget);
      await leave();
      await tester.pumpAndSettle();
      expect(navigator.canPop(), isFalse);
    }
  });

  testWidgets('등록 전에는 안내만 보이고, 등록하면 저장된다', (tester) async {
    final c = await _pump(tester, const RemotePcSettings());
    await tester.tap(find.text('PC 등록'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'MAC 주소 (켜기에 필요)'), 'zz');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(find.text('MAC 주소는 16진수 12자리입니다'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextFormField, 'MAC 주소 (켜기에 필요)'), 'aa-bb-cc-dd-ee-ff');
    await tester.enterText(find.widgetWithText(TextFormField, 'PC의 IP 또는 이름'), '192.168.0.10');
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(c.settings.mac, 'AA:BB:CC:DD:EE:FF');
    await tester.tap(find.text('2 연결'));
    await tester.pumpAndSettle();
    expect(find.text('켜짐'), findsOneWidget);
  });

  testWidgets('집 네트워크에서 찾은 PC 를 고르면 IP·MAC·공유기 주소가 채워진다', (tester) async {
    final c = await _pump(
      tester,
      const RemotePcSettings(),
      scan: const LanScan(router: '192.168.0.1', pcs: [
        LanDevice(ip: '192.168.0.30', mac: '11:22:33:44:55:66', name: 'MY-PC'),
        LanDevice(ip: '192.168.0.91', mac: '11:22:33:44:55:77'),
      ]),
    );
    await tester.tap(find.text('PC 등록'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('집 네트워크에서 찾기'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MY-PC'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(c.settings.host, '192.168.0.30');
    expect(c.settings.mac, '11:22:33:44:55:66');
    expect(c.settings.routerLan, 'http://192.168.0.1');
  });

  testWidgets('MAC 을 모르는 PC 도 고를 수 있고, 앞 PC 의 MAC 과 다른 네트워크의 공유기는 남기지 않는다', (tester) async {
    final c = await _pump(
      tester,
      const RemotePcSettings(host: '192.168.0.99', mac: 'AA:BB:CC:DD:EE:FF'),
      installed: {},
      scan: const LanScan(router: '172.30.1.254', pcs: [LanDevice(ip: '192.168.0.30', mac: '', name: 'MY-PC', streams: true)]),
    );
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('집 네트워크에서 찾기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('원격 화면 프로그램 실행 중'), findsOneWidget);
    await tester.tap(find.text('MY-PC'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect((c.settings.host, c.settings.mac, c.settings.routerLan), ('192.168.0.30', '', ''));
  });

  testWidgets('찾지 못하면 할 일을 알리고, 적어 둔 값은 그대로 둔다', (tester) async {
    final c = await _pump(tester, _full);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('집 네트워크에서 찾기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('찾지 못했습니다'), findsOneWidget);
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(c.settings.toJson(), _full.copyWith(role: PcRole.client).toJson());
  });

  testWidgets('공유기가 집 안 주소로 답하면 그쪽을, 아니면 외부 주소를 도드라지게 보인다. 저절로 열지는 않는다', (tester) async {
    await _pump(tester, _full);
    expect([_emphasized(tester, '공유기 (집 안)'), _emphasized(tester, '공유기 (외부)')], [true, false]);
    expect(find.text('암호화 안 됨'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _full, atHome: false, size: const Size(416, 760));
    // 좁아서 줄이 바뀌어도 경고는 외부 주소 단추 옆에 있다.
    expect(tester.getCenter(find.text('암호화 안 됨')).dy, closeTo(tester.getCenter(find.text('공유기 (외부)')).dy, 2));
    expect([_emphasized(tester, '공유기 (집 안)'), _emphasized(tester, '공유기 (외부)')], [false, true]);
    expect(_opened, isEmpty);
  });

  testWidgets('웹 화면은 창 안에 띄울 수 있으면 덮는 화면으로, 아니면 브라우저로 연다', (tester) async {
    await _pump(tester, _full);
    await tester.tap(find.text('PC 화면 (Vibepollo)'));
    expect(_opened, ['https://192.168.0.10:47990/webrtc']);
    await tester.pumpWidget(const SizedBox());

    final covers = <WidgetBuilder>[];
    await _pump(tester, _full, embed: true, onCover: covers.add);
    await tester.tap(find.text('공유기 (외부)'));
    await tester.tap(find.text('PC 화면 (Vibepollo)'));
    final screens = [for (final b in covers) b(tester.element(find.byType(RemotePcPanel))) as RemoteWebScreen];
    final pages = [for (final w in screens) w.page as WebPane];
    expect([for (final w in screens) w.title], ['공유기 (외부)', 'PC 화면 (Vibepollo)']);
    expect([for (final p in pages) '${p.uri}'], ['http://203.0.113.5:8080', 'https://192.168.0.10:47990/webrtc']);
    expect([for (final p in pages) p.exposed], [true, false]);
    expect(_opened, isEmpty);
  });

  testWidgets('숨어 있던 패널을 다시 보이면 켜졌는지 새로 확인하고, 보던 단계는 그대로다', (tester) async {
    final dir = Directory.systemTemp.createTempSync('remote_pc_panel');
    addTearDown(() => dir.deleteSync(recursive: true));
    var checks = 0;
    final pc = RemotePcController(
      RemotePcStore(File('${dir.path}/remote_pc.json'))..save(_full.copyWith(role: PcRole.client)),
      answering: (_) async {
        checks++;
        return false;
      },
      probe: (_, _) async => null,
      installed: (_) async => false,
      addresses: () async => const [],
      paired: (_) async => false,
      readThisPc: (_) async => null,
      moonlightPcs: () async => const [],
      throughVpn: (_) async => null,
    );
    addTearDown(pc.dispose);
    Future<void> show(bool active) async {
      await tester.pumpWidget(MaterialApp(
        locale: const Locale('ko'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: RemotePcPanel(controller: pc, active: active, onOpenCover: (_) {}, embedWeb: false)),
      ));
      await tester.pumpAndSettle();
    }

    await show(true);
    expect(checks, 1);
    await tester.tap(find.text('2 연결'));
    await show(false);
    expect(checks, 1);
    await show(true);
    expect(checks, 2);
    expect(find.text('켜기'), findsOneWidget);
  });

  testWidgets('Moonlight 설정 단추는 Moonlight 를 쓸 때만 보인다', (tester) async {
    await _pump(tester, _full);
    expect(find.text('Moonlight 설정'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, const RemotePcSettings(host: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF', app: RemoteApp.parsec));
    expect(find.text('Parsec 접속'), findsOneWidget);
    expect(find.text('Moonlight 설정'), findsNothing);
  });

  testWidgets('앱이 없으면 설치를 확인하라고 알린다', (tester) async {
    await _pump(tester, _full);
    await tester.tap(find.text('Moonlight 접속'));
    await tester.pumpAndSettle();
    expect(find.textContaining('설치 방법을 확인'), findsOneWidget);
  });

  testWidgets('빠진 것이 있으면 점검에 머물고, 설치 방법이 펼쳐져 있다', (tester) async {
    await _pump(tester, _full, installed: {}, streamHost: false, size: const Size(900, 1600));
    expect(find.text('켜기'), findsNothing);
    expect(find.text('1 점검 · 할 일 2'), findsOneWidget);
    expect(find.text('PC의 Vibepollo가 응답하지 않습니다'), findsOneWidget);
    expect(find.text('Moonlight: 설치가 필요합니다'), findsOneWidget);
    expect(find.textContaining('--cask moonlight').evaluate().length + find.textContaining('winget').evaluate().length, 1);
  });

  testWidgets('나머지가 다 갖춰져도 페어링 전이면 PIN 안내를 펼쳐 보인다', (tester) async {
    await _pump(tester, _full, paired: false, size: const Size(900, 1200));
    expect(find.text('켜기'), findsNothing);
    expect(find.text('1 점검 · 할 일 1'), findsOneWidget);
    expect(find.text('Moonlight와 PC가 페어링되지 않았습니다'), findsOneWidget);
    expect(find.text('페어링 시작'), findsOneWidget);
  });

  for (final embed in [true, false]) {
    testWidgets('페어링 시작을 누르면 PIN 을 보이고, ${embed ? '입력 화면을 연다' : '브라우저는 단추로 연다'}. 취소하면 점검으로 돌아온다', (tester) async {
      var calls = 0;
      final covers = <WidgetBuilder>[];
      // 시작할 때는 꺼져 있고, 그다음부터는 떠 있다.
      final c = await _pump(tester, _full, paired: false, size: const Size(380, 560), moonlightRunning: () => calls++ > 0, embed: embed, onCover: covers.add);
      await tester.scrollUntilVisible(find.text('페어링 시작'), 80, scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(find.text('페어링 시작'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('페어링 시작'));
      await tester.pump();
      await tester.pump();
      expect(find.text(c.pairingPin!), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect([covers.length, _opened.length], [embed ? 1 : 0, 0]);
      // 닫았거나 아직 안 열었으면 단추로 연다.
      await tester.tap(find.text('PIN 입력 화면 열기'));
      if (embed) {
        final screen = covers.last(tester.element(find.byType(RemotePcPanel))) as RemotePairingScreen;
        final page = screen.page as WebPane;
        expect('${page.uri}', 'https://192.168.0.10:47990/clients');
        expect(page.script, contains(c.pairingPin));
      } else {
        expect(_opened, ['https://192.168.0.10:47990/clients']);
      }
      await tester.tap(find.text('취소'));
      await tester.pump(const Duration(seconds: 4));
      expect(find.text('다시 검사'), findsOneWidget);
    });
  }

  testWidgets('Moonlight 가 떠 있어 페어링을 시작하지 못하면 입력 화면을 열지 않는다', (tester) async {
    final c = await _pump(tester, _full, paired: false, size: const Size(900, 1600), moonlightRunning: () => true, embed: true);
    await tester.tap(find.text('페어링 시작'));
    await tester.pumpAndSettle();
    expect(c.pairingPin, isNull);
    expect(c.notice, PcNotice.moonlightOpen);
  });

  testWidgets('PC 검사 명령을 복사한다', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _pump(tester, const RemotePcSettings(), role: PcRole.host, size: const Size(900, 1600));
    await tester.tap(find.text('PC 검사 명령 복사').first);
    await tester.pumpAndSettle();
    expect(copied, contains('WakeOnMagicPacket'));
    expect(find.textContaining('붙여 넣으세요'), findsOneWidget);
  });

  testWidgets('가장 좁은 패널(356×380)과 넓은 패널(744×560)에서 두 언어 모두 넘치지 않는다', (tester) async {
    for (final size in const [Size(356, 380), Size(744, 560)]) {
      for (final locale in AppLocalizations.supportedLocales) {
        Future<void> shot(String name, {PcRole? role = PcRole.client, bool ready = true, RemotePcSettings settings = _full, ThisPc? thisPc, bool connect = false}) async {
          final c = await _pump(tester, settings, size: size, locale: locale, role: role, thisPc: thisPc, on: ready, atHome: false,
            installed: ready ? {RemoteApp.moonlight} : {}, streamHost: ready, paired: ready);
          if (connect) {
            await tester.tap(find.byType(ChoiceChip).at(1));
            await tester.pumpAndSettle();
            await c.connect(RemoteApp.parsec);
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull, reason: '$size $locale $name');
          if (role != null) {
            await tester.tap(find.byIcon(Icons.tune_rounded));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull, reason: '$size $locale $name 설정');
          }
          await tester.pumpWidget(const SizedBox());
        }

        await shot('역할 선택', role: null);
        await shot('점검', ready: false);
        await shot('연결');
        await shot('알림이 있는 연결', connect: true);
        await shot('등록 전 연결', settings: const RemotePcSettings(), connect: true);
        await shot('원격 PC 점검', role: PcRole.host, ready: false);
        await shot('원격 PC 연결', role: PcRole.host, thisPc: me);
      }
    }
  });
}
