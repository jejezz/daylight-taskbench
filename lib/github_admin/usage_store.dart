// 조회 결과와 진행 상태 (docs/GITHUB_USAGE.md §4). 메모리에만 두고 앱을 끄면 버린다.

import 'package:flutter/foundation.dart';

import 'usage_api.dart';
import 'usage_models.dart';

class UsageStore extends ChangeNotifier {
  UsageStore(this.api);

  /// 동시에 읽는 저장소 수.
  static const concurrency = 4;

  final UsageApi api;

  List<RepoUsage> _rows = const [];
  bool _loading = false;
  bool _cancelled = false;
  bool _disposed = false;
  int _done = 0;
  String? _listError;
  DateTime? _updatedAt;
  bool _rateLimited = false;
  DateTime? _rateLimitReset;

  List<RepoUsage> get rows => _rows;
  bool get loading => _loading;

  /// 크기를 다 읽은 저장소 수.
  int get done => _done;

  /// 저장소 목록 자체를 읽지 못한 이유.
  String? get listError => _listError;
  DateTime? get updatedAt => _updatedAt;
  bool get rateLimited => _rateLimited;
  DateTime? get rateLimitReset => _rateLimitReset;

  int get billedBytes => _rows.fold(0, (a, r) => a + r.billedBytes);
  int get freeBytes => _rows.fold(0, (a, r) => a + r.freeBytes);

  /// 읽지 못한 값이 있어 합계에서 일부가 빠진 저장소 수.
  int get incomplete => _rows.where((r) => !(r.sizes?.complete ?? false)).length;

  /// 남은 조회를 멈춘다. 이미 시작한 호출은 끝난다.
  void cancel() => _cancelled = true;

  Future<void> refresh() async {
    if (_loading) return;
    _loading = true;
    _cancelled = false;
    _done = 0;
    _listError = null;
    _rateLimited = false;
    _rateLimitReset = null;
    _notify();
    try {
      final repos = await api.repos();
      _rows = [for (final r in repos) RepoUsage(r)];
      _notify();
      var next = 0;
      Future<void> worker() async {
        while (!_cancelled && !_disposed && next < repos.length) {
          final i = next++;
          final sizes = await _load(repos[i].fullName);
          _rows = [..._rows]..[i] = RepoUsage(repos[i], sizes);
          _done++;
          _notify();
        }
      }

      await Future.wait([for (var i = 0; i < concurrency; i++) worker()]);
      _updatedAt = DateTime.now();
    } on GhApiException catch (e) {
      _listError = e.message;
      if (e.rateLimited) await _onRateLimit();
    } finally {
      _loading = false;
      _notify();
    }
  }

  Future<RepoSizes> _load(String repo) async {
    String? error;
    Future<int?> read(Future<int> Function(String) call) async {
      if (_rateLimited) return null;
      try {
        return await call(repo);
      } on GhApiException catch (e) {
        error ??= e.message;
        if (e.rateLimited) await _onRateLimit();
      } on Object catch (e) {
        error ??= '$e';
      }
      return null;
    }

    final artifacts = await read(api.artifactBytes);
    final assets = await read(api.assetBytes);
    final cache = await read(api.cacheBytes);
    return RepoSizes(artifacts: artifacts, assets: assets, cache: cache, error: error);
  }

  Future<void> _onRateLimit() async {
    if (_rateLimited) return;
    _rateLimited = true;
    _cancelled = true;
    _rateLimitReset = await api.rateLimitReset();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
