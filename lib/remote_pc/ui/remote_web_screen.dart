// 원격 연결에서 여는 웹 화면(공유기 관리, PC 화면, PIN 입력). 패널 폭에는 좁아서 GitHub 관리처럼 창 전체를 덮는다.

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/ui/cover_back_button.dart';
import '../../theme/app_theme.dart';
import '../remote_pc_controller.dart';
import 'pairing_bar.dart';

class RemoteWebScreen extends StatelessWidget {
  const RemoteWebScreen({super.key, required this.title, required this.page, this.header});

  final String title;

  /// 제목 줄 아래의 안내.
  final Widget? header;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.pop(context)},
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 제목 표시줄과 이어지는 윗줄이라 앱 바와 같은 색이다 (title-bar.md §1).
                Container(
                  color: theme.appBarTheme.backgroundColor,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      const CoverBackButton(),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(child: Text(title, style: theme.textTheme.titleMedium, overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ?header,
                Expanded(child: page),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// PIN 입력 화면. 페어링이 끝나거나 취소되면 스스로 닫힌다. 먼저 닫아도 페어링은 이어진다.
class RemotePairingScreen extends StatefulWidget {
  const RemotePairingScreen({super.key, required this.pc, required this.title, required this.page});

  final RemotePcController pc;
  final String title;
  final Widget page;

  @override
  State<RemotePairingScreen> createState() => _RemotePairingScreenState();
}

class _RemotePairingScreenState extends State<RemotePairingScreen> {
  late final _pin = widget.pc.pairingPin ?? '';

  @override
  void initState() {
    super.initState();
    widget.pc.addListener(_closeWhenDone);
  }

  @override
  void dispose() {
    widget.pc.removeListener(_closeWhenDone);
    super.dispose();
  }

  void _closeWhenDone() {
    if (!mounted || widget.pc.pairingPin != null) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    // 위에 인증서나 로그인 창이 떠 있으면 함께 닫는다.
    Navigator.of(context)
      ..popUntil((r) => r == route)
      ..pop();
  }

  @override
  Widget build(BuildContext context) => RemoteWebScreen(
    title: widget.title,
    header: PairingBar(pin: _pin, onCancel: widget.pc.cancelPairing),
    page: widget.page,
  );
}
