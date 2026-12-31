import 'dart:io';

import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/remote_pc/lan_scan.dart';
import 'package:daylight_taskbench/remote_pc/moonlight_pairing.dart';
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
  PcRole? role = PcRole.client,
  List<MoonlightPc> known = const [],
}) async {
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
    home: RemotePcScreen(controller: controller, embedWeb: false),
  ));
  await tester.pumpAndSettle();
  return controller;
}

bool _never() => false;

Uri? _shown(WidgetTester tester) => tester.widgetList<WebPane>(find.byType(WebPane)).firstOrNull?.uri;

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
    expect(_shown(tester), isNull);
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

  testWidgets('제목 앞의 ← 를 누르면 들어오기 전 화면으로 돌아간다', (tester) async {
    final controller = await _pump(tester, _full);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.push(MaterialPageRoute<void>(builder: (_) => RemotePcScreen(controller: controller, embedWeb: false)));
    await tester.pumpAndSettle();
    expect(navigator.canPop(), isTrue);
    final back = find.byTooltip('작업 화면으로 돌아가기 (Esc)');
    expect(tester.getCenter(back).dx, lessThan(tester.getTopLeft(find.text('원격 연결 · 접속하는 PC')).dx));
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
    expect(_shown(tester), isNull);
    expect(find.text('1 점검 · 할 일 2'), findsOneWidget);
    expect(find.text('PC의 Vibepollo가 응답하지 않습니다'), findsOneWidget);
    expect(find.text('Moonlight: 설치가 필요합니다'), findsOneWidget);
    expect(find.textContaining('--cask moonlight').evaluate().length + find.textContaining('winget').evaluate().length, 1);
  });

  testWidgets('나머지가 다 갖춰져도 페어링 전이면 PIN 안내를 펼쳐 보인다', (tester) async {
    await _pump(tester, _full, paired: false, size: const Size(900, 1200));
    expect(_shown(tester), isNull);
    expect(find.text('1 점검 · 할 일 1'), findsOneWidget);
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
    await _pump(tester, const RemotePcSettings(), role: PcRole.host, size: const Size(900, 1600));
    await tester.tap(find.text('PC 검사 명령 복사').first);
    await tester.pumpAndSettle();
    expect(copied, contains('WakeOnMagicPacket'));
    expect(find.textContaining('붙여 넣으세요'), findsOneWidget);
  });

  testWidgets('좁은 창(380×560)과 덮는 화면의 최소 창(680×560)에서 두 언어 모두 넘치지 않는다', (tester) async {
    for (final size in const [Size(380, 560), Size(680, 560)]) {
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
