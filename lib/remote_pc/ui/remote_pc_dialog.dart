// 원격 PC 의 주소·접속 방법을 적는 창.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../lan_scan.dart';
import '../pc_checkup.dart' show looksSameNetwork;
import '../remote_pc_settings.dart';

/// 저장하면 새 설정, 취소하면 null.
Future<RemotePcSettings?> showRemotePcDialog(
  BuildContext context,
  RemotePcSettings current, {
  Future<LanScan> Function()? findPcs,
}) => showDialog<RemotePcSettings>(context: context, builder: (_) => _RemotePcDialog(current, findPcs));

class _RemotePcDialog extends StatefulWidget {
  const _RemotePcDialog(this.current, this.findPcs);

  final RemotePcSettings current;

  /// null 이면 찾기 단추를 보이지 않는다.
  final Future<LanScan> Function()? findPcs;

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

  bool _finding = false;
  LanScan? _found;

  Future<void> _find() async {
    setState(() {
      _finding = true;
      _found = null;
    });
    LanScan found;
    try {
      found = await widget.findPcs!();
    } on Exception {
      found = const LanScan();
    }
    if (!mounted) return;
    setState(() {
      _finding = false;
      _found = found;
    });
  }

  void _use(LanDevice pc, String router) => setState(() {
    // MAC 을 알아내지 못했으면, 같은 PC 일 때만 적어 둔 값을 남긴다.
    if (pc.mac.isNotEmpty || _host.text.trim() != pc.ip) _mac.text = pc.mac;
    _host.text = pc.ip;
    // 직접 적어 둔 공유기 주소는 바꾸지 않는다. VPN 으로 찾은 PC 면 지금 네트워크의 공유기는 집의 것이 아니다.
    if (_lan.text.trim().isEmpty && router.isNotEmpty && looksSameNetwork(pc.ip, [router]) == true) _lan.text = 'http://$router';
  });

  /// 찾기 단추와 찾은 PC. 고르면 아래 칸이 채워진다.
  Widget _finder(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final found = _found;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          OutlinedButton.icon(
            onPressed: _finding ? null : _find,
            icon: const Icon(Icons.search_rounded, size: 18),
            label: Text(_finding ? l10n.pcFinding : l10n.pcFind),
          ),
          if (_finding) const Padding(padding: EdgeInsets.only(top: AppSpacing.sm), child: LinearProgressIndicator()),
          if (found != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(found.pcs.isEmpty ? l10n.pcFindNone : l10n.pcFindPick, style: theme.textTheme.bodySmall),
            for (final pc in found.pcs)
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                selected: _host.text.trim() == pc.ip,
                leading: Icon(
                  _host.text.trim() == pc.ip
                      ? Icons.check_circle_rounded
                      : Icons.desktop_windows_outlined,
                  size: 20,
                ),
                title: Text(pc.name.isEmpty ? pc.ip : pc.name),
                subtitle: Text('${pc.ip} · ${pc.mac.isEmpty ? l10n.pcFindNoMac : pc.mac}${pc.streams ? '\n${l10n.pcFindStreams}' : ''}'),
                onTap: () => _use(pc, found.router),
              ),
          ],
        ],
      ),
    );
  }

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
        role: widget.current.role,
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
                Text(l10n.pcRegisterNote, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: AppSpacing.md),
                if (widget.findPcs != null) _finder(l10n),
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
