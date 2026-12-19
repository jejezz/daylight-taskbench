#ifndef RUNNER_FILE_CHANNEL_H_
#define RUNNER_FILE_CHANNEL_H_

#include <flutter/flutter_engine.h>
#include <windows.h>

// 탐색기(lib/explorer/native_files.dart)가 쓰는 채널: 휴지통으로 보내기, 앱 밖으로 끌어내기.
// [window] 는 최상위 창, [view] 는 Flutter 가 그려지는 자식 창이다.
void RegisterFileChannel(flutter::FlutterEngine* engine, HWND window, HWND view);

#endif  // RUNNER_FILE_CHANNEL_H_
