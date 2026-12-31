// 원격 PC 의 상태와 할 일: 확인 → 켜기 → 켜질 때까지 기다리기 → 접속.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'pc_probe.dart';
import 'remote_launcher.dart';
import 'remote_pc_settings.dart';
import 'wake_on_lan.dart';

enum PcStatus { unknown, checking, on, noAnswer, waking }

/// 화면에 한 줄로 알릴 결과.
enum PcNotice { wakeSent, wakeFailed, wakeTimeout, appMissing }

class RemotePcController extends ChangeNotifier {
  RemotePcController(
    this.store, {
    this._wake = _sendWake,
    this._answering = isPcAnswering,
    this._probe = probePort,
    this._launch = launchRemoteApp,
    this.pollEvery = const Duration(seconds: 3),
    this.wakeLimit = const Duration(minutes: 3),
  }) : _settings = store.load();

  static Future<void> _sendWake(String mac, String host) => sendWakeOnLan(mac, host: host);

  final RemotePcStore store;
  final Future<void> Function(String mac, String host) _wake;
  final Future<bool> Function(String host) _answering;
  final Future<bool?> Function(String host, int port) _probe;
  final Future<bool> Function(RemoteApp app, String host) _launch;
  final Duration pollEvery;
  final Duration wakeLimit;

  RemotePcSettings _settings;
  RemotePcSettings get settings => _settings;

  PcStatus _status = PcStatus.unknown;
  PcStatus get status => _status;

  PcNotice? _notice;
  PcNotice? get notice => _notice;

  /// [PcNotice.appMissing]일 때 그 앱, [PcNotice.wakeFailed]일 때 이유.
  String noticeDetail = '';

  /// 새 일이 시작되면 하나 늘어, 앞서 기다리던 일이 스스로 멈춘다.
  int _job = 0;
  bool _disposed = false;

  bool get canWake => _settings.mac.isNotEmpty && _status != PcStatus.waking;

  Future<void> save(RemotePcSettings value) async {
    final hostChanged = value.host != _settings.host;
    _settings = value;
    if (hostChanged) {
      _job++;
      _status = PcStatus.unknown;
    }
    notifyListeners();
    await store.save(value);
    if (hostChanged) await check();
  }

  /// 지금 답하는지 한 번 본다. 켜지기를 기다리는 중이면 그쪽이 계속 본다.
  Future<void> check() async {
    if (_settings.host.isEmpty || _status == PcStatus.waking) return;
    final job = ++_job;
    _set(PcStatus.checking);
    final on = await _answering(_settings.host);
    if (_stale(job)) return;
    _set(on ? PcStatus.on : PcStatus.noAnswer);
  }

  /// 매직 패킷을 보내고, PC 주소를 알면 답할 때까지 기다린다. [RemotePcSettings.connectWhenOn]이면 이어서 접속한다.
  Future<void> wake() async {
    if (!canWake) return;
    final job = ++_job;
    final s = _settings;
    _notice = null;
    _set(PcStatus.waking);
    try {
      await _wake(s.mac, s.host);
    } on SocketException catch (e) {
      if (_stale(job)) return;
      noticeDetail = e.osError?.message ?? e.message;
      _notice = PcNotice.wakeFailed;
      _set(PcStatus.noAnswer);
      return;
    }
    if (_stale(job)) return;
    _notice = PcNotice.wakeSent;
    if (s.host.isEmpty) {
      _set(PcStatus.unknown);
      return;
    }
    notifyListeners();
    final waited = Stopwatch()..start();
    final on = await _until(job, waited, () => _answering(s.host));
    if (_stale(job)) return;
    if (!on) {
      _notice = PcNotice.wakeTimeout;
      _set(PcStatus.noAnswer);
      return;
    }
    // 사용자가 기다리는 동안 끌 수 있으므로 지금 값을 본다.
    if (_settings.connectWhenOn) {
      // Windows 가 답하기 시작해도 스트리밍 서버는 조금 뒤에 뜬다.
      if (s.app == RemoteApp.moonlight) {
        await _until(job, waited, () async => await _probe(s.host, streamHostPort) == true);
        if (_stale(job)) return;
      }
      _notice = null;
      _set(PcStatus.on);
      if (_settings.connectWhenOn) await connect(s.app);
      return;
    }
    _notice = null;
    _set(PcStatus.on);
  }

  void stopWaiting() {
    if (_status != PcStatus.waking) return;
    _job++;
    _notice = null;
    _set(PcStatus.unknown);
  }

  Future<void> connect(RemoteApp app) async {
    final opened = await _launch(app, _settings.host);
    if (_disposed) return;
    if (!opened) {
      noticeDetail = app.label;
      _notice = PcNotice.appMissing;
    } else if (_notice == PcNotice.appMissing) {
      _notice = null;
    }
    notifyListeners();
  }

  void clearNotice() {
    _notice = null;
    notifyListeners();
  }

  /// 집 안 주소의 공유기가 답하는가 (답하면 집 안 주소로 연다).
  Future<bool> routerIsLocal() async {
    final uri = parseWebAddress(_settings.routerLan);
    return uri != null && await _probe(uri.host, uri.port) != null;
  }

  Future<bool> _until(int job, Stopwatch waited, Future<bool> Function() test) async {
    while (!_stale(job)) {
      if (await test()) return true;
      if (waited.elapsed >= wakeLimit) return false;
      await Future<void>.delayed(pollEvery);
    }
    return false;
  }

  bool _stale(int job) => _disposed || job != _job;

  void _set(PcStatus value) {
    _status = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
