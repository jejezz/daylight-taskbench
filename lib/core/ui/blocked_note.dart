// 막힌 곳 한 줄: 이유 + 풀어 주는 단추들 (docs/RELEASE_WIZARD.md §4). 이유 없이 꺼진 단추를 두지 않으려고
// 어느 칸에서든 같은 모양을 쓴다. 무엇이 왜 막혔는지는 각 칸이 정한다.

import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';
import '../../ui/style/status_pill.dart';

/// 막힘을 푸는 단추 하나. [onPressed]가 null이면 꺼져 보인다.
class BlockedAction {
  const BlockedAction(this.label, this.onPressed);

  final String label;
  final VoidCallback? onPressed;
}

class BlockedNote extends StatelessWidget {
  const BlockedNote(this.text, {super.key, this.actions = const [], this.tone = Tone.warning});

  final String text;
  final List<BlockedAction> actions;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(Icons.info_outline_rounded, size: 16, color: toneColor(context, tone)),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SelectableText(text, style: theme.textTheme.bodySmall),
              if (actions.isNotEmpty) BlockedActions(actions),
            ],
          ),
        ),
      ],
    );
  }
}

/// 단추들만. 좁은 칸에서는 아래로 넘긴다.
class BlockedActions extends StatelessWidget {
  const BlockedActions(this.actions, {super.key});

  final List<BlockedAction> actions;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: AppSpacing.xs,
    children: [
      for (final a in actions)
        TextButton(
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          ),
          onPressed: a.onPressed,
          child: Text(a.label),
        ),
    ],
  );
}
