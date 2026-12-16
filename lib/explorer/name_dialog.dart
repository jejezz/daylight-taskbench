// 이름 하나를 묻는 대화상자 — 새 파일·새 폴더·이름 바꾸기·"새 파일 저장"이 함께 쓴다.
// 입력이 맞는지는 [NameDialog.submit]이 가린다: 오류 문구를 돌려주면 대화상자에 보이고, 성공하면 값을 닫으며 돌려준다.

import 'dart:io';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../l10n/app_localizations.dart';
import 'new_file.dart';

/// [NameDialog.submit] 의 결과: 오류 문구가 있으면 그것을 보이고, 없으면 [value]로 닫는다.
class NameSubmit {
  const NameSubmit.error(String this.error) : value = null;
  const NameSubmit.done(String this.value) : error = null;

  final String? error;
  final String? value;
}

class NameDialog extends StatefulWidget {
  const NameDialog({
    super.key,
    required this.title,
    required this.confirmLabel,
    required this.submit,
    this.hint,
    this.note,
    this.initial = '',
    this.selectUpTo,
  });

  final String title;
  final String confirmLabel;
  final String? hint;

  /// 입력칸 위의 작은 설명 (예: 만들 위치).
  final String? note;
  final String initial;

  /// 처음에 이름의 이 글자 위치까지만 선택해 둔다 (이름 바꾸기에서 확장자를 빼고 고르게).
  final int? selectUpTo;
  final Future<NameSubmit> Function(String input) submit;

  @override
  State<NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<NameDialog> {
  late final TextEditingController _name = TextEditingController(text: widget.initial)
    ..selection = TextSelection(
      baseOffset: 0,
      extentOffset: (widget.selectUpTo ?? widget.initial.length).clamp(0, widget.initial.length),
    );
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await widget.submit(_name.text);
    if (!mounted) return;
    final value = r.value;
    if (value != null) {
      Navigator.pop(context, value);
    } else {
      setState(() {
        _busy = false;
        _error = r.error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.note != null) ...[
              Text(
                widget.note!,
                style: Theme.of(context).textTheme.bodySmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(
                isDense: true,
                hintText: widget.hint,
                errorText: _error,
                errorMaxLines: 3,
              ),
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
              onSubmitted: (_) => _go(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.commonCancel)),
        FilledButton(onPressed: _busy ? null : _go, child: Text(widget.confirmLabel)),
      ],
    );
  }
}

/// 새 파일을 만들 이름을 묻고, 파일을 만들고, 그 경로를 돌려준다 (취소하면 null).
/// [title]·[confirmLabel]·[hint]로 "새 파일 만들기"와 "새 파일 저장"이 문구만 다르게 같은 흐름을 쓴다.
Future<String?> askNewFilePath(
  BuildContext context, {
  required String rootDir,
  required String baseDir,
  required String title,
  required String confirmLabel,
  required String hint,
}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<String>(
    context: context,
    builder: (_) => NameDialog(
      title: title,
      confirmLabel: confirmLabel,
      hint: hint,
      note: l10n.explorerNewFileBase(baseDir),
      submit: (input) async {
        final o = await createNewFile(rootDir: rootDir, baseDir: baseDir, input: input);
        return switch (o.result) {
          NewFileResult.created => NameSubmit.done(o.path!),
          NewFileResult.exists => NameSubmit.error(l10n.explorerNewFileExists),
          NewFileResult.invalid => NameSubmit.error(l10n.explorerNewFileInvalid),
          NewFileResult.failed => NameSubmit.error(l10n.explorerNewFileFailed(o.error ?? '')),
        };
      },
    ),
  );
}

/// 제목 없는 탭을 처음 저장할 때 파일 경로를 정한다. 저장소가 열려 있으면 이름을 묻고(고른 폴더 안에) 파일을 만들고,
/// 저장소가 없으면 운영체제의 저장 대화상자를 쓴다. 취소하면 null.
Future<String?> pickSavePathFor(
  BuildContext context, {
  required String? rootDir,
  required String? baseDir,
}) async {
  final l10n = AppLocalizations.of(context);
  if (rootDir == null) {
    final loc = await getSaveLocation();
    final path = loc?.path;
    if (path == null) return null;
    try {
      await File(path).create(recursive: true);
    } on FileSystemException {
      return null;
    }
    return path;
  }
  return askNewFilePath(
    context,
    rootDir: rootDir,
    baseDir: baseDir ?? p.normalize(rootDir),
    title: l10n.explorerSaveAsTitle,
    confirmLabel: l10n.commonSave,
    hint: l10n.explorerSaveAsHint,
  );
}
