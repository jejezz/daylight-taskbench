// From jejezz/application-release-templates common/ @ conventions-v1.
//
// 새 앱의 시작점. 규약이 요구하는 연결을 한곳에 모았다:
//   창 크기(window_manager) · 추가 라이선스 · 설정 로드 · 라이트/다크 ·
//   언어 해석 · macOS 앱 메뉴 About · 앱 바 [테마 | 언어 | 정보] · 빈 상태.
// 기존 앱에는 통째로 덮어쓰지 말고 필요한 부분만 옮긴다.

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import 'about/about_dialog.dart';
import 'about/app_menu_bar.dart';
import 'about/extra_licenses.dart';
import 'app_identity.dart';
import 'l10n/app_localizations.dart';
import 'settings/app_settings.dart';
import 'core/command_log.dart';
import 'core/command_runner.dart';
import 'core/tool_paths.dart';
import 'docks/dock_module.dart';
import 'docks/registry.dart';
import 'ui/shell/taskbench_shell.dart';
import 'workspace/workspace.dart';
import 'workspace/workspace_scope.dart';
import 'theme/app_theme.dart';
import 'update/update_scope.dart';
import 'update/update_service.dart';
import 'window/title_bar_style.dart';
import 'window/window_mode.dart';
import 'editor/editor_settings.dart';
import 'editor/editor_zoom.dart';
import 'terminal/terminal_settings.dart';
import 'ui/shell/panels/panel_widths.dart';
import 'ui/shell/panels/panel_layout.dart';

final bool _isDesktop =
    Platform.isMacOS || Platform.isWindows || Platform.isLinux;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerExtraLicenses();

  // 창을 실제로 보일 준비(위치·크기 계산)가 끝나면 호출할 함수. 첫 프레임이 그려지기 전에 부르면
  // 테마가 입혀지지 않은 빈 화면이 잠깐 보였다가 바뀌는 깜빡임이 생기므로, 첫 프레임 뒤로 미룬다
  // (window-placement.md §5 — windows/runner/flutter_window.cpp의 자동 show()도 지워야 한다).
  Future<void> Function()? showWindow;
  final prefs = await SharedPreferences.getInstance();
  // 패널 켜짐은 저장하지 않는다 — 항상 도킹 모드(기본 화면)로 시작한다 (§1.13).
  final panels = PanelLayout(prefs);
  final windowMode = WindowModeController(prefs);
  if (_isDesktop) {
    await windowManager.ensureInitialized();
    showWindow = await _prepareWindow(windowMode);
  }

  final settings = await AppSettings.load();
  final workspace = Workspace(
    runner: CommandRunner(log: CommandLog(), path: await resolvePath()),
    prefs: prefs,
  );
  final tools = ToolPaths(runner: workspace.runner, prefs: prefs)
    ..onChanged = workspace.checkEnvironment;
  unawaited(workspace.checkEnvironment());
  // 개발 편의: 실행할 때 저장소를 바로 연다 (스크린샷·수동 확인용). 사용자 설정은 건드리지 않는다.
  final autoOpen = Platform.environment['TASKBENCH_OPEN'];
  if (autoOpen != null && autoOpen.isNotEmpty) {
    unawaited(workspace.open(autoOpen));
  }
  // 데스크톱이 아니거나 UPDATE_SERVER 가 비어 있으면 null — 업데이트 확인 없음.
  final updates = await UpdateService.create();
  // UpdateScope 는 MaterialApp 위에 둔다 — 정보 창이 이것을 읽어 "업데이트 확인" 단추를 붙인다.
  runApp(
    UpdateScope(
      service: updates,
      child: App(
        settings: settings,
        updates: updates,
        workspace: workspace,
        tools: tools,
        panels: panels,
        terminalSettings: TerminalSettings(prefs),
        editorZoom: EditorZoom(prefs),
        editorSettings: EditorSettings(prefs),
        panelWidths: PanelWidths(prefs),
        windowMode: _isDesktop ? windowMode : null,
      ),
    ),
  );

  if (showWindow != null) {
    final show = showWindow;
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(show()));
  }
}

/// 다음 프레임이 그려질 때까지 기다린다. 지금 막 레이아웃이 바뀌어 다시 그려야 할 프레임이
/// 예약돼 있지 않을 수도 있어, 프레임을 하나 더 예약해 둔다.
Future<void> _nextFrame() {
  final completer = Completer<void>();
  WidgetsBinding.instance.addPostFrameCallback((_) => completer.complete());
  WidgetsBinding.instance.scheduleFrame();
  return completer.future;
}

/// 창 크기·위치를 계산해 둔다. 창을 실제로 보이려면 돌려준 함수를 불러야 한다(첫 프레임이 그려진
/// 뒤에 부르는 것은 호출하는 쪽의 몫). ui-ux.md §5: 최소 크기는 960×600 이하(1366×768 노트북).
/// 위치는 center: true 대신 WindowPlacement — window-placement.md.
Future<Future<void> Function()> _prepareWindow(
  WindowModeController windowMode,
) async {
  // PLAN.md §1.5·§1.13: 도킹은 편집기 옆 세로 창, 확장은 넓은 작업대. 모드별로 기억한 크기를 쓴다.
  final size = windowMode.initialSize;
  final placement = windowMode.placement;
  final options = WindowOptions(
    size: size,
    minimumSize: windowMode.spec.minimum,
    // 기억한 위치가 있으면(macOS·Linux) 아래에서 그리로 옮기고, 없거나 화면 밖이면 가운데로 둔다.
    center: false,
    title: AppIdentity.displayName,
  );
  final placed = Completer<void>();
  windowManager.waitUntilReadyToShow(options, () async {
    if (placement != null) {
      await placement.placeInitially();
    } else if (!await windowMode.restorePosition(size)) {
      await windowManager.setAlignment(Alignment.center);
    }
    placed.complete();
  });
  return () async {
    await placed.future;
    // 배치가 끝난 직후에도 Flutter가 그 크기로 다시 그릴 프레임이 아직 안 나왔을 수 있어, 한
    // 프레임 더 기다렸다가 보여준다 (창 안 내용이 잠깐 엉뚱한 크기로 보였다가 바뀌는 것을 막는다).
    await _nextFrame();
    // macOS 는 창이 투명한 채 시작한다 (macos/Runner/MainFlutterWindow.swift).
    if (Platform.isMacOS) await windowManager.setOpacity(1);
    await windowManager.show();
    await windowManager.focus();
    windowMode.attach();
  };
}

class App extends StatefulWidget {
  const App({
    super.key,
    required this.settings,
    this.updates,
    required this.workspace,
    required this.tools,
    required this.panels,
    required this.terminalSettings,
    required this.editorZoom,
    required this.editorSettings,
    required this.panelWidths,
    this.windowMode,
  });

  final PanelLayout panels;
  final TerminalSettings terminalSettings;
  final EditorZoom editorZoom;
  final EditorSettings editorSettings;
  final PanelWidths panelWidths;
  final WindowModeController? windowMode;
  final AppSettings settings;
  final Workspace workspace;
  final ToolPaths tools;
  final UpdateService? updates;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late final List<DockModule> _docks = createDocks(tools: widget.tools);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.settings.addListener(_syncTitleBar);
    _syncTitleBar();
    widget.updates?.startAutomaticCheck(_navigatorKey);
  }

  @override
  void dispose() {
    widget.settings.removeListener(_syncTitleBar);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 앱에서 다크를 골라도 OS가 라이트면 제목 표시줄은 밝게 남는다 (theming.md §4).
  @override
  void didChangePlatformBrightness() => _syncTitleBar();

  /// 제목 표시줄의 밝기(theming.md §4)와 색(title-bar.md)을 앱 테마에 맞춘다.
  void _syncTitleBar() {
    if (!_isDesktop || Platform.isLinux) return;
    final brightness = switch (widget.settings.themeMode) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
    };
    unawaited(windowManager.setBrightness(brightness));
    final palette = widget.settings.palette;
    unawaited(applyTitleBarStyle(
      brightness == Brightness.dark ? AppTheme.dark(palette: palette) : AppTheme.light(palette: palette),
    ));
  }

  void _showAbout() {
    final context = _navigatorKey.currentContext;
    if (context == null) return;
    final l10n = AppLocalizations.of(context);
    showAppAboutDialog(
      context,
      tagline: l10n.aboutTagline,
      description: l10n.aboutDescription,
      onCheckForUpdates: widget.updates == null
          ? null
          : () => widget.updates!.checkManually(context),
    );
  }

  void _checkForUpdates() {
    final context = _navigatorKey.currentContext;
    if (context != null) widget.updates?.checkManually(context);
  }

  @override
  Widget build(BuildContext context) {
    return EditorSettingsScope(
      settings: widget.editorSettings,
      child: EditorZoomScope(
        zoom: widget.editorZoom,
        child: TerminalSettingsScope(
          settings: widget.terminalSettings,
          child: PanelLayoutScope(
            panels: widget.panels,
            child: WorkspaceScope(
              workspace: widget.workspace,
              child: ToolPathsScope(
                tools: widget.tools,
                child: AppSettingsScope(
                  settings: widget.settings,
                  child: ListenableBuilder(
                    listenable: widget.settings,
                    builder: (context, _) => MaterialApp(
                      navigatorKey: _navigatorKey,
                      title: AppIdentity.displayName,
                      debugShowCheckedModeBanner: false,
                      theme: AppTheme.light(
                        dense: _isDesktop,
                        palette: widget.settings.palette,
                        fontFamily: widget.settings.uiFont,
                      ),
                      darkTheme: AppTheme.dark(
                        dense: _isDesktop,
                        palette: widget.settings.palette,
                        fontFamily: widget.settings.uiFont,
                      ),
                      themeMode: widget.settings.themeMode,
                      locale: widget.settings.locale,
                      localizationsDelegates:
                          AppLocalizations.localizationsDelegates,
                      supportedLocales: AppLocalizations.supportedLocales,
                      localeResolutionCallback: AppSettings.resolveLocale,
                      // 글자 크기(settings.md): 시스템 배율 위에 사용자가 고른 배율을 곱한다 (fonts.md §6).
                      builder: (context, child) => MediaQuery(
                        data: MediaQuery.of(context).copyWith(
                          textScaler: TextScaler.linear(
                            MediaQuery.textScalerOf(context).scale(1) *
                                widget.settings.textScale,
                          ),
                        ),
                        child: AppMenuBar(
                          onAbout: _showAbout,
                          onCheckForUpdates: widget.updates == null
                              ? null
                              : _checkForUpdates,
                          child: child!,
                        ),
                      ),
                      home: TaskbenchShell(
                        workspace: widget.workspace,
                        docks: _docks,
                        onAbout: _showAbout,
                        panels: widget.panels,
                        terminalSettings: widget.terminalSettings,
                        editorSettings: widget.editorSettings,
                        panelWidths: widget.panelWidths,
                        windowMode: widget.windowMode,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
