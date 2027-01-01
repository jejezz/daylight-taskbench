import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';

/// 페어링하는 동안의 PIN 과 지금 할 일. 좁은 패널과 덮는 화면이 함께 쓴다.
class PairingBar extends StatelessWidget {
  const PairingBar({super.key, required this.pin, required this.onCancel, this.onOpenPage});

  final String pin;
  final VoidCallback onCancel;

  /// PIN 입력 화면을 여는 단추. 바로 아래에 그 화면이 있으면 null.
  final VoidCallback? onOpenPage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Column(
                children: [
                  Text('PIN', style: theme.textTheme.bodySmall),
                  SelectableText(pin, style: theme.textTheme.headlineSmall),
                ],
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Text(
                  onOpenPage == null ? l10n.pcPairingNow : l10n.pcPairingManual,
                  style: theme.textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              if (onOpenPage != null) FilledButton(onPressed: onOpenPage, child: Text(l10n.pcCkPairOpenPin)),
              OutlinedButton(onPressed: onCancel, child: Text(l10n.commonCancel)),
            ],
          ),
        ],
      ),
    );
  }
}
