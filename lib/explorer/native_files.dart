// 운영체제의 도움이 필요한 파일 기능: 휴지통으로 보내기, 앱 밖으로 끌어내기. 네이티브 쪽은
// windows/runner/file_channel.cpp, macos/Runner/FileChannel.swift. 채널이 없는 환경(시험 등)에서는
// 조용히 "지원하지 않음"으로 돌아가 호출한 쪽이 대안을 쓴다.

import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

const _channel = MethodChannel('art.zoomon.daylighttaskbench/files');

/// 지금 앱에서 끌고 있는 탐색기 항목. 끌기가 끝나기 전에 창이 이 항목을 "폴더 열기" 끌어다 놓기로
/// 받아들이지 않도록 셸이 확인한다.
class ExplorerDrag {
  ExplorerDrag._();

  static List<String> _paths = const [];

  static bool get active => _paths.isNotEmpty;
  static List<String> get paths => _paths;

  static void begin(List<String> paths) => _paths = List.unmodifiable(paths);
  static void end() => _paths = const [];
}

/// 탐색기 목록이 차지한 화면 영역. 창 전체가 받는 "폴더 끌어다 놓기"가 탐색기 위에 놓인 것은 건너뛰게 한다.
class ExplorerDropZone {
  ExplorerDropZone._();

  static RenderBox? Function() _box = () => null;

  static void register(RenderBox? Function() box) => _box = box;
  static void unregister() => _box = () => null;

  /// 전역 좌표 [global] 이 탐색기 목록 위인가.
  static bool contains(Offset global) {
    final box = _box();
    if (box == null || !box.attached || !box.hasSize) return false;
    // 다른 패널을 보는 동안 탐색기는 살아 있지만 보이지 않는다 — 그 자리에 놓은 것은 탐색기 것이 아니다.
    for (RenderObject? o = box; o != null; o = o.parent) {
      if (o is RenderOffstage && o.offstage) return false;
    }
    return (box.localToGlobal(Offset.zero) & box.size).contains(global);
  }
}

class NativeFiles {
  const NativeFiles._();

  /// [paths]를 휴지통으로 보낸다. 성공하면 true, 실패하거나 지원하지 않으면 false.
  static Future<bool> trash(List<String> paths) async {
    try {
      return await _channel.invokeMethod<bool>('trash', {'paths': paths}) ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// 휴지통을 쓸 수 있는가 (없으면 영구 삭제가 되므로 확인 문구가 달라진다).
  static Future<bool> get canTrash async {
    try {
      return await _channel.invokeMethod<bool>('canTrash') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// 운영체제 끌기를 시작한다 — 끌기가 끝날 때까지 돌아오지 않는다. 돌려주는 값은 받는 쪽이 고른 동작
  /// (`copy`·`move`·`none`), 지원하지 않으면 null.
  static Future<String?> startDrag(List<String> paths) async {
    try {
      return await _channel.invokeMethod<String>('startDrag', {'paths': paths});
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// 파일 관리자(탐색기·Finder)에서 [path]를 보여 준다.
  static Future<void> reveal(String path) async {
    try {
      if (Platform.isWindows) {
        await Process.start('explorer.exe', ['/select,', path], mode: ProcessStartMode.detached);
      } else if (Platform.isMacOS) {
        await Process.start('open', ['-R', path], mode: ProcessStartMode.detached);
      }
    } on Object {
      // 열지 못해도 할 수 있는 일이 없다.
    }
  }
}
