// 창 안의 웹 화면: 공유기 관리 화면과 Vibepollo 의 브라우저 원격 화면.
// webview_flutter 는 macOS 만 지원한다 — 그 밖(Windows)에서는 기본 브라우저로 여는 단추만 보인다.

import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../docks/branch/ui/widgets.dart' show EmptyState;
import '../../l10n/app_localizations.dart';
import '../../theme/app_theme.dart';
import '../../ui/style/status_pill.dart';
import '../remote_pc_settings.dart';

class WebPane extends StatefulWidget {
  const WebPane({super.key, required this.uri, required this.store, required this.embed, this.exposed = false, this.script});

  final Uri uri;
  final RemotePcStore store;

  /// 창 안에 띄울 수 있는가. 아니면 브라우저로 여는 단추.
  final bool embed;

  /// 인터넷을 암호화 없이 지나는 주소인가 — 비밀번호를 넣기 전에 알린다.
  final bool exposed;

  /// [uri]와 같은 곳의 화면을 읽을 때마다 실행할 스크립트.
  final String? script;

  @override
  State<WebPane> createState() => _WebPaneState();
}

class _WebPaneState extends State<WebPane> {
  WebViewController? _web;
  int _progress = 0;
  String? _error;

  /// 지금 보이는 주소. 로그인 정보를 넣기 전에 어디인지 볼 수 있어야 한다.
  late String _address = widget.uri.toString();

  /// 같은 인증서를 두고 여러 요청이 한꺼번에 물을 때 창은 하나만 띄운다.
  final _asking = <String, Future<bool>>{};

  @override
  void initState() {
    super.initState();
    if (widget.embed) _create();
  }

  void _create() {
    final web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => _update(() => _error = null),
          onProgress: (p) => _update(() => _progress = p),
          onPageFinished: _runScript,
          onUrlChange: (c) => _update(() => _address = c.url ?? _address),
          onWebResourceError: (e) {
            // -999: 다른 주소로 넘어가며 취소된 것 — 오류가 아니다.
            if (e.isForMainFrame != false && e.errorCode != -999) _update(() => _error = e.description);
          },
          onHttpAuthRequest: _onHttpAuth,
          onSslAuthError: _onCertificate,
        ),
      )
      // 공유기 화면은 "켜시겠습니까?" 같은 확인 창을 자주 쓴다. 받지 않으면 항상 취소로 답하게 된다.
      ..setOnJavaScriptAlertDialog((r) => _ask(r.message, cancel: false))
      ..setOnJavaScriptConfirmDialog((r) => _ask(r.message))
      ..setOnJavaScriptTextInputDialog(_onPrompt)
      ..loadRequest(widget.uri);
    _web = web;
  }

  void _runScript(String url) {
    final script = widget.script;
    // 다른 곳으로 넘어갔으면 넣지 않는다 — PIN 이 새어 나가면 안 된다.
    if (script == null || Uri.tryParse(url)?.origin != widget.uri.origin) return;
    unawaited(_web?.runJavaScript(script).catchError((Object _) {}));
  }

  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  void dispose() {
    // 원격 화면의 연결을 바로 끊는다 — 웹 화면이 정리될 때까지 기다리면 세션이 남는다.
    final web = _web;
    if (web != null) unawaited(web.loadRequest(Uri.parse('about:blank')).catchError((Object _) {}));
    super.dispose();
  }

  Future<bool> _ask(String message, {bool cancel = true, String? confirm}) async {
    if (!mounted) return false;
    final l10n = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            content: SingleChildScrollView(child: Text(message)),
            actions: [
              if (cancel) TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.commonCancel)),
              FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(confirm ?? l10n.pcConfirm)),
            ],
          ),
        ) ??
        false;
  }

  Future<String> _onPrompt(JavaScriptTextInputDialogRequest request) async {
    if (!mounted) return '';
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => _InputDialog(message: request.message, fields: [(label: '', initial: request.defaultText ?? '', secret: false)]),
    );
    return values?.first ?? '';
  }

  Future<void> _onHttpAuth(HttpAuthRequest request) async {
    if (!mounted) return request.onCancel();
    final l10n = AppLocalizations.of(context);
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => _InputDialog(
        message: l10n.pcLoginTo(request.host),
        fields: [
          (label: l10n.pcUser, initial: '', secret: false),
          (label: l10n.pcPassword, initial: '', secret: true),
        ],
      ),
    );
    if (values == null) return request.onCancel();
    request.onProceed(WebViewCredential(user: values[0], password: values[1]));
  }

  /// 공유기와 Vibepollo 는 스스로 서명한 인증서를 쓴다. 처음에 한 번 묻고 기억하며, 바뀌면 다시 묻는다.
  Future<void> _onCertificate(SslAuthError error) async {
    final platform = error.platform;
    final address = platform is WebKitSslAuthError
        ? '${platform.host}:${platform.port}'
        : '${widget.uri.host}:${widget.uri.port}';
    final data = error.certificate?.data;
    final certificate = data == null ? null : base64Encode(data);
    final known = widget.store.certificateOf(address);
    if (certificate != null && certificate == known) return error.proceed();
    if (!mounted) return error.cancel();
    final l10n = AppLocalizations.of(context);
    final key = '$address $certificate';
    final accepted = await (_asking[key] ??= _ask(
      known == null ? l10n.pcCertificateNew(address) : l10n.pcCertificateChanged(address),
      confirm: l10n.pcCertificateTrust,
    ));
    if (!accepted) {
      // 다시 읽으면 다시 물을 수 있게 잊는다.
      unawaited(_asking.remove(key));
      return error.cancel();
    }
    if (certificate != null) await widget.store.trustCertificate(address, certificate);
    return error.proceed();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final web = _web;
    final openOutside = IconButton(
      tooltip: l10n.pcOpenInBrowser,
      icon: const Icon(Icons.open_in_new_rounded, size: 18),
      onPressed: () => launchUrl(widget.uri),
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
          child: Row(
            children: [
              if (web != null) ...[
                IconButton(
                  tooltip: l10n.pcBack,
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  onPressed: () async {
                    if (await web.canGoBack()) await web.goBack();
                  },
                ),
                IconButton(
                  tooltip: l10n.pcReload,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  // 처음부터 읽지 못했으면 다시 읽을 화면이 없다 — 주소부터 연다.
                  onPressed: () => _error == null ? web.reload() : web.loadRequest(widget.uri),
                ),
              ],
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  _address,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.merge(AppFonts.userContent),
                ),
              ),
              if (widget.exposed)
                StatusPill(
                  label: l10n.pcPlainHttp,
                  tone: Tone.warning,
                  icon: Icons.lock_open_rounded,
                  tooltip: l10n.pcPlainHttpWarning,
                ),
              openOutside,
            ],
          ),
        ),
        SizedBox(
          height: 2,
          child: web != null && _progress < 100 && _error == null ? LinearProgressIndicator(value: _progress / 100) : null,
        ),
        Expanded(
          child: web == null
              ? _Message(icon: Icons.open_in_new_rounded, title: l10n.pcBrowserOnly)
              : _error != null
              ? _Message(icon: Icons.cloud_off_rounded, title: l10n.pcPageFailed, message: _error)
              : WebViewWidget(controller: web),
        ),
      ],
    );
  }
}

/// 낮은 창에서도 넘치지 않게 밀어 볼 수 있는 안내.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.title, this.message});

  final IconData icon;
  final String title;
  final String? message;

  @override
  Widget build(BuildContext context) =>
      Center(child: SingleChildScrollView(child: EmptyState(icon: icon, title: title, message: message)));
}

typedef _Field = ({String label, String initial, bool secret});

class _InputDialog extends StatefulWidget {
  const _InputDialog({required this.message, required this.fields});

  final String message;
  final List<_Field> fields;

  @override
  State<_InputDialog> createState() => _InputDialogState();
}

class _InputDialogState extends State<_InputDialog> {
  late final _controllers = [for (final f in widget.fields) TextEditingController(text: f.initial)];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _submit() => Navigator.pop(context, [for (final c in _controllers) c.text]);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.message),
          for (final (i, f) in widget.fields.indexed)
            TextField(
              controller: _controllers[i],
              autofocus: i == 0,
              obscureText: f.secret,
              autocorrect: false,
              decoration: InputDecoration(labelText: f.label.isEmpty ? null : f.label),
              onSubmitted: (_) => _submit(),
            ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.pcConfirm)),
      ],
    );
  }
}
