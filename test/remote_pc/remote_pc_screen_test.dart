import 'dart:io';

import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/remote_pc/lan_scan.dart';
import 'package:daylight_taskbench/remote_pc/pc_probe.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_controller.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_store.dart';
import 'package:daylight_taskbench/remote_pc/this_pc.dart';
import 'package:daylight_taskbench/remote_pc/ui/remote_pc_screen.dart';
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
}) async {
  final dir = Directory.systemTemp.createTempSync('remote_pc_screen');
  addTearDown(() => dir.deleteSync(recursive: true));
  final store = RemotePcStore(File('${dir.path}/remote_pc.json'))..save(settings);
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
    home: RemotePcScreen(controller: controller, embedWeb: false),
  ));
  await tester.pumpAndSettle();
  return controller;
}

bool _never() => false;

Uri? _shown(WidgetTester tester) => tester.widgetList<WebPane>(find.byType(WebPane)).firstOrNull?.uri;

void main() {
  testWidgets('원격 PC 에서 열면 한 번에 등록하고 켜기 설정을 바로 판정한다', (tester) async {
    const me = ThisPc(
      name: 'MY-PC',
      ip: '192.168.0.10',
      mac: 'AA:BB:CC:DD:EE:FF',
      wired: true,
      magicPacket: false,
      deviceWake: true,
      fastStartup: false,
    );
    final c = await _pump(tester, const RemotePcSettings(), thisPc: me, installed: const {}, streamHost: false);
    await tester.tap(find.text('이 컴퓨터를 등록 (192.168.0.10)').first);
    await tester.pumpAndSettle();
    expect((c.settings.host, c.settings.mac), (me.ip, me.mac));
    expect(find.text('켜기(WOL): 고칠 설정이 있습니다 (Wake on Magic Packet)'), findsOneWidget);
    expect(find.text('접속하는 컴퓨터 (지금 이 컴퓨터)'), findsNothing);
    // 켜기 설정과 Vibepollo.
    expect(c.missing, 2);
  });

  testWidgets('원격 화면을 보내는 PC 에서 열면 묻지 않고 IP·MAC 을 채운다', (tester) async {
    const me = ThisPc(name: 'MY-PC', ip: '192.168.0.10', mac: 'AA:BB:CC:DD:EE:FF', wired: true, magicPacket: true, deviceWake: true);
    for (final before in const [RemotePcSettings(), RemotePcSettings(host: '192.168.0.10')]) {
      final c = await _pump(tester, before, thisPc: me);
      expect((c.settings.host, c.settings.mac), (me.ip, me.mac));
      expect((c.store.load()!.host, c.store.load()!.mac), (me.ip, me.mac));
      expect((c.checkingUp, c.missing), (false, 0));
      expect(find.text('PC 주소: 192.168.0.10'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('다른 PC 나 외부 주소를 등록했으면 이 컴퓨터로 바꾸지 않는다', (tester) async {
    const me = ThisPc(name: 'LAPTOP', ip: '192.168.0.20', mac: '11:22:33:44:55:66', wired: true);
    for (final before in const [_full, RemotePcSettings(wanHost: 'home.example')]) {
      final c = await _pump(tester, before, thisPc: me);
      expect(c.settings.toJson(), before.toJson());
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('제목 앞의 ← 를 누르면 들어오기 전 화면으로 돌아간다', (tester) async {
    final controller = await _pump(tester, _full);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => RemotePcScreen(controller: controller, embedWeb: false)));
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isTrue);
    final back = find.byTooltip('작업 화면으로 돌아가기 (Esc)');
    expect(tester.getCenter(back).dx, lessThan(tester.getTopLeft(find.text('원격 PC')).dx));
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isFalse);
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

  testWidgets('찾지 못하면 할 일을 알리고, 적어 둔 값은 그대로 둔다', (tester) async {
    final c = await _pump(tester, _full);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('집 네트워크에서 찾기'));
    await tester.pumpAndSettle();
    expect(find.textContaining('찾지 못했습니다'), findsOneWidget);
    await tester.tap(find.text('저장'));
    await tester.pumpAndSettle();
    expect(c.settings.toJson(), _full.toJson());
  });

  testWidgets('공유기가 집 안 주소로 답하면 그쪽을, 아니면 외부 주소를 연다', (tester) async {
    await _pump(tester, _full);
    expect(_shown(tester).toString(), 'http://192.168.0.1');
    expect(find.text('암호화 안 됨'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    await _pump(tester, _full, atHome: false);
    expect(_shown(tester).toString(), 'http://203.0.113.5:8080');
    expect(find.text('암호화 안 됨'), findsOneWidget);
  });

  testWidgets('PC 화면을 고르면 Vibepollo 의 원격 화면을 연다', (tester) async {
    await _pump(tester, _full);
    await tester.tap(find.text('PC 화면 (Vibepollo)'));
    await tester.pumpAndSettle();
    expect(_shown(tester).toString(), 'https://192.168.0.10:47990/webrtc');
  });

  testWidgets('앱이 없으면 설치를 확인하라고 알린다', (tester) async {
    await _pump(tester, _full);
    await tester.tap(find.text('Moonlight 접속'));
    await tester.pumpAndSettle();
    expect(find.textContaining('설치 방법을 확인'), findsOneWidget);
  });

  testWidgets('빠진 것이 있으면 준비 점검이 먼저 보이고, 양쪽의 설치 방법이 펼쳐져 있다', (tester) async {
    await _pump(tester, _full, installed: {}, streamHost: false, size: const Size(900, 1600));
    expect(_shown(tester), isNull);
    expect(find.text('준비 점검 · 할 일 2'), findsOneWidget);
    expect(find.text('원격 PC (Windows)'), findsOneWidget);
    expect(find.text('접속하는 컴퓨터 (지금 이 컴퓨터)'), findsOneWidget);
    expect(find.text('Vibepollo가 없거나 실행되고 있지 않습니다'), findsOneWidget);
    expect(find.textContaining('VibepolloSetup'), findsOneWidget);
    expect(find.text('Moonlight: 설치가 필요합니다'), findsOneWidget);
    expect(find.textContaining('--cask moonlight').evaluate().length + find.textContaining('winget').evaluate().length, 1);
  });

  testWidgets('나머지가 다 갖춰져도 페어링 전이면 PIN 안내를 펼쳐 보인다', (tester) async {
    await _pump(tester, _full, paired: false, size: const Size(900, 1200));
    expect(_shown(tester), isNull);
    expect(find.text('준비 점검 · 할 일 1'), findsOneWidget);
    expect(find.text('Moonlight와 PC가 페어링되지 않았습니다'), findsOneWidget);
    expect(find.text('페어링 시작'), findsOneWidget);
  });

  testWidgets('페어링 시작을 누르면 PIN 과 입력 화면이 함께 보이고, 취소하면 점검으로 돌아온다', (tester) async {
    var calls = 0;
    // 시작할 때는 꺼져 있고, 그다음부터는 떠 있다.
    final c = await _pump(tester, _full, paired: false, size: const Size(680, 560), moonlightRunning: () => calls++ > 0);
    await tester.scrollUntilVisible(find.text('페어링 시작'), 80, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('페어링 시작'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('페어링 시작'));
    await tester.pump();
    await tester.pump();
    expect(_shown(tester).toString(), 'https://192.168.0.10:47990/clients');
    expect(find.text(c.pairingPin!), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('취소'));
    await tester.pump(const Duration(seconds: 4));
    expect(_shown(tester), isNull);
    expect(find.text('다시 검사'), findsOneWidget);
  });

  testWidgets('PC 검사 명령을 복사한다', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await _pump(tester, const RemotePcSettings(), size: const Size(900, 1600));
    await tester.tap(find.text('PC 검사 명령 복사'));
    await tester.pumpAndSettle();
    expect(copied, contains('WakeOnMagicPacket'));
    expect(find.textContaining('붙여 넣으세요'), findsOneWidget);
  });

  testWidgets('덮는 화면의 최소 창(680×560)에서 두 언어 모두 넘치지 않는다', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await _pump(tester, _full, size: const Size(680, 560), locale: locale, on: false, atHome: false);
      expect(tester.takeException(), isNull, reason: '$locale');
      await _pump(tester, _full, size: const Size(680, 560), locale: locale, installed: {}, streamHost: false, paired: false);
      expect(tester.takeException(), isNull, reason: '$locale 점검');
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$locale 설정');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
