// 원격 PC 의 주소·접속 방법을 적는 창.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../remote_pc_settings.dart';

/// 저장하면 새 설정, 취소하면 null.
Future<RemotePcSettings?> showRemotePcDialog(BuildContext context, RemotePcSettings current) =>
    showDialog<RemotePcSettings>(context: context, builder: (_) => _RemotePcDialog(current));

class _RemotePcDialog extends StatefulWidget {
  const _RemotePcDialog(this.current);

  final RemotePcSettings current;

  @override
  State<_RemotePcDialog> createState() => _RemotePcDialogState();
}

class _RemotePcDialogState extends State<_RemotePcDialog> {
  final _form = GlobalKey<FormState>();
  late final _host = TextEditingController(text: widget.current.host);
  late final _mac = TextEditingController(text: widget.current.mac);
  late final _lan = TextEditingController(text: widget.current.routerLan);
  late final _wan = TextEditingController(text: widget.current.routerWan);
  late RemoteApp _app = widget.current.app;

  @override
  void dispose() {
    for (final c in [_host, _mac, _lan, _wan]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      RemotePcSettings(
        host: _host.text.trim(),
        mac: normalizeMac(_mac.text) ?? '',
        routerLan: parseWebAddress(_lan.text)?.toString() ?? '',
        routerWan: parseWebAddress(_wan.text)?.toString() ?? '',
        app: _app,
        connectWhenOn: widget.current.connectWhenOn,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    /// 비워 두는 것은 괜찮고, 적었으면 [valid]여야 한다.
    Widget field(TextEditingController controller, String label, String hint, bool Function(String) valid, String error) =>
        Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: TextFormField(
            controller: controller,
            decoration: InputDecoration(labelText: label, hintText: hint),
            autocorrect: false,
            validator: (v) => (v ?? '').trim().isEmpty || valid(v!.trim()) ? null : error,
            onFieldSubmitted: (_) => _save(),
          ),
        );

    return AlertDialog(
      insetPadding: const EdgeInsets.all(16),
      title: Text(l10n.pcSettingsTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.sm),
                field(_host, l10n.pcHost, '192.168.0.10', isValidHost, l10n.pcHostInvalid),
                field(_mac, l10n.pcMac, 'AA:BB:CC:DD:EE:FF', (v) => normalizeMac(v) != null, l10n.pcMacInvalid),
                field(_lan, l10n.pcRouterLan, 'http://192.168.0.1', (v) => parseWebAddress(v) != null, l10n.pcAddressInvalid),
                field(_wan, l10n.pcRouterWan, 'http://203.0.113.5:8080', (v) => parseWebAddress(v) != null, l10n.pcAddressInvalid),
                Text(l10n.pcApp, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                SegmentedButton<RemoteApp>(
                  showSelectedIcon: false,
                  segments: [for (final a in RemoteApp.values) ButtonSegment(value: a, label: Text(a.label))],
                  selected: {_app},
                  onSelectionChanged: (v) => setState(() => _app = v.first),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(l10n.pcPasswordNote, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _save, child: Text(l10n.commonSave)),
      ],
    );
  }
}
