// 원격 PC 의 상태와 할 일: 확인 → 켜기 → 켜질 때까지 기다리기 → 접속.

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../core/check_status.dart';
import 'lan_scan.dart';
import 'moonlight_pairing.dart';
import 'pc_checkup.dart';
import 'pc_probe.dart';
import 'pin_pairing.dart';
import 'remote_launcher.dart';
import 'remote_pc_settings.dart';
import 'remote_pc_store.dart';
import 'this_pc.dart';
import 'wake_on_lan.dart';

enum PcStatus { unknown, checking, on, noAnswer, waking }

/// 화면에 한 줄로 알릴 결과.
enum PcNotice { wakeSent, wakeFailed, wakeTimeout, appMissing, notPaired, paired, pairFailed, moonlightOpen, alreadyOpen, saveFailed }

class RemotePcController extends ChangeNotifier {
  RemotePcController(
    this.store, {
    this._wake = _sendWake,
    this._answering = isPcAnswering,
    this._probe = probePort,
    this._launch = launchRemoteApp,
    this._installed = isRemoteAppInstalled,
    this._addresses = localIPv4,
    this._paired = isMoonlightPaired,
    this._startPair = launchPairing,
    this._moonlightRunning = isMoonlightRunning,
    this._readThisPc = readThisPc,
    Future<LanScan> Function()? findPcs,
    this.pollEvery = const Duration(seconds: 3),
    this.wakeLimit = const Duration(minutes: 3),
    this.pairLimit = const Duration(minutes: 5),
  }) : _settings = store.load() ?? const RemotePcSettings(),
       findPcs = findPcs ?? (Platform.isMacOS || Platform.isWindows ? scanHomeNetwork : null);

  static Future<void> _sendWake(String mac, String host) => sendWakeOnLan(mac, host: host);

  final RemotePcStore store;
  final Future<void> Function(String mac, String host) _wake;
  final Future<bool> Function(String host) _answering;
  final Future<bool?> Function(String host, int port) _probe;
  final Future<bool> Function(RemoteApp app, String host) _launch;
  final Future<bool> Function(RemoteApp app) _installed;
  final Future<List<String>> Function() _addresses;
  final Future<bool?> Function(String host) _paired;
  final Future<bool> Function(String host, String pin) _startPair;
  final Future<bool> Function() _moonlightRunning;
  final Future<ThisPc?> Function(RemotePcSettings settings) _readThisPc;

  /// 집 네트워크에서 PC 를 찾는다. 이 OS 에서 못 하면 null.
  final Future<LanScan> Function()? findPcs;
  final Duration pollEvery;
  final Duration wakeLimit;
  final Duration pairLimit;

  RemotePcSettings _settings;
  RemotePcSettings get settings => _settings;

  PcStatus _status = PcStatus.unknown;
  PcStatus get status => _status;

  PcNotice? _notice;
  PcNotice? get notice => _notice;

  /// [PcNotice.appMissing]일 때 그 앱, [PcNotice.wakeFailed]일 때 이유.
  String noticeDetail = '';

  /// 마지막 준비 점검. 아직 안 했으면 비어 있다.
  List<PcCheck> _checks = const [];
  List<PcCheck> get checks => _checks;

  /// 꼭 해야 하는데 빠진 것의 수.
  int get missing => _checks.where((c) => c.status == CheckStatus.fail).length;

  /// 이 컴퓨터가 Windows 일 때 읽은 주소와 켜기 설정.
  ThisPc? _thisPc;
  ThisPc? get thisPc => _thisPc;

  /// 등록한 PC 가 이 컴퓨터인가.
  bool get isThisPc => _thisPc?.isRegisteredAs(_settings) ?? false;

  /// 이 컴퓨터를 원격 PC 로 등록할 수 있는가 (비어 있는 칸이 있을 때).
  bool get canRegisterThisPc =>
      _thisPc != null && (_settings.host.isEmpty && _settings.mac.isEmpty || isThisPc && (_settings.host.isEmpty || _settings.mac.isEmpty));

  Future<void> registerThisPc() async {
    final me = _thisPc;
    if (me == null || !canRegisterThisPc) return;
    await save(_settings.copyWith(host: _settings.host.isEmpty ? me.ip : null, mac: me.mac));
  }

  /// [me]가 원격 화면을 보내고 있으면 이 컴퓨터가 원격 PC 이므로, 묻지 않고 비어 있는 칸을 채워도 된다.
  /// 외부 주소만 적었거나 다른 PC 를 등록했으면 접속하는 컴퓨터일 수 있어 그대로 둔다.
  Future<bool> _isUnregisteredHost(ThisPc me, RemotePcSettings s) async {
    if (me.ip.isEmpty || _status == PcStatus.waking) return false;
    final blank = s.host.isEmpty && s.mac.isEmpty && s.wanHost.isEmpty;
    final partial = me.isRegisteredAs(s) && (s.host.isEmpty || s.mac.isEmpty);
    return (blank || partial) && await _probe(me.ip, streamHostPort) == true;
  }

  int _checkup = 0;
  bool _checkingUp = false;
  bool get checkingUp => _checkingUp;

  /// 새 일이 시작되면 하나 늘어, 앞서 기다리던 일이 스스로 멈춘다.
  int _job = 0;
  bool _disposed = false;

  /// 외부 주소로 닿았는가. PC 의 관리 화면은 밖에 열지 않으므로 페어링과 PC 화면은 쓸 수 없다.
  bool _away = false;
  bool get away => _away;

  /// 지금 접속할 주소.
  String get address => _away ? _settings.wanHost : _settings.host;

  /// PC 가 답하면 그 주소가 외부 주소인지, 답이 없으면 null.
  Future<bool?> _reach(RemotePcSettings s) async {
    final home = s.host.isNotEmpty && await _answering(s.host);
    if (s.wanHost.isEmpty) return home ? false : null;
    // 밖의 네트워크에 같은 주소의 다른 기기가 있을 수 있어, Vibepollo 까지 답해야 집 안의 PC 로 본다.
    if (home && await _probe(s.host, streamHostPort) == true) return false;
    if (await _probe(s.wanHost, streamHostPort) == true) return true;
    return home ? false : null;
  }

  bool get canWake => _settings.mac.isNotEmpty && _status != PcStatus.waking;

  /// 마지막으로 파일과 맞춘 값. 저장에 실패하면 [_settings]만 앞서간다.
  late RemotePcSettings _synced = _settings;

  Future<void> save(RemotePcSettings value) async {
    try {
      value = _synced = store.save(value, was: _synced);
      if (_notice == PcNotice.saveFailed) _notice = null;
    } on FileSystemException catch (e) {
      noticeDetail = e.osError?.message ?? e.message;
      _notice = PcNotice.saveFailed;
    }
    final hostChanged = value.host != _settings.host || value.wanHost != _settings.wanHost;
    _settings = value;
    if (hostChanged) {
      _job++;
      _status = PcStatus.unknown;
      _away = false;
    }
    notifyListeners();
    await (hostChanged ? check() : checkup());
  }

  /// 지금 답하는지 한 번 본다. 켜지기를 기다리는 중이면 그쪽이 계속 본다.
  Future<void> check() async {
    // 다른 창에서 바꾼 값을 가져온다.
    if (identical(_settings, _synced) && _status != PcStatus.waking) _settings = _synced = store.load() ?? _settings;
    final s = _settings;
    if (s.host.isEmpty && s.wanHost.isEmpty || _status == PcStatus.waking) return checkup();
    final job = ++_job;
    _set(PcStatus.checking);
    final reached = await _reach(s);
    if (_stale(job)) return;
    _away = reached == true;
    _set(reached != null ? PcStatus.on : PcStatus.noAnswer);
    await checkup();
  }

  /// 양쪽 컴퓨터에 필요한 것이 갖춰졌는지 본다. PC 가 켜졌는지는 [status]를 쓴다.
  Future<void> checkup() async {
    final run = ++_checkup;
    final s = _settings;
    final on = _status == PcStatus.on;
    _checkingUp = true;
    notifyListeners();
    final (streamOpen, router, addresses, installed, paired, thisPc) = await (
      on ? _probe(address, streamHostPort) : Future<bool?>.value(),
      routerIsLocal(),
      _addresses(),
      Future.wait([for (final a in RemoteApp.values) _installed(a)]),
      _paired(s.host),
      _readThisPc(s),
    ).wait;
    if (_disposed || run != _checkup) return;
    _thisPc = thisPc;
    if (thisPc != null && await _isUnregisteredHost(thisPc, s)) {
      if (_disposed || run != _checkup) return;
      // 저장하면 채운 주소로 다시 점검한다.
      if (identical(s, _settings)) return registerThisPc();
    }
    if (_disposed || run != _checkup) return;
    _checkingUp = false;
    _checks = evaluatePc(
      s,
      PcFacts(
        answering: on,
        away: _away,
        streamPortOpen: streamOpen == true,
        routerAnswers: router,
        sameNetwork: looksSameNetwork(s.host, addresses),
        routerNearby: looksSameNetwork(parseWebAddress(s.routerLan)?.host ?? '', addresses) == true,
        installed: {for (final (i, a) in RemoteApp.values.indexed) if (installed[i]) a},
        paired: paired,
        self: thisPc != null && thisPc.isRegisteredAs(s) ? thisPc : null,
      ),
      isMac: Platform.isMacOS,
    );
    notifyListeners();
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
    if (s.host.isEmpty && s.wanHost.isEmpty) {
      _set(PcStatus.unknown);
      return;
    }
    notifyListeners();
    final waited = Stopwatch()..start();
    bool? reached;
    final on = await _until(job, waited, () async => (reached = await _reach(s)) != null);
    if (_stale(job)) return;
    _away = reached == true;
    if (!on) {
      _notice = PcNotice.wakeTimeout;
      _set(PcStatus.noAnswer);
      return;
    }
    // 사용자가 기다리는 동안 끌 수 있으므로 지금 값을 본다.
    if (_settings.connectWhenOn) {
      // Windows 가 답하기 시작해도 스트리밍 서버는 조금 뒤에 뜬다.
      if (s.app == RemoteApp.moonlight) {
        await _until(job, waited, () async => await _probe(address, streamHostPort) == true);
        if (_stale(job)) return;
      }
      _notice = null;
      _set(PcStatus.on);
      if (_settings.connectWhenOn) await connect(s.app);
      if (!_disposed) await checkup();
      return;
    }
    _notice = null;
    _set(PcStatus.on);
    await checkup();
  }

  void stopWaiting() {
    if (_status != PcStatus.waking) return;
    _job++;
    _notice = null;
    _set(PcStatus.unknown);
  }

  bool _connecting = false;

  Future<void> connect(RemoteApp app) async {
    // 빠르게 두 번 누르면 둘 다 "떠 있지 않다"고 보고 하나씩 띄운다.
    if (_connecting) return;
    _connecting = true;
    try {
      await _connect(app);
    } finally {
      _connecting = false;
    }
  }

  Future<void> _connect(RemoteApp app) async {
    // 페어링 전에는 붙을 수 없다. Moonlight 가 떠 있으면 페어링을 시작하지 못하므로 열지도 않는다.
    if (app == RemoteApp.moonlight && await _paired(_settings.host) == false) {
      if (_disposed) return;
      _notice = PcNotice.notPaired;
      notifyListeners();
      return;
    }
    // Moonlight 가 둘이면 같은 PC 에 두 번 붙어 화면이 엉킨다. 떠 있으면 그 창을 쓴다.
    final open = app == RemoteApp.moonlight && await _moonlightRunning();
    if (_disposed) return;
    final opened = await _launch(app, open ? '' : address);
    if (_disposed) return;
    if (!opened) {
      noticeDetail = app.label;
      _notice = PcNotice.appMissing;
    } else if (open) {
      _notice = PcNotice.alreadyOpen;
    } else if (const {PcNotice.appMissing, PcNotice.notPaired, PcNotice.paired, PcNotice.alreadyOpen}.contains(_notice)) {
      _notice = null;
    }
    notifyListeners();
  }

  /// 접속하지 않고 앱만 연다.
  Future<void> openApp(RemoteApp app) => _launch(app, '');

  /// 페어링하는 동안의 PIN. 하고 있지 않으면 null.
  String? _pairingPin;
  String? get pairingPin => _pairingPin;

  /// 같은 PIN 을 Moonlight 에 넘기고, 사용자가 Vibepollo 에서 보내 페어링이 끝날 때까지 지켜본다.
  Future<void> startPairing() async {
    final host = _settings.host;
    if (_pairingPin != null || host.isEmpty || _away) return;
    final pin = _pairingPin = newPin();
    _notice = null;
    notifyListeners();
    // 떠 있던 Moonlight 가 나중에 자기 PC 목록을 저장하면 새 페어링이 지워질 수 있다.
    if (await _moonlightRunning()) return _endPairing(pin, PcNotice.moonlightOpen);
    if (_pairingPin != pin) return;
    if (!await _startPair(host, pin)) {
      noticeDetail = RemoteApp.moonlight.label;
      return _endPairing(pin, PcNotice.appMissing);
    }
    final waited = Stopwatch()..start();
    var closed = 0;
    while (!_disposed && _pairingPin == pin) {
      await Future<void>.delayed(pollEvery);
      final running = await _moonlightRunning();
      if (await _paired(host) == true) {
        _endPairing(pin, PcNotice.paired);
        if (!_disposed) await checkup();
        return;
      }
      // 끝나면서 저장하는 동안을 기다려 준다.
      closed = running ? 0 : closed + 1;
      if (closed >= 2 || waited.elapsed >= pairLimit) return _endPairing(pin, PcNotice.pairFailed);
    }
  }

  void cancelPairing() {
    if (_pairingPin case final pin?) _endPairing(pin, null);
  }

  void _endPairing(String pin, PcNotice? notice) {
    if (_disposed || _pairingPin != pin) return;
    _pairingPin = null;
    _notice = notice;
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
