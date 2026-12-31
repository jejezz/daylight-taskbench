import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_controller.dart';
import 'package:daylight_taskbench/remote_pc/remote_pc_settings.dart';
import 'package:daylight_taskbench/remote_pc/ui/remote_pc_screen.dart';
import 'package:daylight_taskbench/remote_pc/ui/web_pane.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
}) async {
  SharedPreferences.setMockInitialValues({});
  final store = RemotePcStore(await SharedPreferences.getInstance());
  await store.save(settings);
  final controller = RemotePcController(
    store,
    wake: (_, _) async {},
    answering: (_) async => on,
    probe: (_, _) async => atHome ? true : null,
    launch: (_, _) async => false,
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

Uri? _shown(WidgetTester tester) => tester.widgetList<WebPane>(find.byType(WebPane)).firstOrNull?.uri;

void main() {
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
    expect(find.textContaining('설치돼 있는지'), findsOneWidget);
  });

  testWidgets('덮는 화면의 최소 창(680×560)에서 두 언어 모두 넘치지 않는다', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      await _pump(tester, _full, size: const Size(680, 560), locale: locale, on: false, atHome: false);
      expect(tester.takeException(), isNull, reason: '$locale');
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$locale 설정');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
