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
  private var titleBarStyle: TitleBarStyle?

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
    titleBarStyle = TitleBarStyle(window: self, controller: flutterViewController)
    fileChannel = FileChannel(
      messenger: flutterViewController.engine.binaryMessenger, view: flutterViewController.view)

    super.awakeFromNib()
  }
}

// From jejezz/application-release-templates common/ (conventions/title-bar.md)
// MainFlutterWindow.swift 맨 아래에 붙여 넣는다 (파일을 따로 더하면 Xcode 프로젝트도 고쳐야 한다).

/// 제목 표시줄을 바로 아래 앱 바와 같은 색으로 잇는다. 투명하게 하면 그 자리에 창 배경색이 보인다.
/// 내용 영역은 Flutter가 덮으므로 배경색은 제목 표시줄에만 보인다. 글자·신호등 단추는 OS가
/// 창의 밝기(`windowManager.setBrightness`)에 맞춰 그리고 창 테두리도 OS가 그린다. 색은 lib/window/title_bar_style.dart가 보낸다.
final class TitleBarStyle {
  private weak var window: NSWindow?
  private var background: NSColor?
  private var hideTitle = false
  private var observers: [NSObjectProtocol] = []

  init(window: NSWindow, controller: FlutterViewController) {
    self.window = window
    let channel = FlutterMethodChannel(
      name: "app/title_bar", binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "setStyle" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let args = call.arguments as? [Any], args.count == 5,
        let argb = (args[0] as? NSNumber)?.int64Value, let hide = args[4] as? Bool
      else {
        result(FlutterError(
          code: "bad-args",
          message: "setStyle expects [caption, activeText, inactiveText, border, hideTitle]",
          details: nil))
        return
      }
      self?.background = NSColor(
        srgbRed: CGFloat((argb >> 16) & 0xFF) / 255, green: CGFloat((argb >> 8) & 0xFF) / 255,
        blue: CGFloat(argb & 0xFF) / 255, alpha: 1)
      self?.hideTitle = hide
      self?.apply(fullScreen: self?.window?.styleMask.contains(.fullScreen) ?? false)
      result(nil)
    }
    // 전체 화면에서는 메뉴 막대와 함께 내려오는 제목 표시줄이 내용 위에 겹치므로 투명을 끈다.
    let center = NotificationCenter.default
    observers = [
      center.addObserver(
        forName: NSWindow.willEnterFullScreenNotification, object: window, queue: .main
      ) { [weak self] _ in self?.apply(fullScreen: true) },
      center.addObserver(
        forName: NSWindow.didExitFullScreenNotification, object: window, queue: .main
      ) { [weak self] _ in self?.apply(fullScreen: false) },
    ]
  }

  deinit { observers.forEach(NotificationCenter.default.removeObserver) }

  private func apply(fullScreen: Bool) {
    guard let window, let background else { return }
    window.backgroundColor = background
    window.titlebarAppearsTransparent = !fullScreen
    window.titleVisibility = hideTitle && !fullScreen ? .hidden : .visible
  }
}
