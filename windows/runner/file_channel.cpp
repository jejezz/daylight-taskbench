#include "file_channel.h"

#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>
#include <shlobj.h>

#include <memory>
#include <string>
#include <vector>

namespace {

using flutter::EncodableList;
using flutter::EncodableMap;
using flutter::EncodableValue;

std::wstring Utf16(const std::string& utf8) {
  if (utf8.empty()) return std::wstring();
  int n = MultiByteToWideChar(CP_UTF8, 0, utf8.data(), (int)utf8.size(), nullptr, 0);
  std::wstring out(n, L'\0');
  MultiByteToWideChar(CP_UTF8, 0, utf8.data(), (int)utf8.size(), out.data(), n);
  return out;
}

// 셸 API 는 `\` 구분자의 절대 경로를 기대한다.
std::wstring WindowsPath(const std::string& utf8) {
  std::wstring w = Utf16(utf8);
  for (auto& c : w) {
    if (c == L'/') c = L'\\';
  }
  return w;
}

std::vector<std::string> PathsOf(const EncodableValue* args) {
  std::vector<std::string> paths;
  const auto* map = std::get_if<EncodableMap>(args);
  if (!map) return paths;
  auto it = map->find(EncodableValue("paths"));
  if (it == map->end()) return paths;
  const auto* list = std::get_if<EncodableList>(&it->second);
  if (!list) return paths;
  for (const auto& v : *list) {
    if (const auto* s = std::get_if<std::string>(&v)) paths.push_back(*s);
  }
  return paths;
}

bool Trash(const std::vector<std::string>& paths) {
  if (paths.empty()) return false;
  // pFrom 은 널로 끝나는 문자열들의 목록이고, 목록 끝에 널이 하나 더 있어야 한다.
  std::wstring from;
  for (const auto& p : paths) {
    from += WindowsPath(p);
    from.push_back(L'\0');
  }
  from.push_back(L'\0');
  SHFILEOPSTRUCTW op = {};
  op.wFunc = FO_DELETE;
  op.pFrom = from.c_str();
  op.fFlags = FOF_ALLOWUNDO | FOF_NOCONFIRMATION | FOF_NOERRORUI | FOF_SILENT;
  int rc = SHFileOperationW(&op);
  return rc == 0 && !op.fAnyOperationsAborted;
}

// 운영체제 끌기를 시작하고 끝날 때까지 돌아오지 않는다. 한 항목만 끈다 (탐색기는 선택이 하나다).
std::string StartDrag(HWND window, HWND view, const std::vector<std::string>& paths) {
  if (paths.empty()) return "none";
  std::wstring path = WindowsPath(paths[0]);

  PIDLIST_ABSOLUTE pidl = nullptr;
  if (FAILED(SHParseDisplayName(path.c_str(), nullptr, &pidl, 0, nullptr)) || !pidl) {
    return "none";
  }
  PIDLIST_ABSOLUTE parent = ILClone(pidl);
  std::string result = "none";
  if (parent && ILRemoveLastID(parent)) {
    PCUITEMID_CHILD child = ILFindLastID(pidl);
    IDataObject* data = nullptr;
    if (SUCCEEDED(SHCreateDataObject(parent, 1, &child, nullptr, IID_PPV_ARGS(&data))) && data) {
      DWORD effect = DROPEFFECT_NONE;
      HRESULT hr = SHDoDragDrop(window, data, nullptr, DROPEFFECT_COPY | DROPEFFECT_MOVE, &effect);
      if (hr == DRAGDROP_S_DROP) {
        if (effect & DROPEFFECT_MOVE) result = "move";
        else if (effect & DROPEFFECT_COPY) result = "copy";
      }
      data->Release();
    }
  }
  if (parent) ILFree(parent);
  ILFree(pidl);

  // 끌기 중에는 단추를 뗀 소식이 Flutter 로 가지 않는다 — 눌린 채로 남지 않게 떼었다고 알려 준다.
  POINT pt;
  GetCursorPos(&pt);
  ScreenToClient(view, &pt);
  PostMessage(view, WM_LBUTTONUP, 0, MAKELPARAM(pt.x, pt.y));
  return result;
}

std::unique_ptr<flutter::MethodChannel<EncodableValue>> g_channel;

}  // namespace

void RegisterFileChannel(flutter::FlutterEngine* engine, HWND window, HWND view) {
  g_channel = std::make_unique<flutter::MethodChannel<EncodableValue>>(
      engine->messenger(), "art.zoomon.daylighttaskbench/files",
      &flutter::StandardMethodCodec::GetInstance());
  g_channel->SetMethodCallHandler(
      [window, view](const flutter::MethodCall<EncodableValue>& call,
                     std::unique_ptr<flutter::MethodResult<EncodableValue>> result) {
        const std::string& name = call.method_name();
        if (name == "canTrash") {
          result->Success(EncodableValue(true));
        } else if (name == "trash") {
          result->Success(EncodableValue(Trash(PathsOf(call.arguments()))));
        } else if (name == "startDrag") {
          result->Success(EncodableValue(StartDrag(window, view, PathsOf(call.arguments()))));
        } else {
          result->NotImplemented();
        }
      });
}
