import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// 셸 위에 덮는 화면(GitHub 관리·원격 PC)의 제목 앞에 두는 돌아가기 버튼.
/// 홈이 아니라 뒤로다 — 덮개를 걷으면 들어오기 전 화면이 그대로 나온다.
class CoverBackButton extends StatelessWidget {
  const CoverBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: AppLocalizations.of(context).coverBack,
    icon: const Icon(Icons.arrow_back_rounded),
    onPressed: () => Navigator.pop(context),
  );
}
