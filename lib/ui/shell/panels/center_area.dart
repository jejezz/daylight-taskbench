// 가운데에 고정된 에디터 (docs/SIDEBAR_LAYOUT.md §2.4). 켜면 창이 넓어진다. 열린 파일은 [EditorController]가 쥐고 있어 껐다 켜도 남는다.

import 'package:flutter/material.dart';

import '../../../editor/editor_controller.dart';
import '../../../editor/editor_host.dart';
import '../../../l10n/app_localizations.dart';
import '../../../theme/app_theme.dart';
import 'panel_header.dart';

class CenterArea extends StatelessWidget {
  const CenterArea({super.key, required this.editor});

  final EditorController editor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        PanelHeader(
          children: [
            Icon(Icons.edit_note_rounded, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                AppLocalizations.of(context).panelEditor,
                style: theme.textTheme.titleSmall,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        Expanded(child: EditorHost(controller: editor)),
      ],
    );
  }
}
