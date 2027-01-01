// 앱의 한 화면: 공유 영역 아래에 사이드바와 패널을 둔다. 저장소를 열지 않았으면 사이드바 없이 시작 화면을 보인다 (docs/SIDEBAR_LAYOUT.md).
// 폴더 끌어다 놓기는 창 전체가 받고 공유 영역이 반응한다 (§1.11). Dock 은 자기 DropTarget 을 두지 않는다.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:window_manager/window_manager.dart';

import '../../app_identity.dart';
import '../../docks/branch/branch_dock.dart';
import '../../docks/branch/github/models.dart' show WorkflowRun;
import '../../docks/branch/ui/tabs/release_tab.dart' show runNoticeKind, runStateLabel;
import '../../docks/dock_module.dart';
import '../../docks/registry.dart';
import '../../editor/editor_controller.dart';
import '../../editor/editor_pane.dart' show tabTitle;
import '../../editor/editor_tab.dart';
import '../../editor/editor_settings.dart';
import '../../editor/formatters.dart';
import '../../editor/symbol_index.dart';
import '../../editor/symbols.dart';
import '../../lsp/language_server_spec.dart';
import '../../lsp/lsp_manager.dart';
import '../../lsp/lsp_types.dart';
import '../../lsp/server_setup.dart';
import '../../workspace/head_text.dart';
import '../../explorer/explorer_panel.dart';
import '../../explorer/file_opener.dart';
import '../../explorer/name_dialog.dart';
import '../../explorer/native_files.dart';
import '../../explorer/project_files.dart';
import '../../explorer/project_search_controller.dart';
import '../../problems/problems_controller.dart';
import '../../explorer/quick_open.dart';
import '../../github_admin/ui/admin_screen.dart';
import '../../github_admin/ui/usage_line.dart';
import '../../github_admin/usage_api.dart';
import '../../github_admin/usage_store.dart';
import '../../l10n/app_localizations.dart';
import '../../terminal/system_terminal.dart';
import '../../terminal/terminal_host.dart';
import '../../terminal/terminal_sessions_controller.dart';
import '../../terminal/terminal_settings.dart';
import '../../remote_pc/remote_pc_controller.dart';
import '../../remote_pc/remote_pc_store.dart';
import '../../remote_pc/ui/remote_pc_panel.dart';
import '../../settings/app_settings.dart';
import '../../settings/settings_dialog.dart';
import '../../theme/app_theme.dart';
import '../../theme/taskbench_style.dart';
import '../../workspace/git_state.dart';
import '../../workspace/workspace.dart';
import '../../docks/branch/ui/branch_dock_body.dart' show branchTabBranches;
import '../../docks/branch/ui/onboarding.dart';
import '../../docks/branch/ui/widgets.dart' show showCommandError, showDone;
import '../repo_choice.dart';
import '../start_screen.dart';
import '../../core/notice_center.dart';
import '../../core/run_session.dart' show RunEnd;
import '../../window/window_mode.dart';
import '../style/aurora_background.dart';
import 'make/make_flow.dart';
import 'make/make_panel.dart';
import 'make/make_records.dart';
import 'notice_panel.dart';
import 'panel_host.dart';
import 'panels/center_area.dart';
import 'panels/panel_card.dart';
import 'panels/panel_divider.dart';
import 'shell_shortcuts.dart';
import 'panels/panel_header.dart';
import 'panels/panel_layout.dart';
import 'panels/panel_widths.dart';
import 'shared_bar.dart';
import 'sidebar.dart';
import 'status_bar.dart';

/// 종료 확인 창의 선택.
enum _QuitChoice { cancel, discard, save }

class TaskbenchShell extends StatefulWidget {
  const TaskbenchShell({
    super.key,
    required this.workspace,
    required this.docks,
    required this.onAbout,
    required this.panels,
    this.windowMode,
    this.opener,
    this.terminals,
    this.terminalSettings,
    this.editor,
    this.editorSettings,
    this.panelWidths,
    this.pickFolder,
    this.remotePc,
  });

  final Workspace workspace;
  final List<DockModule> docks;
  final VoidCallback onAbout;

  /// 탐색기·에디터·터미널 상태 — 창 모드(좁은 창/넓은 창)는 여기서 파생된다.
  final PanelLayout panels;

  /// 모드가 바뀔 때 창 크기를 맞추는 쪽. 테스트에서는 null.
  final WindowModeController? windowMode;

  /// 탐색기에서 고른 파일을 여는 쪽. 테스트에서 바꾼다.
  final FileOpener? opener;

  /// 터미널 세션과 설정. 테스트에서 가짜 pty 로 바꾼다.
  final TerminalSessionsController? terminals;
  final TerminalSettings? terminalSettings;

  /// 열린 편집기 탭들. 테스트에서 바꾼다.
  final EditorController? editor;

  /// 원격 PC. 테스트에서 바꾼다 — 기본은 사용자 폴더의 등록 파일과 실제 네트워크를 읽는다.
  final RemotePcController? remotePc;

  /// 편집기 설정(들여쓰기 선·저장 시 정렬). 테스트에서 바꾼다.
  final EditorSettings? editorSettings;

  /// 패널 너비(끌어서 조절, 저장). 테스트에서 바꾼다.
  final PanelWidths? panelWidths;

  /// 폴더 고르기 창. 테스트에서 바꾼다.
  final Future<String?> Function()? pickFolder;

  @override
  State<TaskbenchShell> createState() => _TaskbenchShellState();
}

class _TaskbenchShellState extends State<TaskbenchShell>
    with WidgetsBindingObserver {
  static const _expandedKey = 'dock_expanded';

  final _empty = RunEmptyDock();
  late final _opener = widget.opener ?? FileOpener(widget.workspace);
  // 밖에서 받지 않으면 셸이 직접 만들고 직접 정리한다 (처음 쓸 때 만든다).
  PanelWidths? _ownPanelWidths;
  PanelWidths get _panelWidths =>
      widget.panelWidths ??
      (_ownPanelWidths ??= PanelWidths(widget.workspace.prefs));
  EditorSettings? _ownEditorSettings;
  EditorSettings get _editorSettings =>
      widget.editorSettings ??
      (_ownEditorSettings ??= EditorSettings(widget.workspace.prefs));
  AppLifecycleListener? _exitListener;
  bool _quitDialogOpen = false;
  EditorController? get _editorIfCreated => widget.editor ?? _ownEditor;
  EditorController? _ownEditor;
  EditorController get _editor =>
      widget.editor ??
      (_ownEditor ??= EditorController(
        formatDart: DartFormatter(widget.workspace.runner).format,
        formatOnSave: () => _editorSettings.formatOnSave,
        onSaved: _onSaved,
        baseTextOf: _headText,
        symbols: _symbols,
        rootOf: () => ws.root,
        lsp: _lsp,
      )
        ..pickSavePath = _pickSavePath
        ..onLspHelp = _openLspSetup);

  /// 언어 서버들 (PLAN.md 단계 21). 칸이 내놓은 서버 종류를 쓰고, 진단은 문제 목록으로 보낸다.
  late final LspManager _lsp = LspManager(
    specsOf: () => [
      for (final d in widget.docks)
        if (d.appliesTo(ws)) ...d.languageServers(ws),
    ],
    rootOf: () => ws.root,
    connect: _connectServer,
    onDiagnostics: _onServerDiagnostics,
    enabled: () => _editorSettings.languageServers,
  );
  String? _lspRoot;
  bool _lspEnabled = true;

  /// 서버 프로세스를 띄운다. 실행 파일이 없으면 설치 안내를 보이게 [LspServerMissing].
  Future<LspTransport> _connectServer(LanguageServerSpec spec, String root) async {
    final launch = spec.launchFor(root, ws.runner.locate);
    if (launch == null) throw LspServerMissing(spec.command.first);
    final process = await ws.runner.startRaw(launch.command, workingDirectory: root);
    return LspTransport.fromProcess(process, initializationOptions: launch.initializationOptions);
  }

  String _lspSource(LanguageServerSpec spec) => '${spec.label} (LSP)';

  void _onServerDiagnostics(LanguageServerSpec spec, String path, List<LspDiagnostic> list) {
    _problems.setLive(
      _lspSource(spec),
      path,
      [
        for (final d in list)
          Diagnostic(
            path: path,
            line: d.range.start.line + 1,
            column: d.range.start.character + 1,
            severity: switch (d.severity) {
              1 => Severity.error,
              2 => Severity.warning,
              _ => Severity.info,
            },
            message: d.message,
            code: d.code,
            source: _lspSource(spec),
          ),
      ],
      // Dart 서버가 있으면 저장할 때의 `dart analyze` 결과는 낡은 것이 된다.
      replaces: spec.id == 'dart' ? 'dart analyze' : null,
    );
  }

  /// 저장소가 바뀌었거나 설정을 껐다 — 서버를 모두 끝내고 그 진단을 지운다.
  void _syncLsp() {
    final root = ws.root;
    final enabled = _editorSettings.languageServers;
    if (root == _lspRoot && enabled == _lspEnabled) return;
    _lspRoot = root;
    _lspEnabled = enabled;
    unawaited(_restartLsp());
  }

  /// 서버를 모두 끝내고(진단도 지운다) 켜져 있으면 열린 탭으로 다시 띄운다 — 설치한 뒤 "다시 확인"도 이것.
  Future<void> _restartLsp() async {
    final sources = {for (final s in _lsp.servers) _lspSource(s.spec)};
    await _lsp.reset();
    for (final s in sources) {
      _problems.clearLive(s);
    }
    final editor = _editorIfCreated;
    if (editor != null && _editorSettings.languageServers) {
      for (final t in editor.tabs) {
        if (!t.isUntitled) _lsp.opened(t.path, t.controller.text);
      }
    }
  }

  /// 설정 창의 "언어 서버" 칸 (설치 점검·안내).
  late final LanguageServerSetup _lspSetup = LanguageServerSetup(
    lsp: _lsp,
    probe: () {
      final root = ws.root;
      if (root == null) return null;
      return SetupProbe(
        root: root,
        locate: ws.runner.locate,
        output: (command) async {
          try {
            final r = await ws.runner
                .run(command, workingDirectory: root, quiet: true)
                .timeout(const Duration(seconds: 15));
            return r.ok ? '${r.stdout}\n${r.stderr}' : null;
          } on Object {
            return null;
          }
        },
      );
    },
    runInTerminal: _runInTerminal,
    restart: _restartLsp,
  );

  /// [command]를 앱의 터미널 패널 새 탭에서 돌린다 (사용자가 출력을 본다). 셸을 쓸 수 없으면 false.
  Future<bool> _runInTerminal(String command) async {
    // 시작 화면에는 터미널 패널이 없다 — OS 의 터미널 창에서 돌려야 출력이 보인다.
    if (!ws.isOpen) return runInSystemTerminal(command);
    await _terminals.loadShells();
    final dir = ws.root ?? Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? Directory.current.path;
    final session = _terminals.add(dir);
    if (session == null) return false;
    widget.panels.show(PanelId.terminal);
    session.writeInput(utf8.encode('$command\r'));
    return true;
  }

  /// 셸에서 설정 창을 연다. 설치 단추가 터미널에 닿도록 점검 객체를 함께 넘긴다.
  Future<void> _openSettings([SettingsSection initial = SettingsSection.appearance]) =>
      showSettingsDialog(context, initial: initial, languageServers: _lspSetup);

  void _openLspSetup() => _openSettings(SettingsSection.languageServers);

  /// 프로젝트 심볼 색인 (에디터의 정의로 이동, 빠른 열기의 `#`).
  final _symbols = SymbolIndex();

  /// 파일의 커밋된(HEAD) 글 — 에디터의 변경 표시 기준 (단계 20).
  Future<String?> _headText(String path) => headTextOf(ws.runner, path);

  /// 내장 에디터가 파일을 저장했다 (PLAN.md 단계 19): 칸에 알리고(Flutter Runner 의 hot reload), Dart 면 분석한다.
  void _onSaved(String path) {
    final settings = _editorSettings;
    ws.notifyFileSaved(path, hotReload: settings.hotReloadOnSave);
    // Dart 언어 서버가 돌면 입력하는 동안 진단이 오므로 따로 분석하지 않는다.
    final live = _lsp.existingServerFor(path)?.isReady ?? false;
    if (settings.analyzeOnSave && !live) _problems.analyzeSoon(path);
  }

  /// 문제 목록 — 모든 빌드 명령의 출력에서 모은다. 탐색기를 껐다 켜도 남게 셸이 쥔다 (PLAN.md 단계 19).
  late final ProblemsController _problems = ProblemsController(
    log: ws.runner.log,
    runner: ws.runner,
    basesOf: () => [?ws.selectedDir, ?ws.root],
  );

  /// 탐색기가 보이는 쪽 (파일·검색·문제).
  final _explorerView = ValueNotifier(ExplorerView.files);
  /// 프로젝트 검색 상태 — 탐색기를 껐다 켜도 검색어와 결과가 남게 셸이 쥔다 (PLAN.md 단계 18).
  late final ProjectSearchController _search = ProjectSearchController(
    rootOf: () => ws.root,
    editor: _editor,
  );
  TerminalSettings? _ownTerminalSettings;
  TerminalSessionsController? _ownTerminals;
  TerminalSettings get _terminalSettings =>
      widget.terminalSettings ??
      (_ownTerminalSettings ??= TerminalSettings(widget.workspace.prefs));
  TerminalSessionsController get _terminals =>
      widget.terminals ??
      (_ownTerminals ??= TerminalSessionsController(
        scrollback: () => _terminalSettings.scrollback,
      ));
  StreamSubscription<HeadChange>? _heads;
  /// 지난번에 마지막으로 본 실행기. 그 실행기가 있는 저장소를 열면 Git 대신 보인다. 그 전에 패널을 고르면 그만둔다.
  String? _restoreRunner;

  /// 마지막으로 본 실행기 — 사이드바의 Runner 를 누르면 여기로 돌아온다.
  String? _runnerId;

  /// 만들기 위저드 — 다른 패널을 봐도 고른 것과 진행이 남는다.
  late final MakeFlow _make;
  late final MakeRecords _records;

  /// 셸 단축키가 듣는 자리. 포커스를 쥔 패널이 숨으면 여기로 돌려준다.
  final _shellFocus = FocusNode(debugLabel: 'shell');
  bool _dragging = false;
  bool _coverOpen = false;

  /// GitHub 관리의 조회 결과 — 화면을 닫았다 열어도 남는다 (앱을 끄면 버린다).
  UsageStore? _usage;
  UsageStore get _usageStore => _usage ??= UsageStore(UsageApi(ws.runner), prefs: ws.prefs);

  /// 원격 PC — 다른 패널을 봐도 켜지기를 계속 기다린다.
  RemotePcController? _ownRemotePc;
  RemotePcController get _remotePc =>
      widget.remotePc ?? (_ownRemotePc ??= RemotePcController(RemotePcStore(remotePcFile(), legacy: ws.prefs)));

  /// 패널은 창 모드가 바뀌어도 같은 State 를 유지한다 (고른 탭·스크롤·실행 중 빌드가 그대로).
  final _topKey = GlobalKey(debugLabel: 'top');
  final _panelKeys = {for (final id in PanelId.values) id: GlobalKey(debugLabel: 'panel.${id.name}')};

  /// 한 번이라도 연 패널. 처음 열 때 만들고(안 쓰는 사람의 폴더나 네트워크까지 읽지 않게) 그 뒤로는 살려 둔다.
  final _built = <PanelId>{};

  /// 시작 화면에서 연 원격 연결.
  bool _startRemote = false;

  /// 사이드바를 끄는 동안 놓일 쪽과 사이드바의 높이.
  final _sidebarDrop = ValueNotifier<({SidebarSide side, double height})?>(null);
  final _sidebarKey = GlobalKey(debugLabel: 'sidebar');

  /// 패널을 끄는 동안 놓일 쪽.
  final _panelDrop = ValueNotifier<PanelSide?>(null);
  WindowMode? _lastWindowMode;
  PanelPlaces _lastPlaces = noPlaces;

  Workspace get ws => widget.workspace;
  bool get _desktop =>
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreRunner = _runnerId = ws.prefs.getString(_expandedKey);
    widget.docks.whereType<BranchDock>().firstOrNull
      ?..onReleaseRunEnded = _releaseRunEnded
      ..lastLocalBeta = _lastLocalBeta;
    for (final d in widget.docks) {
      d
        ..onRunEnded = ((e) => _runEnded(d, e))
        ..attach(ws);
    }
    // 접힌 칸에도 같은 신호가 간다 (§1.10).
    _heads = ws.headChanges.listen((c) {
      for (final d in widget.docks) {
        d.onHeadChange(ws, c);
      }
      // 열린 편집기 파일도 바로 정리한다: 다시 읽기·이 브랜치에 없는 탭 닫기·고치던 것은 그대로 (§1.10).
      _editorIfCreated?.handleHeadChange();
    });
    // 사용자가 새로 고침을 누르면 접힌 칸·열린 파일도 함께 다시 읽는다 (탐색기는 스스로 듣는다).
    _refreshRequests = ws.refreshRequests.listen((_) {
      for (final d in widget.docks) {
        d.onRefresh(ws);
      }
      _editorIfCreated?.checkExternalChanges();
    });
    ws.refreshHandler = _refresh;
    // 앱을 끄려 할 때(창 닫기·⌘Q) 저장하지 않은 수정이 있으면 먼저 묻는다.
    _exitListener = AppLifecycleListener(onExitRequested: _onExitRequested);
    ws.registerBusyCheck(_anyBusy);
    ws.openHandler = _openPath;
    ws.pickFolderHandler = _pickAndOpen;
    ws.openFileHandler = _openFile;
    ws.makeHandler = _showMake;
    _make = MakeFlow(ws);
    _records = MakeRecords(ws, [for (final d in widget.docks) if (d.isRunner) d]);
    ws.openLocationHandler = _openLocation;
    widget.editor?.pickSavePath = _pickSavePath;
    ws.addListener(_syncTitle);
    _wasOpen = ws.isOpen;
    ws.addListener(_syncOpen);
    _syncTitle();
    _lspRoot = ws.root;
    _lspEnabled = _editorSettings.languageServers;
    ws.addListener(_syncLsp);
    _editorSettings.addListener(_syncLsp);
    widget.panels.addListener(_panelsChanged);
    _lastWindowMode = _windowMode;
    _lastPlaces = _places;
  }

  void _panelsChanged() {
    _restoreRunner = null;
    _syncWindowMode();
  }

  /// 패널이 켜지거나 꺼져 모드가 바뀌면 창 크기를 그 모드의 크기로 바꾼다 (모드별로 기억).
  void _syncWindowMode() {
    _keepShellFocus();
    final mode = _windowMode, places = _places;
    final fixLeft = fixesLeftEdge(_lastPlaces, places);
    _lastPlaces = places;
    if (mode == _lastWindowMode) return;
    _lastWindowMode = mode;
    widget.windowMode?.switchTo(mode, fixLeft: fixLeft);
  }

  /// 시작 화면은 늘 좁은 창이다. 편집기를 켜 둔 채 돌아왔으면 저장소를 다시 열 때 넓어진다.
  WindowMode get _windowMode => ws.isOpen ? widget.panels.windowMode : WindowMode.dock;

  PanelPlaces get _places => ws.isOpen ? widget.panels.places : noPlaces;

  /// 패널은 그대로 두고 창 크기만 바꾼다.
  void _resizeWindow(WindowMode mode) => widget.windowMode?.switchTo(mode, fixLeft: fixesLeftEdge(_places, _places));

  String? _title;

  /// 창 제목에 저장소와 브랜치를 보인다 (PLAN.md §1.10). 제목 표시줄에는 숨겨지고 작업 표시줄·Alt+Tab 이 읽는다.
  void _syncTitle() {
    if (!_desktop) return;
    final root = ws.root;
    final name = root
        ?.split(RegExp(r'[\\/]'))
        .where((e) => e.isNotEmpty)
        .lastOrNull;
    final branch = ws.git?.branch;
    final title = name == null
        ? AppIdentity.displayName
        : '$name${branch == null ? '' : ' ($branch)'} - ${AppIdentity.displayName}';
    if (title == _title) return;
    _title = title;
    windowManager.setTitle(title).catchError((Object _) {});
  }

  bool _wasOpen = false;

  /// 저장소를 열면 켜 둔 패널이 그대로 나온다. 원격 연결이나 알림만 보던 중이었으면 그 저장소의 칸을 보인다.
  void _syncOpen() {
    if (ws.isOpen == _wasOpen) return;
    _wasOpen = ws.isOpen;
    _startRemote = false;
    if (ws.isOpen) {
      final panels = widget.panels;
      const work = [PanelId.make, PanelId.git, PanelId.runner, PanelId.explorer, PanelId.editor, PanelId.terminal];
      if (!work.any(panels.isShown)) {
        panels.show(panels.isOpen(PanelId.runner) ? PanelId.runner : PanelId.git);
      }
    } else {
      _built.clear();
    }
    _syncWindowMode();
  }

  /// 메인(시작) 화면으로 돌아간다. 실행 중인 일이 있으면 묻고 중지한다. 열어 둔 파일과 터미널은 남는다.
  Future<void> _goHome() async {
    if (ws.hasRunningWork) {
      final l10n = AppLocalizations.of(context);
      if (!await _confirmStop(l10n.homeBusyBody, l10n.homeStopAndGo) || !mounted) return;
    }
    ws.close();
  }

  /// 실행 중인 일을 중지해도 되는지 묻고, 그러라고 하면 중지한다.
  Future<bool> _confirmStop(String body, String action) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l10n.dropBusyTitle),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(l10n.commonCancel)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(action)),
        ],
      ),
    );
    if (ok != true || !mounted) return false;
    for (final d in widget.docks) {
      d.stop(ws);
    }
    return true;
  }

  /// 빌드·실행이 끝난 것을 알림에 남긴다. 잠깐 뜨는 메시지는 없다 — 상태 막대와 칸에 보인다.
  void _runEnded(DockModule dock, RunEnd end) {
    if (!mounted) return;
    _make.ended(dock.id, end);
    _records.ended(dock.id, end);
    final l10n = AppLocalizations.of(context);
    ws.notices.add(
      end.ok ? NoticeKind.done : NoticeKind.failure,
      '${dock.title(l10n)}: ${end.ok ? l10n.statusDone : l10n.statusFailed}${end.what.isEmpty ? '' : ' · ${end.what}'}',
      detail: end.output,
      project: folderName(end.folder),
    );
  }

  /// 릴리스 CI·수동 빌드가 끝났다. 창이 뒤에 있으면 OS 알림도 띄운다 (PLAN.md 3.8.5).
  void _releaseRunEnded(WorkflowRun run, {required bool manualBuild}) {
    final branch = widget.docks.whereType<BranchDock>().firstOrNull;
    if (!mounted || branch == null) return;
    final l10n = AppLocalizations.of(context);
    final state = runStateLabel(l10n, run.state);
    final title = manualBuild ? l10n.bdNotifyManualBuild(state) : l10n.bdNotifyReleaseRun(branch.flow?.tag ?? '', state);
    ws.addNotice(runNoticeKind(run.state), title);
    branch.servicesFor(ws).notifyIfAway(title, ws.repo?.name ?? '');
  }

  /// 공개하는 베타의 번호가 이 컴퓨터에서 만든 베타보다 낮아지지 않게 Git 칸에 알려 준다 (칸은 서로를 모른다).
  Future<int> _lastLocalBeta(String series) async {
    var last = 0;
    for (final d in widget.docks) {
      final n = await d.lastBetaNumber(series);
      if (n > last) last = n;
    }
    return last;
  }

  StreamSubscription<void>? _refreshRequests;

  /// 새로 고침 단추·단축키·명령 팔레트. 달라진 것이 없어도 읽었다는 것을 알린다.
  Future<void> _refresh() async {
    if (!ws.isOpen || ws.refreshing) return;
    final fetched = await ws.refresh();
    if (!mounted || !ws.isOpen) return;
    final l10n = AppLocalizations.of(context);
    if (fetched == null) {
      showDone(context, l10n.refreshDone, record: false);
    } else if (fetched.ok) {
      showDone(context, l10n.refreshDoneRemote, record: false);
    } else {
      showCommandError(context, fetched);
    }
  }

  bool _anyBusy() => widget.docks.any((d) => d.busy(ws));

  @override
  void dispose() {
    ws.removeListener(_syncTitle);
    ws.removeListener(_syncOpen);
    ws.removeListener(_syncLsp);
    _editorSettings.removeListener(_syncLsp);
    _lspSetup.dispose();
    _lsp.dispose();
    widget.panels.removeListener(_panelsChanged);
    _sidebarDrop.dispose();
    _panelDrop.dispose();
    if (ws.refreshHandler == _refresh) ws.refreshHandler = null;
    if (ws.openHandler == _openPath) ws.openHandler = null;
    if (ws.pickFolderHandler == _pickAndOpen) ws.pickFolderHandler = null;
    if (ws.makeHandler == _showMake) ws.makeHandler = null;
    _make.dispose();
    _records.dispose();
    if (ws.openFileHandler == _openFile) ws.openFileHandler = null;
    if (ws.openLocationHandler == _openLocation) ws.openLocationHandler = null;
    ws.unregisterBusyCheck(_anyBusy);
    _heads?.cancel();
    _refreshRequests?.cancel();
    _shellFocus.dispose();
    for (final d in widget.docks) {
      d.detach(ws);
    }
    WidgetsBinding.instance.removeObserver(this);
    _exitListener?.dispose();
    _ownPanelWidths?.dispose();
    _search.dispose();
    _problems.dispose();
    _explorerView.dispose();
    _ownEditor?.dispose();
    _ownEditorSettings?.dispose();
    _ownTerminals?.dispose();
    _ownTerminalSettings?.dispose();
    _usage?.dispose();
    _ownRemotePc?.dispose();
    super.dispose();
  }

  /// 저장하지 않은 수정이 있으면 종료 전에 묻는다: 모두 저장하고 종료 · 저장하지 않고 종료 · 취소.
  /// 저장하지 못한 파일이 있으면 종료를 취소한다(잃지 않게).
  Future<AppExitResponse> _onExitRequested() async {
    final editor = _editorIfCreated;
    if (editor == null || !editor.hasUnsaved || !mounted) {
      return AppExitResponse.exit;
    }
    if (_quitDialogOpen) return AppExitResponse.cancel; // 이미 묻는 중이다
    _quitDialogOpen = true;
    try {
      final l10n = AppLocalizations.of(context);
      final messenger = ScaffoldMessenger.maybeOf(context);
      final names = [
        for (final t in editor.tabs)
          if (t.dirty) tabTitle(l10n, t),
      ];
      final shown = names.length <= 5
          ? names.join(', ')
          : '${names.take(5).join(', ')} …';
      final choice = await showDialog<_QuitChoice>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: Text(l10n.quitUnsavedTitle),
          content: Text(l10n.quitUnsavedBody(names.length, shown)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, _QuitChoice.cancel),
              child: Text(l10n.commonCancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, _QuitChoice.discard),
              child: Text(l10n.quitDiscardAndExit),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, _QuitChoice.save),
              child: Text(l10n.quitSaveAndExit),
            ),
          ],
        ),
      );
      switch (choice) {
        case _QuitChoice.discard:
          return AppExitResponse.exit;
        case _QuitChoice.save:
          if (await editor.saveAll()) return AppExitResponse.exit;
          ws.addNotice(NoticeKind.failure, l10n.quitSaveFailed);
          messenger?.showSnackBar(SnackBar(content: Text(l10n.quitSaveFailed)));
          return AppExitResponse.cancel;
        case _QuitChoice.cancel || null:
          return AppExitResponse.cancel;
      }
    } finally {
      _quitDialogOpen = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      ws.onWindowFocused();
      // 창에 돌아왔을 때 바로 열린 파일이 디스크에서 바뀌었는지 본다 (밖에서 Claude Code 등이 고쳤을 수 있다).
      _ownEditor?.checkExternalChanges();
      widget.editor?.checkExternalChanges();
    }
  }

  // ── 열기 ────────────────────────────────────────────────────────────────

  Future<void> _pickAndOpen() async {
    final dir = await (widget.pickFolder ?? getDirectoryPath)();
    if (dir != null) await _openPath(dir);
  }

  Future<void> _openPath(String path) =>
      _handle(() => ws.openDropped([path]), path: path);

  Future<void> _onDrop(List<String> paths) =>
      _handle(() => ws.openDropped(paths));

  Future<void> _handle(
    Future<DropResult> Function() run, {
    String? path,
  }) async {
    var r = await run();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    if (r.outcome == OpenOutcome.needsConfirm) {
      if (!await _confirmStop(l10n.dropBusyBody, l10n.dropStopAndOpen) || !mounted) return;
      r = await ws.openDropped([r.path ?? path ?? ''], force: true);
      if (!mounted) return;
    }
    final messenger = ScaffoldMessenger.of(context);
    switch (r.outcome) {
      case OpenOutcome.ignoredFiles:
        messenger.showSnackBar(SnackBar(content: Text(l10n.dropFilesOnly)));
      case OpenOutcome.selectedDirChanged:
        final name =
            (ws.selectedDir ?? '')
                .split(RegExp(r'[\\/]'))
                .where((s) => s.isNotEmpty)
                .lastOrNull ??
            '';
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.dropSelectedDir(name))),
        );
      case OpenOutcome.failed:
        // 열지 못한 까닭과 할 일은 시작 화면에 나온다.
        if (!ws.isOpen) setState(() => _startRemote = false);
        // 저장소가 이미 열려 있으면 시작 화면의 안내가 안 보이므로 여기서 묻는다 — 열린 저장소는 닫지 않는다.
        if (ws.isOpen &&
            ws.failure == OpenFailure.notARepository &&
            ws.failedPath != null) {
          final info = ws.notRepoInfo;
          if (info == null) break;
          if (info.childRepos.isNotEmpty) {
            // 하위에 저장소가 여럿 — git init 대신 그 목록에서 고른다 (§1.13).
            final picked = await showChildRepoChooser(context, info);
            if (picked != null && mounted) await _openPath(picked);
          } else if (info.initAllowed) {
            final choice = await showInitRepoDialog(context, info);
            if (choice != null) {
              await ws.initRepository(
                info.path,
                flutterGitignore: choice.flutterGitignore,
              );
            }
          } else {
            messenger.showSnackBar(
              SnackBar(content: Text(l10n.startInitUnsafe(info.path))),
            );
          }
        }
      case _:
        break;
    }
    if (r.extraIgnored && mounted) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.dropMultiple)));
    }
  }

  Future<void> _clone() async {
    final path = await showCloneSheet(context, runner: ws.runner, pickFolder: widget.pickFolder);
    if (path != null) await _openPath(path);
  }

  void _login() {
    final origin = ws.repo?.remotes
        .where((r) => r.name == 'origin')
        .firstOrNull;
    showLoginSheet(
      context,
      ws.environment,
      runner: ws.runner,
      onChanged: ws.checkEnvironment,
      preferSsh: sshPreferred(remoteIsSsh: origin?.location?.ssh ?? false),
    );
  }

  // ── 덮는 화면: GitHub 관리 · 원격 연결의 웹 화면 ─────────────────────────────────────────────────────────

  Future<void> _openGithubAdmin([String? focusRepo]) {
    final store = _usageStore;
    return _openCover(
      (_) => GithubAdminScreen(
        store: store,
        focusRepo: focusRepo,
        environment: () => ws.environment,
        onLogin: (context) => showLoginSheet(context, ws.environment, runner: ws.runner, onChanged: ws.checkEnvironment),
      ),
    );
  }

  /// 창 전체를 덮는 화면으로 연다. 여는 동안 창은 확장 크기, 닫으면 패널에서 파생한 크기로 돌아간다.
  Future<void> _openCover(WidgetBuilder builder) async {
    if (_coverOpen) return;
    setState(() => _coverOpen = true);
    _resizeWindow(WindowMode.expanded);
    try {
      await Navigator.of(context).push<void>(MaterialPageRoute(fullscreenDialog: true, builder: builder));
    } finally {
      if (mounted) {
        setState(() => _coverOpen = false);
        _resizeWindow(_windowMode);
      }
    }
  }

  // ── 파일 열기 ───────────────────────────────────────────────────────────

  /// 탐색기의 "새 파일": 에디터 패널을 켜고 제목 없는 탭을 연다. 이름은 처음 저장할 때 묻는다.
  void _newUntitled() {
    widget.panels.show(PanelId.editor);
    _editor.openUntitled();
  }

  /// 제목 없는 탭을 처음 저장할 때 이름을 묻는다 (고른 폴더 안에, 없으면 저장소 루트).
  Future<String?> _pickSavePath(EditorTab tab) {
    if (!mounted) return Future.value();
    return pickSavePathFor(
      context,
      rootDir: ws.root,
      baseDir: ws.selectedDir ?? ws.root,
    );
  }

  /// 탐색기·빠른 열기에서 고른 파일을 연다 (PLAN.md §1.13).
  /// 탐색기나 에디터를 켜 두었으면 내장 에디터로 열고(꺼져 있으면 켠다), 둘 다 껐거나
  /// 내장 에디터를 껐으면 외부 편집기(설정의 편집기 명령, 없으면 VS Code)로 연다 ([PanelLayout.opensInEditor]).
  Future<void> _openFile(String path) => _openIn(
    path,
    embedded: () => _editor.openFile(path),
    external: () => _opener.open(path),
  );

  /// [path] 의 [line]:[column] 을 연다 (빌드 오류 위치 등). 열 곳은 [_openFile]과 같다.
  Future<void> _openLocation(String path, int line, int column) => _openIn(
    path,
    embedded: () => _editor.openAt(path, line, column),
    external: () => _opener.openAt(path, line, column),
  );

  Future<void> _openIn(
    String path, {
    required Future<void> Function() embedded,
    required Future<OpenFileResult> Function() external,
  }) async {
    final panels = widget.panels;
    if (panels.opensInEditor) {
      panels.show(PanelId.editor);
      await embedded();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await external();
    if (!mounted) return;
    switch (result) {
      case OpenFileResult.opened:
        break;
      case OpenFileResult.noEditor:
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.editorOpenNoEditor)),
        );
      case OpenFileResult.failed:
        ws.addNotice(NoticeKind.failure, l10n.editorOpenFailed);
        messenger.showSnackBar(SnackBar(content: Text(l10n.editorOpenFailed)));
    }
  }

  /// 파일 이름으로 열기 (⌘/Ctrl+Shift+O). ⌘P 는 Git 칸의 Push 가 쓴다.
  Future<void> _quickOpen() async {
    final root = ws.root;
    if (root == null) return;
    // 내장 에디터가 보이고 파일이 열려 있으면 `@`(그 파일의 심볼)·`:`(줄)도 쓸 수 있다.
    final tab = widget.panels.isShown(PanelId.editor) ? _editorIfCreated?.activeTab : null;
    final current = tab == null || tab.isUntitled ? null : tab;
    final picked = await showQuickOpenAt(
      context,
      root: root,
      files: listProjectFiles(root),
      currentPath: current?.path,
      currentSymbols: current == null ? null : () => extractSymbols(current.controller.text, current.language.id),
      projectSymbols: () => _symbols.symbols(root),
    );
    if (picked == null || !mounted) return;
    if (picked.line > 0) {
      await _openLocation(picked.path, picked.line, picked.column);
    } else {
      await _openFile(picked.path);
    }
  }

  String get _quickOpenShortcut => Platform.isMacOS ? '⌘⇧O' : 'Ctrl+Shift+O';

  /// 프로젝트에서 찾기 (⌘/Ctrl+Shift+H): 탐색기를 켜고 검색 쪽으로 바꾼다. 에디터에서 고른 글이 있으면 검색어로 채운다.
  void _projectSearch() {
    if (!ws.isOpen) return;
    final panels = widget.panels;
    panels.show(PanelId.explorer);
    _explorerView.value = ExplorerView.search;
    final tab = _editorIfCreated?.activeTab;
    String? selected;
    if (tab != null && panels.isShown(PanelId.editor)) {
      final s = tab.controller.selection;
      if (!s.isCollapsed && s.isSameLine) {
        final line = tab.controller.codeLines[s.baseIndex].text;
        final a = s.baseOffset < s.extentOffset ? s.baseOffset : s.extentOffset;
        final b = s.baseOffset < s.extentOffset ? s.extentOffset : s.baseOffset;
        selected = line.substring(a.clamp(0, line.length), b.clamp(0, line.length));
      }
    }
    _search.show(selected: selected);
  }

  /// 탐색기의 문제 쪽을 보인다.
  void _showProblems() {
    if (!ws.isOpen) return;
    widget.panels.show(PanelId.explorer);
    _explorerView.value = ExplorerView.problems;
  }

  void _showMake() {
    if (ws.isOpen) widget.panels.show(PanelId.make);
  }

  /// Git 칸의 브랜치 탭을 보인다.
  void _showBranches() => _showGitTab(branchTabBranches);

  void _showGitTab(int tab) {
    final branch = widget.docks.whereType<BranchDock>().firstOrNull;
    if (branch == null) return;
    _select(branch.id);
    branch.showTab(tab);
  }

  // ── 칸 ──────────────────────────────────────────────────────────────────

  static bool _isRun(DockModule d) => d.isRunner || d is RunEmptyDock;

  /// 칸이 놓인 패널. 실행기는 몇 개든 Runner 하나다.
  PanelId _panelOf(String id) =>
      id == _empty.id || widget.docks.any((d) => d.id == id && _isRun(d)) ? PanelId.runner : PanelId.git;

  /// 지금 폴더에서 Runner 패널에 보일 실행기.
  DockModule? _runnerOf(List<DockModule> shown) {
    final runs = shown.where(_isRun);
    return runs.where((d) => d.id == _runnerId).firstOrNull ?? runs.firstOrNull;
  }

  /// 칸을 보인다. 다른 패널은 그대로다.
  void _select(String id) {
    final panel = _panelOf(id);
    if (panel == PanelId.runner) setState(() => _runnerId = id);
    ws.prefs.setString(_expandedKey, id);
    _restoreRunner = null;
    widget.panels.show(panel);
    _keepShellFocus();
  }

  /// 사이드바와 단축키: 그 칸이 보이면 끄고, 아니면 보인다.
  void _toggleDock(String id) {
    final panel = _panelOf(id);
    final current = panel == PanelId.git || _runnerOf(visibleDocks(widget.docks, _empty, ws))?.id == id;
    widget.panels.isShown(panel) && current ? widget.panels.close(panel) : _select(id);
  }

  /// 프로젝트는 저장소를 연 뒤에 찾으므로, 지난번 실행기가 나타나면 그때 바꾼다.
  void _restoreLast(List<DockModule> shown) {
    final id = _restoreRunner;
    if (id == null || !shown.any((d) => d.isRunner && d.id == id)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _restoreRunner == id) widget.panels.replace(PanelId.git, PanelId.runner);
    });
  }

  /// 숨은 패널이 포커스를 쥐고 있었으면 셸로 돌려준다 — 안 그러면 단축키가 듣지 않는다.
  void _keepShellFocus() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _shellFocus.hasFocus || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
      _shellFocus.requestFocus();
    });
  }

  /// 사이드바의 메뉴. 모두 똑같이, 보이면 끄고 안 보이면 보인다. 실행기는 몇 개든 "Runner" 하나로 묶는다 (고르기는 패널 머리줄에서).
  List<SidebarItem> _sidebarItems(List<DockModule> shown) {
    final l10n = AppLocalizations.of(context);
    final panels = widget.panels;
    final runs = shown.where(_isRun);
    final runner = _runnerOf(shown);
    // 아이콘의 느낌표는 충돌과 실패에만 단다. 나머지 상태는 상태 막대에 있다 (§2.5).
    final git = ws.git;
    final conflict = git != null && git.conflictCount > 0 ? operationLabel(l10n, git) : null;
    final failed = runs.where((d) => !d.busy(ws) && d.mood(ws) == TaskbenchMood.failed).firstOrNull;
    String? keyOf(DockModule d) {
      final i = shown.indexOf(d);
      return i < _dockShortcuts.length ? shortcutLabel(_dockShortcuts[i]) : null;
    }

    SidebarItem item(
      PanelId panel, {
      String? id,
      required IconData icon,
      required String label,
      String? shortcut,
      String? alert,
      int badge = 0,
      String? badgeLabel,
      VoidCallback? onPressed,
    }) => SidebarItem(
      id: id ?? panel.name,
      icon: icon,
      label: label,
      selected: panels.isShown(panel),
      behind: panels.isOpen(panel) && !panels.isShown(panel),
      shortcut: shortcut,
      alert: alert,
      badge: badge,
      badgeLabel: badgeLabel,
      onPressed: onPressed ?? () => panels.toggle(panel),
    );

    return [
      item(PanelId.make, icon: Icons.inventory_2_outlined, label: l10n.makeTitle),
      for (final d in shown)
        if (!_isRun(d))
          item(
            PanelId.git,
            id: d.id,
            icon: d.icon,
            label: d.title(l10n),
            shortcut: keyOf(d),
            alert: d is BranchDock ? conflict : null,
            onPressed: () => _toggleDock(d.id),
          ),
      if (runner != null)
        item(
          PanelId.runner,
          icon: Icons.play_arrow_rounded,
          label: l10n.sidebarRunner,
          shortcut: keyOf(runner),
          alert: failed == null ? null : '${failed.title(l10n)}: ${l10n.statusFailed}',
          onPressed: () => _toggleDock(runner.id),
        ),
      item(
        PanelId.explorer,
        icon: Icons.folder_outlined,
        label: l10n.panelExplorer,
        shortcut: shortcutLabel(ShellShortcut.explorer),
      ),
      if (panels.embeddedEditor)
        item(
          PanelId.editor,
          icon: Icons.code_rounded,
          label: l10n.panelEditor,
          shortcut: shortcutLabel(ShellShortcut.editor),
        ),
      item(
        PanelId.terminal,
        icon: Icons.terminal_rounded,
        label: l10n.panelTerminal,
        shortcut: shortcutLabel(ShellShortcut.terminal),
      ),
      item(PanelId.remote, icon: Icons.desktop_windows_outlined, label: l10n.pcTitle),
      item(
        PanelId.notices,
        icon: Icons.notifications_outlined,
        label: l10n.noticesTitle,
        badge: ws.notices.unread,
        badgeLabel: l10n.noticesUnread(ws.notices.unread),
      ),
    ];
  }

  /// 만들 패널들. Git 과 Runner 는 끄고 있어도 만들어 둔다 — 실행이 끝난 것을 알리고 고른 것을 기억한다.
  List<PanelEntry> _entries(List<DockModule> shown) {
    final l10n = AppLocalizations.of(context);
    final panels = widget.panels;
    _built
      ..addAll([PanelId.git, PanelId.runner])
      ..addAll(PanelId.values.where(panels.isShown));
    final gits = [for (final d in shown) if (!_isRun(d)) d];
    final runs = [for (final d in shown) if (_isRun(d)) d];
    Widget group(List<DockModule> docks, String? id) =>
        GithubAdminScope(
          store: _usageStore,
          open: _openGithubAdmin,
          child: DockGroup(docks: docks, workspace: ws, shownId: id, onSelect: _select),
        );
    return [
      for (final id in PanelId.values)
        if (_built.contains(id))
          switch (id) {
            PanelId.make => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.inventory_2_outlined,
              label: l10n.makeTitle,
              builder: (_) => MakePanel(
                flow: _make,
                records: _records,
                workspace: ws,
                runners: [for (final d in runs) if (d.isRunner) d],
                runnerId: _runnerOf(shown)?.id,
                onRunner: (id) => setState(() => _runnerId = id),
                onShowRunner: _select,
                git: widget.docks.whereType<BranchDock>().firstOrNull,
                onGitTab: _showGitTab,
              ),
            ),
            PanelId.git => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: gits.firstOrNull?.icon ?? Icons.account_tree_outlined,
              label: l10n.panelGit,
              builder: (_) => group(gits, gits.firstOrNull?.id),
            ),
            PanelId.runner => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.play_arrow_rounded,
              label: l10n.sidebarRunner,
              builder: (_) => group(runs, _runnerOf(shown)?.id),
            ),
            PanelId.explorer => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.folder_outlined,
              label: l10n.panelExplorer,
              builder: _explorer,
            ),
            // 가운데의 둘은 끄면 내린다. 열린 파일과 터미널은 각자의 컨트롤러가 쥐고 있다.
            PanelId.editor => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.code_rounded,
              label: l10n.panelEditor,
              keep: panels.isOpen(id),
              builder: (_) => CenterArea(editor: _editor),
            ),
            PanelId.terminal => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.terminal_rounded,
              label: l10n.panelTerminal,
              keep: panels.isOpen(id),
              builder: _terminal,
            ),
            PanelId.remote => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.desktop_windows_outlined,
              label: l10n.pcTitle,
              builder: _remotePcPanel,
            ),
            PanelId.notices => PanelEntry(
              id: id,
              bodyKey: _panelKeys[id]!,
              icon: Icons.notifications_outlined,
              label: l10n.noticesTitle,
              keep: false,
              builder: (_) => NoticePanel(notices: ws.notices),
            ),
          },
    ];
  }

  static const _dockShortcuts = [
    ShellShortcut.dock1,
    ShellShortcut.dock2,
    ShellShortcut.dock3,
    ShellShortcut.dock4,
  ];

  TaskbenchMood _mood(List<DockModule> shown) {
    if (shown.any((d) => d.mood(ws) == TaskbenchMood.failed)) {
      return TaskbenchMood.failed;
    }
    if (shown.any((d) => d.busy(ws) || d.mood(ws) == TaskbenchMood.working)) {
      return TaskbenchMood.working;
    }
    return TaskbenchMood.idle;
  }

  Widget _remotePcPanel(BuildContext context) => RemotePcPanel(
    controller: _remotePc,
    active: ws.isOpen ? widget.panels.isShown(PanelId.remote) : _startRemote,
    onOpenCover: _openCover,
  );

  Widget _terminal(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        PanelHeader(
          children: [
            Icon(Icons.terminal_rounded, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                AppLocalizations.of(context).panelTerminal,
                style: theme.textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        Expanded(
          child: TerminalHost(controller: _terminals, settings: _terminalSettings, workspace: ws),
        ),
      ],
    );
  }

  /// 시작 화면에서 연 원격 연결. 사이드바가 없으므로 머리줄의 닫기로 돌아간다.
  Widget _startRemotePanel() => PanelFrame(
    child: KeyedSubtree(
      key: _panelKeys[PanelId.remote],
      child: PanelActions(
        onClose: () => setState(() => _startRemote = false),
        child: Builder(builder: _remotePcPanel),
      ),
    ),
  );

  Widget _startScreen() => StartScreen(
    workspace: ws,
    onOpenFolder: _pickAndOpen,
    onOpenPath: _openPath,
    onCheckEnvironment: ws.checkEnvironment,
    onClone: _clone,
    onGithubAdmin: _openGithubAdmin,
    onRemotePc: () => setState(() => _startRemote = true),
    onLogin: _login,
    onSetToolPath: (_) => _openSettings(SettingsSection.tools),
    dragging: _dragging,
  );

  Widget _workspaceBar() => WorkspaceBar(
    workspace: ws,
    onSettings: _openSettings,
    onAbout: widget.onAbout,
  );

  Widget _explorer(BuildContext context) => ExplorerPanel(
    workspace: ws,
    onOpenFile: _openFile,
    onQuickOpen: _quickOpen,
    quickOpenShortcut: _quickOpenShortcut,
    editor: _editor,
    onNewUntitled: widget.panels.embeddedEditor ? _newUntitled : null,
    view: _explorerView,
    search: _search,
    searchShortcut: shortcutLabel(ShellShortcut.projectSearch),
    problems: _problems,
    problemsShortcut: shortcutLabel(ShellShortcut.problems),
    onOpenAt: _openLocation,
  );

  /// 제목 줄·프로젝트 줄([top])은 창 전체 폭으로 맨 위에 있고, 그 아래가 왼쪽 패널 · 가운데(에디터, 터미널) · 오른쪽 패널이다.
  /// 이 순서는 늘 같고 [sidebar]만 왼쪽 끝이나 오른쪽 끝에 붙는다. 사이드바와 카드의 윗변은 같은 높이다.
  /// 켠 것이 없는 자리는 사라지고, 하나뿐이면 남는 폭을 다 쓴다 (docs/SIDEBAR_LAYOUT.md §2).
  /// 시작 화면에는 사이드바와 패널이 없고 [start] 하나만 있다.
  Widget _body({required Widget top, Widget? sidebar, List<PanelEntry> entries = const [], Widget? start}) {
    final panels = widget.panels;
    final l10n = AppLocalizations.of(context);
    final widths = _panelWidths;
    final atRight = panels.sidebarSide == SidebarSide.right;
    final leftColumn = start == null ? panels.columnOf(PanelSide.left) : null;
    final rightColumn = start == null ? panels.columnOf(PanelSide.right) : null;
    final left = leftColumn != null, right = rightColumn != null;
    final center = start == null && panels.front(PanelSide.center) != null;
    // 가운데가 없으면 구분선은 폭이 정해진 쪽을 바꾼다.
    final dividerMovesLeft = left && (center || (right && PanelWidths.leftIsFixed(leftColumn, rightColumn)));
    return Column(
      children: [
        top,
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: PanelWidths.pad),
            child: LayoutBuilder(
              builder: (context, c) {
                // 열의 폭 (카드 + 틈). 창 크기를 바꾸는 중에도 넘치지 않는다.
                final area = c.maxWidth - (sidebar == null ? 0 : PanelWidths.sidebar);
                ColumnWidth? want(PanelColumn? c) => c == null ? null : (column: c, width: widths.of(c));
                final fit = PanelWidths.fit(area: area, left: want(leftColumn), right: want(rightColumn), center: center);
                // 칸들은 창이 아니라 **패널의 크기**를 화면 크기로 본다. 그렇지 않으면 창이 넓다는 이유로 Git 칸이
                // "넓은 창 배치"(왼쪽 레일)로 바뀌고 단추 라벨 힌트가 좁은 패널에 넘친다.
                const edges = PanelWidths.pad + PanelWidths.handle;
                Widget sized(double width, Widget child) => SizedBox(
                  width: width.clamp(0, double.infinity),
                  height: c.maxHeight,
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(size: Size(width + edges, c.maxHeight)),
                    child: child,
                  ),
                );
                final hosted = {
                  for (final side in PanelSide.values) side: [for (final e in entries) if (panels.sideOf(e.id) == side) e],
                };
                Widget host(PanelSide side) => PanelHost(
                  side: side,
                  panels: panels,
                  entries: hosted[side]!,
                  onMoveTarget: (to) => _panelDrop.value = to,
                );
                // 안 보이는 쪽은 원하는 폭으로 둔다 — 폭 0으로 그리면 배치 오류가 난다.
                Widget kept(PanelSide side, PanelColumn? shown, double card) {
                  final wide = side == PanelSide.left ? PanelColumn.left : PanelColumn.right;
                  final column = shown ?? (hosted[side]!.every((e) => e.id == PanelId.explorer) ? PanelColumn.explorer : wide);
                  return Kept(
                    key: ValueKey('body.${side.name}'),
                    visible: shown != null,
                    child: sized(
                      shown == null ? widths.of(column) - column.gap : card,
                      MinWidthBox(minWidth: column.minCard, child: host(side)),
                    ),
                  );
                }

                // 키가 있어야 사이드바를 옮기거나 다른 자리를 켜고 꺼도 State 가 남는다.
                return Stack(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (!atRight) ?sidebar,
                        const SizedBox(width: PanelWidths.pad),
                        if (start != null) sized(area - edges, start),
                        if (hosted[PanelSide.left]!.isNotEmpty) kept(PanelSide.left, leftColumn, fit.left),
                        if (left && (center || right))
                          PanelDivider(
                            key: const ValueKey('body.leftDivider'),
                            semanticLabel: l10n.panelResizeHandle,
                            // 지금 보이는 폭에서 시작한다.
                            onDelta: (dx) => dividerMovesLeft
                                ? widths.set(leftColumn, fit.left + leftColumn.gap + dx)
                                : widths.set(rightColumn!, fit.right + rightColumn.gap - dx),
                            onReset: () => widths.reset(dividerMovesLeft ? leftColumn : rightColumn!),
                          ),
                        if (center)
                          Expanded(
                            key: const ValueKey('body.center'),
                            child: SizedBox(
                              height: c.maxHeight,
                              child: MinWidthBox(
                                minWidth: PanelWidths.minCenter,
                                child: host(PanelSide.center),
                              ),
                            ),
                          )
                        else if (start == null && !left && !right)
                          Expanded(
                            key: const ValueKey('body.empty'),
                            child: SizedBox(
                              height: c.maxHeight,
                              child: Center(
                                child: Text(
                                  l10n.sidebarEmpty,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ),
                            ),
                          ),
                        if (center && right)
                          PanelDivider(
                            key: const ValueKey('body.divider'),
                            semanticLabel: l10n.panelResizeHandle,
                            // 가운데 쪽으로 끌면 넓어진다.
                            onDelta: (dx) => widths.set(rightColumn, fit.right + rightColumn.gap - dx),
                            onReset: () => widths.reset(rightColumn),
                          ),
                        if (hosted[PanelSide.right]!.isNotEmpty) kept(PanelSide.right, rightColumn, fit.right),
                        const SizedBox(width: PanelWidths.pad),
                        if (atRight) ?sidebar,
                      ],
                    ),
                    ValueListenableBuilder(
                      valueListenable: _panelDrop,
                      builder: (_, side, _) {
                        if (side == null) return const SizedBox.shrink();
                        final atLeft = side == PanelSide.left;
                        final bar = sidebar == null ? 0.0 : PanelWidths.sidebar;
                        // 그쪽에 패널이 있으면 그 자리, 없으면 창의 3분의 1.
                        final card = (atLeft ? left : right) && (center || (left && right))
                            ? (atLeft ? fit.left : fit.right)
                            : area / 3;
                        return Positioned(
                          top: 0,
                          bottom: 0,
                          width: card,
                          left: atLeft ? (atRight ? 0 : bar) + PanelWidths.pad : null,
                          right: atLeft ? null : (atRight ? bar : 0) + PanelWidths.pad,
                          child: PanelGhost(isLeft: atLeft),
                        );
                      },
                    ),
                    ValueListenableBuilder(
                      valueListenable: _sidebarDrop,
                      builder: (_, drop, _) => drop == null
                          ? const SizedBox.shrink()
                          : Align(
                              alignment: drop.side == SidebarSide.left ? Alignment.topLeft : Alignment.topRight,
                              child: SidebarGhost(side: drop.side, height: drop.height),
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // 키 조합은 shell_shortcuts.dart 의 표 한곳에서 정한다 (겹침 검사·터미널 전달 목록과 같은 표).
    final shortcuts = <ShortcutActivator, VoidCallback>{
      activatorOf(ShellShortcut.openFolder): _pickAndOpen,
      activatorOf(ShellShortcut.quickOpen): () {
        if (ws.isOpen) _quickOpen();
      },
      activatorOf(ShellShortcut.projectSearch): _projectSearch,
      activatorOf(ShellShortcut.problems): _showProblems,
      activatorOf(ShellShortcut.settings): _openSettings,
      activatorOf(ShellShortcut.refresh): _refresh,
      // 패널: 저장소가 열려 있을 때만 (시작 화면에는 패널이 없다).
      activatorOf(ShellShortcut.explorer): () {
        if (ws.isOpen) widget.panels.toggle(PanelId.explorer);
      },
      activatorOf(ShellShortcut.editor): () {
        if (ws.isOpen) widget.panels.toggle(PanelId.editor);
      },
      activatorOf(ShellShortcut.terminal): () {
        if (ws.isOpen) widget.panels.toggle(PanelId.terminal);
      },
      for (final (i, s) in _dockShortcuts.indexed)
        activatorOf(s): () {
          if (!ws.isOpen) return;
          final shown = visibleDocks(widget.docks, _empty, ws);
          if (i < shown.length) _toggleDock(shown[i].id);
        },
    };
    return LanguageServerSetupScope(
      setup: _lspSetup,
      child: ProblemsScope(
        controller: _problems,
        child: _buildShell(context, shortcuts),
      ),
    );
  }

  Widget _buildShell(BuildContext context, Map<ShortcutActivator, VoidCallback> shortcuts) {
    final l10n = AppLocalizations.of(context);
    final settings = AppSettingsScope.of(context);
    return CallbackShortcuts(
      bindings: shortcuts,
      child: Focus(
        focusNode: _shellFocus,
        autofocus: true,
        child: DropTarget(
          // 덮은 화면이 있는 동안에는 폴더 끌어놓기를 받지 않는다.
          enable: !_coverOpen,
          // 탐색기 위에 놓는 것은 탐색기가 받는다(복사·이동) — 여기서는 "폴더 열기"로 받지 않는다.
          onDragEntered: (d) => setState(
            () => _dragging = !ExplorerDrag.active && !ExplorerDropZone.contains(d.globalPosition),
          ),
          onDragUpdated: (d) {
            final show = !ExplorerDrag.active && !ExplorerDropZone.contains(d.globalPosition);
            if (show != _dragging) setState(() => _dragging = show);
          },
          onDragExited: (_) => setState(() => _dragging = false),
          onDragDone: (d) {
            setState(() => _dragging = false);
            if (ExplorerDrag.active || ExplorerDropZone.contains(d.globalPosition)) return;
            _onDrop([for (final f in d.files) f.path]);
          },
          child: ListenableBuilder(
            listenable: Listenable.merge([
              ws,
              ws.notices,
              ...widget.docks,
              settings,
              widget.panels,
              _panelWidths,
            ]),
            builder: (context, _) {
              final open = ws.isOpen;
              final onStart = !open && !_startRemote;
              final shown = open
                  ? visibleDocks(widget.docks, _empty, ws)
                  : const <DockModule>[];
              if (open) _restoreLast(shown);
              return AuroraBackground(
                mood: _mood(shown),
                moodEnabled: settings.stateTint,
                child: Scaffold(
                  backgroundColor: Colors.transparent,
                  // 잠깐 뜨는 메시지가 상태를 가리지 않게 Scaffold 의 아래 막대 자리에 둔다.
                  bottomNavigationBar: open
                      ? StatusBar(
                          workspace: ws,
                          docks: shown,
                          panels: widget.panels,
                          editor: _editor,
                          problems: _problems,
                          terminals: _terminals,
                          onBranches: _showBranches,
                          onSelectDock: _select,
                          onProblems: _showProblems,
                        )
                      : null,
                  body: SafeArea(
                    child: Stack(
                      children: [
                        // 제목 줄·프로젝트 줄은 창 전체 폭으로 맨 위에 두고, 그 아래에 사이드바와 카드들, 맨 아래에 상태 막대가 놓인다.
                        _body(
                          top: KeyedSubtree(
                            key: _topKey,
                            child: Column(
                              children: [
                                _workspaceBar(),
                                if (open)
                                  WorkspaceInfoBar(
                                    workspace: ws,
                                    onOpenFolder: _pickAndOpen,
                                    onOpenRecent: _openPath,
                                    onHome: _goHome,
                                    onGithubAdmin: () => _openGithubAdmin(),
                                  ),
                              ],
                            ),
                          ),
                          sidebar: !open
                              ? null
                              : Sidebar(
                                  key: _sidebarKey,
                                  items: _sidebarItems(shown),
                                  side: widget.panels.sidebarSide,
                                  onSide: widget.panels.setSidebarSide,
                                  onDrag: (side) => _sidebarDrop.value = side == null
                                      ? null
                                      : (side: side, height: _sidebarKey.currentContext?.size?.height ?? 0),
                                ),
                          start: open
                              ? null
                              : onStart
                              ? _startScreen()
                              : _startRemotePanel(),
                          entries: open ? _entries(shown) : const [],
                        ),
                        if (_dragging && !onStart)
                          _DropOverlay(title: l10n.dropOverlayTitle),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// 끄는 동안 공유 영역 두 줄 위에 덮는 안내 (§1.11). 그 아래 Dock 영역은 살짝 어둡게 한다.
class _DropOverlay extends StatelessWidget {
  const _DropOverlay({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final overlay = IgnorePointer(
      child: Column(
        children: [
          Container(
            height: sharedBarHeight + projectBarHeight,
            margin: const EdgeInsets.all(4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: scheme.primary, width: 2),
            ),
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall
                  ?.copyWith(color: scheme.primary),
            ),
          ),
          Expanded(
            child: ColoredBox(color: scheme.scrim.withValues(alpha: 0.12)),
          ),
        ],
      ),
    );
    return Positioned.fill(child: overlay);
  }
}
