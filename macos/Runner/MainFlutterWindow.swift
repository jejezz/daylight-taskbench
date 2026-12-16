import Cocoa
import FlutterMacOS

/// 탐색기(lib/explorer/native_files.dart)가 쓰는 채널: 휴지통으로 보내기, 앱 밖으로 끌어내기.
final class FileChannel: NSObject, NSDraggingSource {
  private let channel: FlutterMethodChannel
  private weak var view: NSView?
  private var pendingDrag: FlutterResult?

  init(messenger: FlutterBinaryMessenger, view: NSView) {
    channel = FlutterMethodChannel(name: "art.zoomon.daylighttaskbench/files", binaryMessenger: messenger)
    self.view = view
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
  }

  private func paths(_ call: FlutterMethodCall) -> [String] {
    let args = call.arguments as? [String: Any]
    return args?["paths"] as? [String] ?? []
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "canTrash":
      result(true)
    case "trash":
      var ok = true
      for path in paths(call) {
        do {
          try FileManager.default.trashItem(at: URL(fileURLWithPath: path), resultingItemURL: nil)
        } catch {
          ok = false
        }
      }
      result(ok)
    case "startDrag":
      startDrag(paths(call), result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func startDrag(_ paths: [String], _ result: @escaping FlutterResult) {
    guard let view = view, let window = view.window, let path = paths.first, pendingDrag == nil else {
      result("none")
      return
    }
    // 끌기를 시작하려면 마우스 이벤트가 필요하다 — 지금 처리 중인 이벤트가 아니면 현재 위치로 만든다.
    var event = NSApp.currentEvent
    if event == nil || ![.leftMouseDown, .leftMouseDragged].contains(event!.type) {
      event = NSEvent.mouseEvent(
        with: .leftMouseDragged, location: window.mouseLocationOutsideOfEventStream,
        modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
        windowNumber: window.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1)
    }
    guard let startEvent = event else {
      result("none")
      return
    }
    let item = NSDraggingItem(pasteboardWriter: URL(fileURLWithPath: path) as NSURL)
    let origin = view.convert(startEvent.locationInWindow, from: nil)
    item.setDraggingFrame(
      NSRect(x: origin.x - 16, y: origin.y - 16, width: 32, height: 32),
      contents: NSWorkspace.shared.icon(forFile: path))
    pendingDrag = result
    view.beginDraggingSession(with: [item], event: startEvent, source: self)
  }

  func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext)
    -> NSDragOperation
  {
    return [.copy, .move]
  }

  func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
    let effect = operation.contains(.move) ? "move" : (operation.contains(.copy) ? "copy" : "none")
    pendingDrag?(effect)
    pendingDrag = nil
  }
}

class MainFlutterWindow: NSWindow {
  private var fileChannel: FileChannel?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)
    // 창은 투명한 채로 시작한다: .xib 의 800×600 빈 창이 보였다가 크기·위치가 바뀌며 깜빡이는 것을 막는다.
    // Dart(lib/main.dart)가 첫 프레임을 그리고 크기·위치를 정한 뒤 windowManager.setOpacity(1) 로 보인다.
    // 창을 숨기는(hiddenWindowAtLaunch·visibleAtLaunch=NO) 방법은 쓰지 않는다 — 보이지 않는 창은 Flutter 가 프레임을
    // 만들지 않아서 "첫 프레임 뒤에 보이기"가 영영 오지 않았다 (앱이 켜졌는데 창이 안 뜸).
    self.alphaValue = 0

    RegisterGeneratedPlugins(registry: flutterViewController)
    fileChannel = FileChannel(
      messenger: flutterViewController.engine.binaryMessenger, view: flutterViewController.view)

    super.awakeFromNib()
  }
}
