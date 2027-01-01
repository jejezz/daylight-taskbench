// "이 커밋을 실행해 봤다"의 기록 (docs/RELEASE_WIZARD.md §3, 4단계).
// 실행이 시작될 때의 커밋을 잡아 두고, 사용자가 [확인함]을 눌러야 남긴다. 이 컴퓨터에만 둔다.

import 'package:flutter/foundation.dart';

import '../../../core/build_record.dart';
import '../../../core/run_session.dart';
import '../../../docks/branch/repo/repo_controller.dart';
import '../../../docks/dock_module.dart';
import '../../../workspace/workspace.dart';

/// 실행했지만 아직 확인하지 않은 것.
class PendingRun {
  const PendingRun({required this.dockId, required this.folder, required this.record});

  final String dockId;

  /// 프로젝트 폴더.
  final String folder;
  final BuildRecord record;
}

class MakeRecords extends ChangeNotifier {
  MakeRecords(this._ws, this._docks) {
    _ws.addListener(_onWorkspace);
    for (final d in _docks) {
      void listener() => _onDock(d);
      _listeners[d] = listener;
      d.addListener(listener);
    }
    _root = _ws.root;
  }

  /// `make_tried:<저장소>|<저장소 안의 프로젝트>|<실행기>`
  static const triedKey = 'make_tried';

  final Workspace _ws;
  final List<DockModule> _docks;
  final _listeners = <DockModule, VoidCallback>{};
  final _seen = <String, LocalRun?>{};

  /// 실행기마다 마지막으로 끝까지 빌드한 커밋. 빌드 없이 실행만 하면 이것을 실행한 것이다.
  final _built = <String, (String folder, Future<(String, bool)?> head)>{};

  /// 지금 빌드하는 커밋 (시작할 때 읽는다).
  final _building = <LocalRun, Future<(String, bool)?>>{};
  String? _root;
  bool _disposed = false;

  PendingRun? _pending;
  PendingRun? get pending => _pending;

  /// [d]의 지금 프로젝트에서 확인을 기다리는 실행.
  PendingRun? pendingFor(DockModule? d) {
    final p = _pending;
    return p != null && d != null && p.dockId == d.id && p.folder == d.projectPath(_ws) ? p : null;
  }

  /// 커밋한 것과 다른가: 새로 만든 파일은 베타 버전과 같이 빼고 본다.
  static Future<(String, bool)?> _head(RepoController repo) async {
    final head = await repo.read(const ['git', 'rev-parse', 'HEAD']);
    final status = await repo.read(const ['git', 'status', '--porcelain', '--untracked-files=no']);
    if (!head.ok || !status.ok) return null;
    return (head.stdout.trim(), status.stdout.trim().isNotEmpty);
  }

  void _onWorkspace() {
    if (_ws.root == _root) return;
    _root = _ws.root;
    _built.clear();
    _building.clear();
    _pending = null;
    notifyListeners();
  }

  void _onDock(DockModule d) {
    final run = d.localRun(_ws);
    if (identical(run, _seen[d.id])) return;
    final before = _seen[d.id];
    _seen[d.id] = run;
    final repo = _ws.repo;
    if (run == null || repo == null) return;
    _building.remove(before);
    final head = run.builds ? _building[run] = _head(repo) : null;
    if (_pending?.dockId == d.id) {
      _pending = null;
      notifyListeners();
    }
    final built = _built[d.id];
    final ran = head ?? (built != null && built.$1 == run.folder ? built.$2 : null);
    if (run.launches && ran != null) _wait(d, run, ran);
  }

  Future<void> _wait(DockModule d, LocalRun run, Future<(String, bool)?> built) async {
    final root = _root, at = DateTime.now();
    final head = await built;
    // 그 사이 저장소를 바꿨거나 다시 시작했다. 금방 실패한 것은 [ended]가 지운다.
    if (_disposed || head == null || root != _root || identical(_failed, run)) return;
    final now = _seen[d.id];
    if (now != null && !identical(now, run)) return;
    _pending = PendingRun(
      dockId: d.id,
      folder: run.folder,
      record: BuildRecord(commit: head.$1, dirty: head.$2, label: run.target, at: at),
    );
    notifyListeners();
  }

  LocalRun? _failed;

  /// 실행기 칸의 일이 끝났다 (셸이 알린다. 사용자가 멈춘 것은 오지 않는다). 실패한 실행은 확인할 것이 없다.
  void ended(String dockId, RunEnd end) {
    final run = end.run;
    if (run == null) return;
    final head = _building.remove(run);
    if (end.ok) {
      if (head != null) _built[dockId] = (run.folder, head);
      return;
    }
    if (head != null) _built.remove(dockId);
    _failed = run;
    if (_pending?.dockId == dockId) {
      _pending = null;
      notifyListeners();
    }
  }

  /// worktree 끼리는 같은 저장소다: `…/.git/worktrees/x` → `…/.git`.
  static String repoKey(String gitDir) =>
      gitDir.replaceAll(r'\', '/').replaceFirst(RegExp(r'/worktrees/[^/]+/?$'), '').replaceFirst(RegExp(r'/$'), '');

  String? _keyFor(String dockId, String folder) {
    final repo = _ws.repo;
    if (repo == null) return null;
    final root = repo.root.replaceAll(r'\', '/'), path = folder.replaceAll(r'\', '/');
    final inside = path.startsWith(root) ? path.substring(root.length) : path;
    return '$triedKey:${repoKey(repo.gitDir)}|$inside|$dockId';
  }

  BuildRecord? tried(DockModule? d) {
    final folder = d?.projectPath(_ws);
    final key = d == null || folder == null ? null : _keyFor(d.id, folder);
    return key == null ? null : BuildRecord.decode(_ws.prefs.getString(key));
  }

  /// [확인함].
  Future<void> confirm() async {
    final p = _pending, repo = _ws.repo;
    final key = p == null ? null : _keyFor(p.dockId, p.folder);
    if (p == null || key == null || repo == null) return;
    var dirty = p.record.dirty;
    // 아직 도는 앱은 hot reload 로 고친 것까지 보인 것이다.
    if (!dirty && _seen[p.dockId] != null) {
      final now = await _head(repo);
      dirty = now == null || now.$1 != p.record.commit || now.$2;
    }
    if (_disposed || _pending != p) return;
    final old = BuildRecord.decode(_ws.prefs.getString(key));
    // 그 커밋 그대로 확인한 기록을, 변경을 담아 실행한 것으로 덮지 않는다.
    if (!(dirty && old != null && !old.dirty && old.commit == p.record.commit)) {
      final r = p.record;
      await _ws.prefs.setString(
        key,
        BuildRecord(commit: r.commit, label: r.label, at: DateTime.now(), dirty: dirty).encode(),
      );
    }
    if (_disposed) return;
    _pending = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ws.removeListener(_onWorkspace);
    for (final e in _listeners.entries) {
      e.key.removeListener(e.value);
    }
    super.dispose();
  }
}
