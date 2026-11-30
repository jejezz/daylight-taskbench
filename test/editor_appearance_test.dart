import 'package:daylight_taskbench/editor/editor_settings.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import 'package:daylight_taskbench/settings/app_settings.dart';
import 'package:daylight_taskbench/settings/settings_dialog.dart';
import 'package:daylight_taskbench/settings/system_fonts.dart';
import 'package:daylight_taskbench/terminal/terminal_settings.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'package:daylight_taskbench/theme/terminal_schemes.dart';
import 'package:daylight_taskbench/ui/shell/panels/panel_layout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late AppSettings app;
  late EditorSettings editor;
  late TerminalSettings terminal;

  Future<void> pump(WidgetTester tester, SettingsSection section) async {
    SharedPreferences.setMockInitialValues({});
    SystemFonts.instance.debugSet(['Segoe UI', 'Consolas', 'Cascadia Mono']);
    prefs = await SharedPreferences.getInstance();
    app = await AppSettings.load();
    editor = EditorSettings(prefs);
    terminal = TerminalSettings(prefs);
    tester.view.physicalSize = const Size(480, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      PanelLayoutScope(
        panels: PanelLayout(prefs),
        child: EditorSettingsScope(
          settings: editor,
          child: TerminalSettingsScope(
            settings: terminal,
            child: AppSettingsScope(
              settings: app,
              child: MaterialApp(
                theme: AppTheme.light(),
                locale: const Locale('ko'),
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(body: SettingsDialog(initial: section)),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pick(WidgetTester tester, Finder picker, String name) async {
    await tester.ensureVisible(picker);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: picker, matching: find.byIcon(Icons.arrow_drop_down)));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(name).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  testWidgets('외형 구역에는 편집기 글꼴·색상 구성표가 없다', (tester) async {
    await pump(tester, SettingsSection.appearance);
    expect(find.text('편집기 글꼴'), findsNothing);
    expect(find.text('편집기 색상 구성표'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('편집기 구역: 글꼴·색상 구성표를 고르면 바로 적용되고 저장된다', (tester) async {
    await pump(tester, SettingsSection.editor);
    expect(tester.takeException(), isNull);
    expect(find.text('편집기 글꼴'), findsOneWidget);
    expect(find.text('편집기 색상 구성표'), findsOneWidget);

    // 구성표: 목록에서 Dracula 를 고른다 (글꼴 다음 두 번째 목록).
    await pick(tester, find.byType(DropdownMenu<String>).at(1), 'Dracula');
    expect(editor.scheme?.id, 'dracula');
    expect(prefs.getString('editor_color_scheme'), 'dracula');

    // 편집기 글꼴은 설정 값으로 저장된다.
    await editor.setFontFamily('Cascadia Mono');
    expect(prefs.getString('editor_font_family'), 'Cascadia Mono');
    await editor.setFontFamily(null);
    expect(prefs.containsKey('editor_font_family'), isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('터미널 구역: 색상 구성표를 고르면 바로 적용되고 저장되며, 다시 앱 테마를 따를 수 있다', (tester) async {
    await pump(tester, SettingsSection.terminal);
    expect(find.text('터미널 색상 구성표'), findsOneWidget);
    expect(terminal.scheme, isNull); // 기본은 앱 테마를 따름

    await pick(tester, find.byType(DropdownMenu<String>), 'Dracula');
    expect(terminal.scheme?.id, 'dracula');
    expect(prefs.getString('terminal_color_scheme'), 'dracula');
    expect(TerminalSettings(prefs).scheme?.id, 'dracula'); // 다시 켜도 남는다

    await pick(tester, find.byType(DropdownMenu<String>), '앱 테마를 따름');
    expect(terminal.scheme, isNull);
    expect(tester.takeException(), isNull);
  });

  test('터미널 색상 구성표: id 가 겹치지 않고, 모르는 id 는 앱 테마를 따른다', () async {
    final ids = [for (final s in TerminalScheme.all) s.id];
    expect(ids.toSet().length, ids.length);
    expect(ids, isNot(contains(TerminalScheme.followAppId)));
    SharedPreferences.setMockInitialValues({'terminal_color_scheme': 'no-such'});
    final settings = TerminalSettings(await SharedPreferences.getInstance());
    expect(settings.scheme, isNull);
    expect(settings.schemeId, TerminalScheme.followAppId);
  });
}
