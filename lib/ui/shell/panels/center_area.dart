// 패널 옆의 가운데 자리: 에디터 | 터미널 전환 (docs/SIDEBAR_LAYOUT.md §2.4). 켜면 창이 넓어진다.
// 두 쪽은 서로 전환되어도 위젯을 살려 둔다 (열린 파일·터미널 세션이 유지돼야 하므로).

import 'package:flutter/material.dart';

import '../../../editor/editor_controller.dart';
import '../../../editor/editor_host.dart';
import '../../../l10n/app_localizations.dart';
import '../../../terminal/terminal_host.dart';
import '../../../terminal/terminal_sessions_controller.dart';
import '../../../terminal/terminal_settings.dart';
import '../../../workspace/workspace.dart';
import 'panel_header.dart';
import 'panel_layout.dart';
import 'quiet_when_hidden.dart';

/// 가운데: 위에 파일 탭 줄(오른쪽 끝에 에디터↔터미널 전환), 아래에 에디터 또는 터미널 중 하나만 보인다.
class CenterArea extends StatelessWidget {
  const CenterArea({
    super.key,
    required this.panels,
    required this.workspace,
    required this.terminals,
    required this.terminalSettings,
    required this.editor,
  });

  final PanelLayout panels;
  final Workspace workspace;
  final TerminalSessionsController terminals;
  final TerminalSettings terminalSettings;
  final EditorController editor;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shown = panels.center;
    return Column(
      children: [
        PanelHeader(
          children: [
            if (panels.canSwitchCenter)
              // 둘 다 켜져 있으면 전환 단추가 곧 제목이다 (보이는 쪽이 강조된다). 좁은 창(최소 폭)에서는 줄어든다.
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: SegmentedButton<CenterView>(
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      segments: [
                        ButtonSegment(
                          value: CenterView.editor,
                          icon: const Icon(Icons.edit_note_rounded, size: 16),
                          label: Text(l10n.panelEditor),
                        ),
                        ButtonSegment(
                          value: CenterView.terminal,
                          icon: const Icon(Icons.terminal_rounded, size: 16),
                          label: Text(l10n.panelTerminal),
                        ),
                      ],
                      selected: {shown ?? CenterView.editor},
                      onSelectionChanged: (s) => panels.showCenter(s.first),
                    ),
                  ),
                ),
              )
            else ...[
              // 파일 탭이 들어올 자리 (단계 15). 지금은 현재 보이는 패널 이름만 보인다.
              Icon(
                shown == CenterView.terminal
                    ? Icons.terminal_rounded
                    : Icons.edit_note_rounded,
                size: 18,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  shown == CenterView.terminal
                      ? l10n.panelTerminal
                      : l10n.panelEditor,
                  style: theme.textTheme.titleSmall,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            // 지금 보이는 쪽(에디터 또는 터미널)을 그 자리에서 끈다. 둘 다 켜져 있으면 다른 쪽은 그대로 남는다.
            PanelCloseButton(
              onPressed: () => shown == CenterView.terminal
                  ? panels.setTerminal(false)
                  : panels.setEditor(false),
            ),
          ],
        ),
        Expanded(
          // 안 보이는 쪽도 위젯을 살려 둔다 (State 유지).
          child: Stack(
            children: [
              if (panels.editorShown)
                _Switchable(
                  visible: shown == CenterView.editor,
                  child: EditorHost(controller: editor),
                ),
              if (panels.terminalShown)
                _Switchable(
                  visible: shown == CenterView.terminal,
                  child: TerminalHost(
                    controller: terminals,
                    settings: terminalSettings,
                    workspace: workspace,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Switchable extends StatelessWidget {
  const _Switchable({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: Offstage(
      offstage: !visible,
      child: QuietWhenHidden(visible: visible, child: child),
    ),
  );
}
