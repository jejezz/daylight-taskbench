// 설정 창 (conventions/settings.md). 바꾼 값은 바로 적용되고 저장된다 — 확인·적용 버튼은 없다.
//
// 이 앱의 기본 창 폭은 380~440 이라 **도킹한 좁은 배치가 기본**이다: 설정 창은 앱 창보다 커질 수 없으므로
// 창 크기만 보고 배치를 고른다 — 너비 560 이상은 왼쪽 구역 목록(160), 미만은 위쪽 ChoiceChip 한 줄.
// 구역을 더하려면 [SettingsSection]에 한 줄을 더한다 (앞으로 편집기·Branch·Flutty 구역이 들어온다).

import 'dart:math' as math;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/tool_install.dart';
import '../core/tool_paths.dart';
import '../docks/branch/repo/repo_prefs.dart';
import '../docks/flutty/secrets/secrets_screen.dart';
import '../l10n/app_localizations.dart';
import '../editor/editor_settings.dart';
import '../terminal/terminal_settings.dart';
import '../ui/shell/panels/panel_layout.dart';
import '../workspace/workspace_scope.dart';
import '../lsp/server_setup.dart';
import 'app_settings.dart';
import 'language_servers_section.dart';
import 'settings_fonts.dart';
import 'settings_menus.dart';

enum SettingsSection {
  appearance(Icons.palette_outlined),
  language(Icons.language_rounded),
  editor(Icons.edit_note_rounded),
  languageServers(Icons.hub_outlined),
  terminal(Icons.terminal_rounded),
  branch(Icons.call_split_rounded),
  tools(Icons.build_outlined),
  secrets(Icons.key_rounded);

  const SettingsSection(this.icon);

  final IconData icon;

  String label(AppLocalizations l10n) => switch (this) {
    appearance => l10n.settingsSectionAppearance,
    language => l10n.settingsSectionLanguage,
    editor => l10n.settingsSectionEditor,
    languageServers => l10n.settingsSectionLanguageServers,
    terminal => l10n.settingsSectionTerminal,
    branch => l10n.dockBranchTitle,
    tools => l10n.settingsSectionTools,
    secrets => l10n.fdSecretsTitle,
  };
}

Future<void> showSettingsDialog(
  BuildContext context, {
  SettingsSection initial = SettingsSection.appearance,
  LanguageServerSetup? languageServers,
}) {
  // 언어 서버 점검은 셸(앱 루트 아래)에 있다 — 창은 루트 Navigator 위에 뜨므로 부른 자리에서 가져가 다시 내린다.
  // 셸 자신의 context 는 [LanguageServerSetupScope] 위라 찾지 못한다 — 셸은 [languageServers]로 넘긴다.
  final lsp = languageServers ?? LanguageServerSetupScope.maybeOf(context);
  return showDialog<void>(
    context: context,
    builder: (_) {
      final dialog = SettingsDialog(initial: initial);
      return lsp == null ? dialog : LanguageServerSetupScope(setup: lsp, child: dialog);
    },
  );
}

/// 구역 목록을 왼쪽 열로 두는 최소 너비 (이 아래면 위쪽 칩).
const double settingsWideWidth = 560;

class SettingsDialog extends StatefulWidget {
  const SettingsDialog({super.key, this.initial = SettingsSection.appearance});

  final SettingsSection initial;

  @override
  State<SettingsDialog> createState() => _SettingsDialogState();
}

class _SettingsDialogState extends State<SettingsDialog> {
  late SettingsSection _section = _available(widget.initial) ? widget.initial : SettingsSection.appearance;

  /// 칸·도구 구역은 해당 객체가 앱 루트에서 내려와 있을 때만 (설정 창이 앱 안 어디서나 같은 코드로 뜬다).
  bool _available(SettingsSection s) => switch (s) {
    SettingsSection.editor => PanelLayoutScope.maybeOf(context) != null,
    SettingsSection.languageServers => LanguageServerSetupScope.maybeOf(context) != null,
    SettingsSection.terminal => TerminalSettingsScope.maybeOf(context) != null,
    SettingsSection.branch => WorkspaceScope.maybeOf(context) != null,
    SettingsSection.tools => ToolPathsScope.maybeOf(context) != null,
    // macOS 릴리스 서명 시크릿 — Windows 릴리스는 시크릿이 필요 없다 (Flutty 원본과 같은 규칙).
    SettingsSection.secrets => SecretsPanel.available && WorkspaceScope.maybeOf(context) != null,
    _ => true,
  };

  List<SettingsSection> get _sections => [
    for (final s in SettingsSection.values)
      if (_available(s)) s,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final screen = MediaQuery.sizeOf(context);
    // 바깥 여백 16(양쪽 32), 제목 줄 + 닫기 줄이 차지하는 높이 150 (settings.md "크기와 도킹한 창").
    final width = math.min(640.0, screen.width - 32);
    final height = (screen.height - 32 - 150).clamp(160.0, 380.0);
    final wide = width >= settingsWideWidth;
    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      title: Text(l10n.settingsTitle),
      contentPadding: EdgeInsets.fromLTRB(wide ? 0 : 16, 8, 16, 0),
      content: SizedBox(
        width: width,
        height: height,
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 160,
                    child: ListView(
                      children: [
                        for (final s in _sections)
                          _SectionTile(
                            selected: s == _section,
                            icon: s.icon,
                            label: s.label(l10n),
                            onTap: () => setState(() => _section = s),
                          ),
                      ],
                    ),
                  ),
                  const VerticalDivider(),
                  Expanded(child: _Content(section: _section, leftPadding: 16)),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SectionChips(
                    sections: _sections,
                    selected: _section,
                    onSelected: (s) => setState(() => _section = s),
                  ),
                  const Divider(height: 16),
                  Expanded(child: _Content(section: _section, leftPadding: 0)),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonClose),
        ),
      ],
    );
  }
}

/// 좁은 배치의 구역 칩 한 줄. 마우스 세로 휠로도 좌우로 넘긴다 (가로 휠·Shift+휠·터치패드는 원래 된다).
class _SectionChips extends StatefulWidget {
  const _SectionChips({required this.sections, required this.selected, required this.onSelected});

  final List<SettingsSection> sections;
  final SettingsSection selected;
  final ValueChanged<SettingsSection> onSelected;

  @override
  State<_SectionChips> createState() => _SectionChipsState();
}

class _SectionChipsState extends State<_SectionChips> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || event.scrollDelta.dx != 0 || !_controller.hasClients) return;
    final position = _controller.position;
    final target = (position.pixels + event.scrollDelta.dy).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (target == position.pixels) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) => _controller.jumpTo(target));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Listener(
      onPointerSignal: _onSignal,
      child: SingleChildScrollView(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final s in widget.sections)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  selected: s == widget.selected,
                  showCheckmark: false,
                  avatar: Icon(s.icon, size: 16),
                  label: Text(s.label(l10n)),
                  onSelected: (_) => widget.onSelected(s),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.section, required this.leftPadding});

  final SettingsSection section;
  final double leftPadding;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.only(left: leftPadding, bottom: 16),
    child: switch (section) {
      SettingsSection.appearance => const _AppearanceSection(),
      SettingsSection.language => const _LanguageSection(),
      SettingsSection.editor => const _EditorSection(),
      SettingsSection.languageServers => LanguageServersSection(setup: LanguageServerSetupScope.maybeOf(context)!),
      SettingsSection.terminal => const _TerminalSection(),
      SettingsSection.branch => const _BranchSection(),
      SettingsSection.tools => const _ToolsSection(),
      SettingsSection.secrets => const SecretsPanel(),
    },
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12, bottom: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleSmall
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

/// 고른 구역은 배경을 채우는 대신 왼쪽에 굵은 선(3px)으로 표시한다 — 고대비에서도 글자가 읽힌다.
class _SectionTile extends StatelessWidget {
  const _SectionTile({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = selected ? scheme.primary : scheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          // 선택 안 된 줄도 같은 폭을 비워 둬서, 고를 때 글자가 옆으로 밀리지 않는다.
          border: Border(
            left: BorderSide(
              width: 3,
              color: selected ? scheme.primary : Colors.transparent,
            ),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: selected ? scheme.onSurface : color),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearanceSection extends StatelessWidget {
  const _AppearanceSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = AppSettingsScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(l10n.settingsMode),
        const ModeSegmentedButton(),
        _Heading(l10n.settingsPalette),
        const ColorPaletteChips(),
        _Heading(l10n.settingsUiFont),
        const UiFontPicker(),
        _Heading(l10n.settingsTextScale),
        const TextScaleSlider(),
        if (PanelLayoutScope.maybeOf(context) case final panels?) ...[
          _Heading(l10n.settingsSidebarSide),
          SegmentedButton<SidebarSide>(
            segments: [
              ButtonSegment(value: SidebarSide.left, label: Text(l10n.settingsSidebarLeft)),
              ButtonSegment(value: SidebarSide.right, label: Text(l10n.settingsSidebarRight)),
            ],
            selected: {panels.sidebarSide},
            onSelectionChanged: (s) => panels.setSidebarSide(s.first),
          ),
          _Heading(l10n.settingsPanelPlaces),
          Text(l10n.settingsPanelPlacesHelp, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.restart_alt_rounded, size: 18),
              label: Text(l10n.settingsPanelPlacesReset),
              onPressed: panels.isDefaultPlaces ? null : panels.resetPlaces,
            ),
          ),
        ],
        const SizedBox(height: 8),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.settingsStateTint),
          subtitle: Text(l10n.settingsStateTintHelp),
          value: settings.stateTint,
          onChanged: settings.setStateTint,
        ),
      ],
    );
  }
}

/// 편집기 구역 (§1.13): 내장 편집기를 쓸지(끄면 편집기 패널이 없고 파일은 외부 VS Code 로 열린다), 글꼴·색상 구성표,
/// 들여쓰기 선, 저장할 때 정렬.
class _EditorSection extends StatelessWidget {
  const _EditorSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final panels = PanelLayoutScope.of(context);
    final editor = EditorSettingsScope.maybeOf(context);
    final bodySmall = Theme.of(context).textTheme.bodySmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.settingsEditorEmbedded),
          subtitle: Text(l10n.settingsEditorEmbeddedHelp),
          value: panels.embeddedEditor,
          onChanged: panels.setEmbeddedEditor,
        ),
        if (editor != null) ...[
          _Heading(l10n.settingsEditorFont),
          EditorFontPicker(settings: editor),
          const SizedBox(height: 6),
          Text(l10n.settingsEditorFontHelp, style: bodySmall),
          _Heading(l10n.settingsEditorScheme),
          EditorSchemePicker(settings: editor),
          const SizedBox(height: 6),
          Text(l10n.settingsEditorSchemeHelp, style: bodySmall),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.settingsIndentGuides),
            subtitle: Text(l10n.settingsIndentGuidesNote),
            value: editor.indentGuides,
            onChanged: editor.setIndentGuides,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.settingsFormatOnSave),
            subtitle: Text(l10n.settingsFormatOnSaveNote),
            value: editor.formatOnSave,
            onChanged: editor.setFormatOnSave,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.settingsHotReloadOnSave),
            subtitle: Text(l10n.settingsHotReloadOnSaveNote),
            value: editor.hotReloadOnSave,
            onChanged: editor.setHotReloadOnSave,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.settingsAnalyzeOnSave),
            subtitle: Text(l10n.settingsAnalyzeOnSaveNote),
            value: editor.analyzeOnSave,
            onChanged: editor.setAnalyzeOnSave,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: Text(l10n.settingsLanguageServers),
            subtitle: Text(l10n.settingsLanguageServersNote),
            value: editor.languageServers,
            onChanged: editor.setLanguageServers,
          ),
        ],
      ],
    );
  }
}

/// 터미널 구역 (§1.13): 색상 구성표·글자 크기(바로 적용)와 스크롤백(새 탭부터).
class _TerminalSection extends StatelessWidget {
  const _TerminalSection();

  static const _scrollbackChoices = [1000, 5000, 10000, 50000, 100000];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = TerminalSettingsScope.maybeOf(context)!;
    final choices = {..._scrollbackChoices, settings.scrollback}.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(l10n.settingsTerminalScheme),
        TerminalSchemePicker(settings: settings),
        _Heading(l10n.settingsTerminalFontSize),
        Row(
          children: [
            Expanded(
              child: Slider(
                min: TerminalSettings.minSize,
                max: TerminalSettings.maxSize,
                divisions: (TerminalSettings.maxSize - TerminalSettings.minSize).round(),
                value: settings.size,
                label: settings.size.round().toString(),
                onChanged: settings.setSize,
              ),
            ),
            SizedBox(
              width: 36,
              child: Text('${settings.size.round()}', textAlign: TextAlign.end),
            ),
          ],
        ),
        _Heading(l10n.settingsTerminalScrollback),
        DropdownButton<int>(
          value: settings.scrollback,
          items: [
            for (final n in choices) DropdownMenuItem(value: n, child: Text('$n')),
          ],
          onChanged: (v) {
            if (v != null) settings.setScrollback(v);
          },
        ),
        const SizedBox(height: 8),
        Text(l10n.settingsTerminalHelp, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _LanguageSection extends StatelessWidget {
  const _LanguageSection();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Heading(l10n.settingsLanguage),
        const LanguageSegmentedButton(),
      ],
    );
  }
}

/// 도구 경로 (git·gh·… ) — 줄마다 찾은 경로를 보이고, 직접 지정하거나 지울 수 있다.
class _ToolsSection extends StatelessWidget {
  const _ToolsSection();

  @override
  Widget build(BuildContext context) {
    final tools = ToolPathsScope.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    if (tools == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.toolsIntro, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const ValueKey('toolsRecheck'),
          onPressed: tools.recheck,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text(l10n.lspSetupRecheck),
        ),
        for (final t in tools.known) _ToolRow(tools: tools, spec: t),
      ],
    );
  }
}

class _ToolRow extends StatefulWidget {
  const _ToolRow({required this.tools, required this.spec});

  final ToolPaths tools;
  final ToolSpec spec;

  @override
  State<_ToolRow> createState() => _ToolRowState();
}

class _ToolRowState extends State<_ToolRow> {
  late final _controller = TextEditingController(
    text: widget.tools.customPath(widget.spec.name) ?? '',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _browse() async {
    final file = await openFile();
    if (file == null) return;
    _controller.text = file.path;
    await widget.tools.set(widget.spec.name, file.path);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: widget.tools,
      builder: (context, _) {
        final found = widget.tools.resolved(widget.spec.name);
        final custom = widget.tools.customPath(widget.spec.name) != null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Heading(widget.spec.label),
            Row(
              children: [
                Icon(
                  found != null
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  size: 16,
                  color: found != null
                      ? theme.colorScheme.primary
                      : theme.colorScheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    found != null ? l10n.toolsFound(found) : l10n.toolsNotFound,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
                if (custom)
                  Text(l10n.toolsCustom, style: theme.textTheme.labelSmall),
              ],
            ),
            if (found == null) _InstallHelp(tools: widget.tools, name: widget.spec.name),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l10n.toolsPathHint,
                      border: const OutlineInputBorder(),
                    ),
                    onSubmitted: (v) => widget.tools.set(widget.spec.name, v),
                  ),
                ),
                IconButton(
                  tooltip: l10n.toolsBrowse,
                  icon: const Icon(Icons.folder_open_rounded),
                  onPressed: _browse,
                ),
                IconButton(
                  tooltip: l10n.toolsClear,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: custom
                      ? () {
                          _controller.clear();
                          widget.tools.set(widget.spec.name, null);
                        }
                      : null,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// 못 찾은 도구 아래: 설치 명령(설치 단추·복사)과 공식 문서 링크.
class _InstallHelp extends StatefulWidget {
  const _InstallHelp({required this.tools, required this.name});

  final ToolPaths tools;
  final String name;

  @override
  State<_InstallHelp> createState() => _InstallHelpState();
}

class _InstallHelpState extends State<_InstallHelp> {
  String? _command;

  @override
  void initState() {
    super.initState();
    _command = installCommandFor(widget.name);
    widget.tools.addListener(_find);
    _find();
  }

  Future<void> _find() async {
    final command = await findInstallCommand(widget.name, widget.tools.runner);
    if (mounted && command != _command) setState(() => _command = command);
  }

  @override
  void dispose() {
    widget.tools.removeListener(_find);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(context).textTheme.bodySmall;
    final command = _command;
    final guide = installGuides[widget.name];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.name == 'dart') Text(l10n.lspHintDartWithFlutter, style: style),
        if (widget.name == 'csharp-ls' && command == null) Text(l10n.lspHintNeedDotnet, style: style),
        if (command != null)
          InstallCommandBox(
            command: command,
            runInTerminal: LanguageServerSetupScope.maybeOf(context)?.runInTerminal,
            note: l10n.toolsAfterInstall,
          ),
        if (guide != null)
          TextButton.icon(
            key: ValueKey('toolGuide-${widget.name}'),
            onPressed: () => launchUrl(Uri.parse(guide)),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: Text(l10n.toolsInstallGuide),
          ),
      ],
    );
  }
}

/// Branch Dock 설정 — 자동 fetch(5분마다·창으로 돌아올 때)와 파일을 여는 편집기 명령.
/// 편집기 명령은 탐색기와 변경 파일 열기가 함께 쓴다 (공통 키 `editor_command`).
class _BranchSection extends StatefulWidget {
  const _BranchSection();

  @override
  State<_BranchSection> createState() => _BranchSectionState();
}

class _BranchSectionState extends State<_BranchSection> {
  TextEditingController? _editor;

  @override
  void dispose() {
    _editor?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ws = WorkspaceScope.maybeOf(context);
    if (ws == null) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    final prefs = RepoPrefs(ws.prefs);
    _editor ??= TextEditingController(text: ws.editorCommand);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          dense: true,
          title: Text(l10n.bdMenuAutoFetch),
          value: prefs.autoFetch,
          onChanged: (v) async {
            await prefs.setAutoFetch(v);
            if (mounted) setState(() {});
          },
        ),
        _Heading(l10n.bdMenuEditor),
        Text(
          l10n.bdEditorMessage,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _editor,
          decoration: InputDecoration(
            isDense: true,
            hintText: 'code',
            border: const OutlineInputBorder(),
            labelText: l10n.bdEditorLabel,
          ),
          onChanged: ws.setEditorCommand,
        ),
      ],
    );
  }
}
