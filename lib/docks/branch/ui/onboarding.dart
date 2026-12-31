import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../git/commands.dart';
import '../github/onboarding.dart';
import 'package:daylight_taskbench/l10n/app_localizations.dart';
import '../repo/environment.dart';
import 'package:daylight_taskbench/core/command_runner.dart';
import 'package:daylight_taskbench/theme/app_theme.dart';
import 'action_sheet.dart';
import 'widgets.dart';

/// 로그인 안내 (PLAN.md 3.1, UI_UX.md §8): SSH | HTTPS. SSH를 고르면 5단계 —
/// 키 확인 → 로그인(기기 코드) → 공개 키 올리기 → 연결 확인 → 프로토콜.
/// 키와 암호 문구는 앱이 받지 않는다. 키 만들기는 명령을 복사해 터미널에서.
///
/// [Taskbench에서 달라진 곳] [runner]를 직접 받는다. 시작 화면·GitHub 관리에서도 여는데 그곳은 Branch 칸의
/// `ServicesScope` 밖이라 거기서 찾으면 예외가 난다.
Future<void> showLoginSheet(
  BuildContext context,
  EnvironmentStatus env, {
  required CommandRunner runner,
  required VoidCallback onChanged,
  bool preferSsh = false,
}) {
  return showActionSheet<void>(
    context,
    (context) => _LoginSheet(env: env, runner: runner, onChanged: onChanged, preferSsh: preferSsh),
  );
}

/// SSH로 작업 중이거나 원격이 SSH 주소면 SSH를 권한다.
bool sshPreferred({bool remoteIsSsh = false}) =>
    remoteIsSsh || (Platform.environment['SSH_CONNECTION']?.isNotEmpty ?? false);

class _LoginSheet extends StatefulWidget {
  const _LoginSheet({required this.env, required this.runner, required this.onChanged, required this.preferSsh});

  final EnvironmentStatus env;
  final CommandRunner runner;
  final VoidCallback onChanged;
  final bool preferSsh;

  @override
  State<_LoginSheet> createState() => _LoginSheetState();
}

class _LoginSheetState extends State<_LoginSheet> {
  late bool _ssh = widget.preferSsh;
  late bool _loggedIn = widget.env.ghLoggedIn;
  List<String> _keys = findPublicKeys();
  String? _selectedKey;

  Process? _login;
  String? _code;
  String _loginOutput = '';
  String? _keyUpload;
  bool? _sshOk;
  bool _checkingSsh = false;

  @override
  void initState() {
    super.initState();
    _selectedKey = _keys.firstOrNull;
  }

  @override
  void dispose() {
    _login?.kill();
    super.dispose();
  }

  Map<String, String> get _env => {'PATH': widget.runner.effectivePath, 'NO_COLOR': '1'};

  /// `gh auth login --web`을 띄우고 출력에서 일회용 코드를 읽는다.
  /// 사용자가 브라우저에서 코드를 넣으면 프로세스가 끝난다.
  Future<void> _startLogin() async {
    final command = GhCommands.authLogin(ssh: _ssh);
    setState(() {
      _code = null;
      _loginOutput = '';
    });
    final p = await Process.start(widget.runner.spawnTarget(command.first), command.sublist(1), environment: _env, runInShell: Platform.isWindows);
    _login = p;
    await p.stdin.close();
    void onData(String chunk) {
      if (!mounted) return;
      setState(() {
        _loginOutput += chunk;
        _code ??= parseDeviceCode(_loginOutput);
      });
    }

    final a = p.stdout.transform(utf8.decoder).listen(onData).asFuture<void>();
    final b = p.stderr.transform(utf8.decoder).listen(onData).asFuture<void>();
    final code = await p.exitCode;
    await Future.wait([a, b]);
    _login = null;
    if (!mounted) return;
    if (code == 0 && !_ssh) {
      // HTTPS: git push도 gh 인증을 쓰게 한다.
      await Process.run(widget.runner.spawnTarget(GhCommands.authSetupGit.first), GhCommands.authSetupGit.sublist(1), environment: _env);
    }
    setState(() => _loggedIn = code == 0 || _loggedIn);
    widget.onChanged();
  }

  Future<void> _uploadKey() async {
    final key = _selectedKey;
    if (key == null) return;
    final host = Platform.localHostname;
    final command = GhCommands.sshKeyAdd(key, 'Branch Dock ($host)');
    final r = await Process.run(widget.runner.spawnTarget(command.first), command.sublist(1), environment: _env);
    if (!mounted) return;
    final out = '${r.stdout}${r.stderr}';
    setState(() => _keyUpload = r.exitCode == 0 || out.contains('already') ? 'ok' : out.trim());
  }

  Future<void> _checkSsh() async {
    setState(() => _checkingSsh = true);
    final r = await Process.run(widget.runner.spawnTarget(sshTestCommand.first), sshTestCommand.sublist(1), environment: _env);
    if (!mounted) return;
    setState(() {
      _checkingSsh = false;
      _sshOk = sshAuthenticated('${r.stdout}${r.stderr}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget step(int n, bool? ok, String title, String detail, List<Widget> body) => Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.md),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              width: 22,
              height: 22,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: ok == true ? toneColor(context, Tone.success) : theme.colorScheme.outline),
                color: ok == true ? toneColor(context, Tone.success).withValues(alpha: 0.15) : null,
              ),
              child: ok == true
                  ? Icon(Icons.check_rounded, size: 13, color: toneColor(context, Tone.success))
                  : Text('$n', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(title, style: theme.textTheme.titleSmall),
                if (detail.isNotEmpty) Text(detail, style: theme.textTheme.bodySmall),
                ...body,
              ]),
            ),
          ]),
        );

    final loginStep = step(
      _ssh ? 2 : 1,
      _loggedIn,
      l10n.bdLoginStepLogin,
      _loggedIn ? l10n.bdLoginLoggedIn : l10n.bdLoginStepLoginWhy,
      [
        if (!_loggedIn || _login != null) ...[
          const SizedBox(height: AppSpacing.sm),
          CommandPreview(commands: [GhCommands.authLogin(ssh: _ssh)]),
          const SizedBox(height: AppSpacing.sm),
          if (_login == null)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: _startLogin,
                icon: const Icon(Icons.login_rounded, size: 16),
                label: Text(l10n.bdLoginStart),
              ),
            )
          else ...[
            if (_code != null)
              Row(children: [
                SelectableText(_code!, style: AppFonts.mono.copyWith(fontSize: 22, fontWeight: FontWeight.w700)),
                CopyButton(text: _code!),
              ]),
            Text(l10n.bdLoginDeviceHowTo, style: theme.textTheme.bodySmall),
            const SizedBox(height: 4),
            Wrap(spacing: AppSpacing.sm, children: [
              OutlinedButton.icon(
                onPressed: () => launchUrl(Uri.parse(deviceLoginUrl)),
                icon: const Icon(Icons.open_in_new_rounded, size: 14),
                label: const Text(deviceLoginUrl),
              ),
              TextButton(onPressed: () => _login?.kill(), child: Text(l10n.commonCancel)),
            ]),
          ],
        ],
      ],
    );

    final keyCommand = 'ssh-keygen -t ed25519 -C "you@example.com"';
    final addKey = _selectedKey == null ? null : GhCommands.sshKeyAdd(_selectedKey!, 'Branch Dock');

    return ActionSheetBody(
      title: l10n.bdLoginTitle,
      commands: const [],
      confirmLabel: l10n.commonClose,
      onConfirm: () => Navigator.pop(context),
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: true, label: Text(l10n.bdLoginSsh)),
            ButtonSegment(value: false, label: Text(l10n.bdLoginHttps)),
          ],
          selected: {_ssh},
          onSelectionChanged: _login != null ? null : (s) => setState(() => _ssh = s.first),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (widget.preferSsh && _ssh)
          Row(children: [
            StatusPill(label: l10n.bdLoginSshRecommended, tone: Tone.primary),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: Text(l10n.bdLoginSshWhy, style: theme.textTheme.bodySmall)),
          ]),
        const SizedBox(height: AppSpacing.md),
        if (_ssh) ...[
          step(1, _keys.isNotEmpty, l10n.bdLoginStepKey, _keys.isEmpty ? l10n.bdLoginStepKeyMissing : l10n.bdLoginStepKeyFound, [
            if (_keys.isEmpty) ...[
              Row(children: [
                Expanded(child: SelectableText(keyCommand, style: AppFonts.mono.copyWith(fontSize: 12))),
                CopyButton(text: keyCommand),
              ]),
              TextButton(
                onPressed: () => setState(() {
                  _keys = findPublicKeys();
                  _selectedKey = _keys.firstOrNull;
                }),
                child: Text(l10n.bdEnvRecheck),
              ),
            ] else
              DropdownButton<String>(
                value: _selectedKey,
                isExpanded: true,
                items: [
                  for (final k in _keys)
                    DropdownMenuItem(value: k, child: Text(k.split('/').last, style: AppFonts.mono.copyWith(fontSize: 12))),
                ],
                onChanged: (v) => setState(() => _selectedKey = v),
              ),
          ]),
          loginStep,
          step(3, _keyUpload == 'ok', l10n.bdLoginStepUpload, l10n.bdLoginStepUploadWhy, [
            if (addKey != null) ...[
              const SizedBox(height: 4),
              CommandPreview(commands: [addKey]),
              const SizedBox(height: 4),
              if (_keyUpload != null && _keyUpload != 'ok') ...[
                Text(_keyUpload!, style: AppFonts.mono.copyWith(fontSize: 11, color: theme.colorScheme.error)),
                if (_keyUpload!.contains('admin:public_key')) ...[
                  Text(l10n.bdLoginNeedsKeyScope, style: theme.textTheme.bodySmall),
                  Row(children: [
                    Expanded(
                      child: SelectableText('gh auth refresh -h github.com -s admin:public_key',
                          style: AppFonts.mono.copyWith(fontSize: 12)),
                    ),
                    const CopyButton(text: 'gh auth refresh -h github.com -s admin:public_key'),
                  ]),
                ],
              ],
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: _loggedIn && _keyUpload != 'ok' ? _uploadKey : null,
                  child: Text(l10n.bdLoginUploadKey),
                ),
              ),
            ],
          ]),
          step(4, _sshOk, l10n.bdLoginStepTest, _sshOk == false ? l10n.bdLoginSshFailed : l10n.bdLoginStepTestWhy, [
            const SizedBox(height: 4),
            CommandPreview(commands: [sshTestCommand]),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: _checkingSsh ? null : _checkSsh,
                child: Text(_checkingSsh ? l10n.bdLoginChecking : l10n.bdLoginTest),
              ),
            ),
          ]),
          step(5, null, l10n.bdLoginStepProtocol, l10n.bdLoginStepProtocolWhy, [
            const SizedBox(height: 4),
            CommandPreview(commands: [GhCommands.setGitProtocolSsh]),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton(
                onPressed: () async {
                  final c = GhCommands.setGitProtocolSsh;
                  await Process.run(widget.runner.spawnTarget(c.first), c.sublist(1), environment: _env);
                  if (context.mounted) showDone(context, l10n.bdDoneProtocolSsh);
                },
                child: Text(l10n.bdLoginUseSshProtocol),
              ),
            ),
            const SizedBox(height: 4),
            Text(l10n.bdLoginAgentTip, style: theme.textTheme.bodySmall),
          ]),
        ] else
          loginStep,
      ],
    );
  }
}

/// GitHub에서 복제 (PLAN.md 3.1): 내 저장소 목록에서 고르고, 새 폴더를 만들 상위 폴더를 정한다.
/// 복제한 폴더의 경로를 돌려준다. [runner]를 직접 받는 까닭은 [showLoginSheet]와 같다.
Future<String?> showCloneSheet(
  BuildContext context, {
  required CommandRunner runner,
  Future<String?> Function()? pickFolder,
}) =>
    showActionSheet<String>(context, (context) => _CloneSheet(runner: runner, pickFolder: pickFolder));

class _CloneSheet extends StatefulWidget {
  const _CloneSheet({required this.runner, this.pickFolder});

  final CommandRunner runner;

  /// 폴더 고르기 창 (테스트에서 바꿔 끼운다).
  final Future<String?> Function()? pickFolder;

  @override
  State<_CloneSheet> createState() => _CloneSheetState();
}

class _CloneSheetState extends State<_CloneSheet> {
  /// 네트워크가 막혀 `gh`가 돌아오지 않아도 끝없이 돌지 않게 한다.
  static const _listTimeout = Duration(seconds: 30);

  /// null이면 불러오는 중 ([_listError]가 없을 때).
  List<RepoSummary>? _repos;
  String? _listError;
  RunHandle? _listing;
  final _filter = TextEditingController();
  RepoSummary? _chosen;
  String? _parent;
  bool _cloning = false;
  String? _cloneError;

  @override
  void initState() {
    super.initState();
    _filter.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _listing?.cancel();
    _filter.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final handle = _listing = RunHandle();
    final timer = Timer(_listTimeout, handle.cancel);
    final CommandResult r;
    try {
      r = await widget.runner.run(GhCommands.repoList(), quiet: true, handle: handle);
    } finally {
      timer.cancel();
      _listing = null;
    }
    if (!mounted) return;
    setState(() {
      if (r.ok) {
        _repos = RepoSummary.parseList(r.stdout);
      } else {
        _listError = r.combined.trim();
      }
    });
  }

  void _retry() {
    setState(() => _listError = null);
    _load();
  }

  Future<void> _pickParent() async {
    final l10n = AppLocalizations.of(context);
    final pick = widget.pickFolder ??
        () => getDirectoryPath(initialDirectory: _parent, confirmButtonText: l10n.bdClonePickConfirm, canCreateDirectories: true);
    final dir = await pick();
    if (dir != null && mounted) setState(() => _parent = dir);
  }

  Future<void> _clone(List<String> command, String target) async {
    setState(() {
      _cloning = true;
      _cloneError = null;
    });
    final r = await widget.runner.run(command, workingDirectory: _parent!);
    if (!mounted) return;
    if (r.ok) {
      Navigator.pop(context, target);
      return;
    }
    // 스낵바는 시트 뒤에 가려지므로 시트 안에 보인다.
    setState(() {
      _cloning = false;
      _cloneError = r.combined.trim();
    });
  }

  Widget _repoList(AppLocalizations l10n, ThemeData theme) {
    if (_listError case final error?) {
      return Center(
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(l10n.bdCloneListFailed, style: theme.textTheme.titleSmall),
            if (error.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.xs),
              SelectableText(error, style: AppFonts.mono.copyWith(fontSize: 11, color: theme.colorScheme.error)),
            ],
            TextButton(onPressed: _retry, child: Text(l10n.bdCloneReload)),
          ]),
        ),
      );
    }
    final all = _repos;
    if (all == null) return const Center(child: CircularProgressIndicator());
    final q = _filter.text.trim().toLowerCase();
    final repos = all.where((r) => q.isEmpty || r.nameWithOwner.toLowerCase().contains(q)).toList();
    if (repos.isEmpty) return Center(child: Text(l10n.bdCloneEmpty, style: theme.textTheme.bodySmall));
    return ListView(children: [
      for (final r in repos)
        ListTile(
          dense: true,
          selected: _chosen?.nameWithOwner == r.nameWithOwner,
          leading: Icon(r.private ? Icons.lock_outline_rounded : Icons.public_rounded, size: 16),
          title: Text(r.nameWithOwner, style: AppFonts.userContent),
          subtitle: r.description.isEmpty ? null : Text(r.description, maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: _cloning ? null : () => setState(() => _chosen = r),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sep = Platform.pathSeparator;
    final parent = _parent;
    // 드라이브 루트(`C:\`)나 `/`를 고르면 구분자가 이미 붙어 있다.
    final prefix = parent == null || parent.endsWith(sep) ? parent : '$parent$sep';
    final target = _chosen == null || prefix == null ? null : '$prefix${_chosen!.name}';
    final exists = !_cloning && target != null && FileSystemEntity.typeSync(target) != FileSystemEntityType.notFound;
    final command = GhCommands.repoClone(
      _chosen?.nameWithOwner ?? 'owner/repo',
      target ?? '${prefix ?? '<folder>$sep'}${_chosen?.name ?? 'repo'}',
    );
    final userSmall = theme.textTheme.bodySmall?.merge(AppFonts.userContent);

    return ActionSheetBody(
      title: l10n.bdCloneTitle,
      commands: [command],
      confirmLabel: _cloning ? l10n.bdCloneRunning : l10n.bdCloneConfirm,
      onConfirm: target == null || exists || _cloning ? null : () => _clone(command, target),
      children: [
        TextField(
          controller: _filter,
          decoration: InputDecoration(isDense: true, prefixIcon: const Icon(Icons.search_rounded, size: 18), hintText: l10n.bdCloneSearch),
        ),
        const SizedBox(height: AppSpacing.sm),
        SizedBox(height: 220, child: _repoList(l10n, theme)),
        const SizedBox(height: AppSpacing.md),
        Text(l10n.bdCloneParentLabel, style: theme.textTheme.labelMedium),
        Row(children: [
          Expanded(
            child: Text(parent ?? l10n.bdCloneNoFolder, maxLines: 1, overflow: TextOverflow.ellipsis, style: userSmall),
          ),
          TextButton(onPressed: _cloning ? null : _pickParent, child: Text(l10n.bdCloneChooseFolder)),
        ]),
        if (exists)
          Text(l10n.bdCloneExists(target), style: TextStyle(color: theme.colorScheme.error))
        else if (target != null)
          Text(l10n.bdCloneTarget(target), style: userSmall)
        else
          Text(l10n.bdCloneParentHint, style: theme.textTheme.bodySmall),
        if (_cloneError case final error?) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(l10n.bdCloneFailed, style: theme.textTheme.titleSmall),
          SelectableText(error, style: AppFonts.mono.copyWith(fontSize: 11, color: theme.colorScheme.error)),
        ],
      ],
    );
  }
}
