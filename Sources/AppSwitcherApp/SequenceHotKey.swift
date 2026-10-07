import AppKit
import Carbon.HIToolbox
import CoreGraphics
import Foundation

/// F→J 组合热键（CGEventTap 实现）。
///
/// 设计目标：无修饰键、双手食指位（F/J）先后按下即视为“同时按下”唤起覆盖层，同时把对打字的干扰降到最低。
/// - 仅当「键盘空闲 ≥ idleMs（120ms）」时按下的 F 才会被暂扣进入 armed；打字中途的 F 完全直通（零延迟零干扰）。
/// - armed 后 windowMs（300ms）内按下 J（无修饰键）→ 吞掉 J 并触发。
/// - armed 后按下其他键 / 超时 → 把暂扣的 F 回放给前台 App（保持字符顺序），正常输入不丢字。
/// - 覆盖层显示期间 `suspended = true`：F/J 是覆盖层内切 App 的键位，必须直通。
/// - 已知代价：空闲后输入以 f 开头且 300ms 内接 j 的词（如 fjord）会误触发。
/// - 权限：监听键盘需「输入监控」；回放事件走辅助功能（已授权）。
///
/// 只输出启动与权限状态，不记录全局按键或窗口内容。
final class SequenceHotKey {
    static let shared = SequenceHotKey()

    var onTrigger: (() -> Void)?
    /// 覆盖层显示期间挂起序列检测。
    var suspended = false {
        didSet {
            if suspended {
                triggerGeneration &+= 1
                disarm(reinject: false)
                discardPendingPresses()
            }
        }
    }
    /// 录制和覆盖层分别管理暂停原因，结束录制不能意外解除覆盖层暂停。
    var recordingSuspended = false {
        didSet {
            if recordingSuspended { triggerGeneration &+= 1 }
            if recordingSuspended, armed { disarm(reinject: true) }
        }
    }
    var isRunning: Bool { tap != nil }

    private let fCode = CGKeyCode(kVK_ANSI_F) // 3
    private let jCode = CGKeyCode(kVK_ANSI_J) // 38
    private let idleMs: Double = 120
    private let windowMs: Double = 300

    private var tap: CFMachPort?
    private var runSource: CFRunLoopSource?
    private var armed = false
    private var armedAt = 0.0
    private var armedFEvent: CGEvent?
    private var armedFKeyUp: CGEvent?
    private var consumedKeyUps: Set<CGKeyCode> = []
    private var lastKeyAt = 0.0
    private var timer: DispatchSourceTimer?
    private var triggerGeneration: UInt64 = 0
    private let clock: () -> Double
    private let replay: (CGEvent) -> Void
    private let replayPrefix = UInt64(UInt32.random(in: 1...UInt32.max)) << 32
    private var replaySerial: UInt32 = 0
    private var pendingReplays: [CGEvent] = []
    private var detachedReplayIDs: Set<Int64> = []

    init(clock: @escaping () -> Double = { Double(DispatchTime.now().uptimeNanoseconds) / 1_000_000_000 },
         replay: @escaping (CGEvent) -> Void = { $0.post(tap: .cgSessionEventTap) }) {
        self.clock = clock
        self.replay = replay
    }

    private static let callback: CGEventTapCallBack = { proxy, type, event, _ in
        SequenceHotKey.shared.handle(type: type, event: event, replayBeforeCurrent: {
            $0.tapPostEvent(proxy)
        })
    }

    func start() {
        guard tap == nil else { return }
        let pre = CGPreflightListenEventAccess()
        if !pre {
            _ = CGRequestListenEventAccess()
        }
        let mask = (1 << CGEventType.keyDown.rawValue) | (1 << CGEventType.keyUp.rawValue)
        guard let t = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: Self.callback,
            userInfo: nil
        ) else {
            print("[seq] ❌ CGEventTap 创建失败：请到 系统设置→隐私与安全性→输入监控 允许 AppSwitcher")
            return
        }
        tap = t
        runSource = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, t, 0)
        CFRunLoopAddSource(CFRunLoopGetMain(), runSource, .commonModes)
        CGEvent.tapEnable(tap: t, enable: true)
        print("[seq] F→J 序列热键已启用（空闲 \(Int(idleMs))ms 后按 F，\(Int(windowMs))ms 内接 J 唤起）")
    }

    func stop() {
        triggerGeneration &+= 1
        disarm(reinject: true)
        // Posted input can be delivered while the tap is absent. Never proxy-send it again.
        detachedReplayIDs.formUnion(pendingReplays.map { $0.getIntegerValueField(.eventSourceUserData) })
        pendingReplays.removeAll()
        if let tap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let runSource { CFRunLoopRemoveSource(CFRunLoopGetMain(), runSource, .commonModes) }
        if let tap { CFMachPortInvalidate(tap) }
        runSource = nil
        tap = nil
        consumedKeyUps.removeAll()
    }

    func handle(type: CGEventType, event: CGEvent,
                replayBeforeCurrent: (CGEvent) -> Void) -> Unmanaged<CGEvent>? {
        // 系统超时禁用 tap 时重新启用（标准防御）
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let t = tap { CGEvent.tapEnable(tap: t, enable: true) }
            return Unmanaged.passUnretained(event)
        }
        guard type == .keyDown || type == .keyUp else { return Unmanaged.passUnretained(event) }
        // Retired echoes are swallowed; a live replay never participates in recognition.
        let replayID = event.getIntegerValueField(.eventSourceUserData)
        if UInt64(bitPattern: replayID) & 0xFFFF_FFFF_0000_0000 == replayPrefix {
            if detachedReplayIDs.remove(replayID) != nil { return Unmanaged.passUnretained(event) }
            guard let index = pendingReplays.firstIndex(where: {
                $0.getIntegerValueField(.eventSourceUserData) == replayID
            }) else { return nil }
            let preceding = Array(pendingReplays.prefix(index))
            pendingReplays.removeFirst(index + 1)
            preceding.forEach(replayBeforeCurrent)
            return Unmanaged.passUnretained(event)
        }

        // Physical input may arrive before a session-posted replay returns to this tap.
        let pending = pendingReplays
        pendingReplays.removeAll()
        pending.forEach(replayBeforeCurrent)

        let now = clock()
        defer { lastKeyAt = now }
        let keyCode = CGKeyCode(event.getIntegerValueField(.keyboardEventKeycode))
        if consumedKeyUps.contains(keyCode) {
            if type == .keyUp {
                consumedKeyUps.remove(keyCode)
                return nil
            }
            if event.getIntegerValueField(.keyboardEventAutorepeat) != 0 { return nil }
            consumedKeyUps.remove(keyCode)
        }

        if recordingSuspended { return Unmanaged.passUnretained(event) }
        if suspended {
            return Unmanaged.passUnretained(event)
        }

        let flags = event.flags
        let hasModifiers = flags.contains(.maskCommand) || flags.contains(.maskAlternate)
            || flags.contains(.maskControl) || flags.contains(.maskNumericPad) || flags.contains(.maskSecondaryFn)

        if armed {
            if type == .keyDown {
                let elapsedMs = (now - armedAt) * 1000
                if !hasModifiers && keyCode == jCode && elapsedMs <= windowMs
                    && event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
                    disarm(reinject: false)
                    consumedKeyUps.insert(jCode)
                    let generation = triggerGeneration
                    DispatchQueue.main.async { [weak self] in
                        guard let self, self.triggerGeneration == generation, self.tap != nil,
                              !self.recordingSuspended, !self.suspended else { return }
                        self.onTrigger?()
                    }
                    return nil // 吞掉 J
                }
                // The tap proxy places buffered input before the returned interrupting key.
                disarm(reinject: true, deliver: replayBeforeCurrent)
                return Unmanaged.passUnretained(event)
            }
            // Keep the matching release behind its buffered press, including tap-tap F/J.
            if keyCode == fCode {
                armedFKeyUp = event.copy()
                return nil
            }
            return Unmanaged.passUnretained(event)
        }

        // 未 armed：仅「空闲 + 无修饰 + F keyDown」才暂扣进入 armed
        if type == .keyDown && keyCode == fCode && !hasModifiers
            && event.getIntegerValueField(.keyboardEventAutorepeat) == 0 {
            let idleNow = (now - lastKeyAt) * 1000
            if idleNow >= idleMs {
                armed = true
                armedAt = now
                armedFEvent = event.copy()
                armedFKeyUp = nil
                scheduleTimeout()
                return nil
            }
        }
        return Unmanaged.passUnretained(event)
    }

    private func scheduleTimeout() {
        timer?.cancel()
        let t = DispatchSource.makeTimerSource(queue: .main)
        t.schedule(deadline: .now() + windowMs / 1000)
        t.setEventHandler { [weak self] in
            self?.handleTimeout()
        }
        t.resume()
        timer = t
    }

    func handleTimeout() {
        guard armed else { return }
        disarm(reinject: true)
    }

    private func disarm(reinject: Bool) {
        disarm(reinject: reinject, deliver: enqueueReplay)
    }

    private func disarm(reinject: Bool, deliver: (CGEvent) -> Void) {
        timer?.cancel()
        timer = nil
        armed = false
        let e = armedFEvent
        let up = armedFKeyUp
        armedFEvent = nil
        armedFKeyUp = nil
        if reinject, let e {
            deliver(e)
            if let up { deliver(up) }
        } else if e != nil, up == nil {
            consumedKeyUps.insert(fCode)
        }
    }

    private func enqueueReplay(_ event: CGEvent) {
        replaySerial &+= 1
        let identifier = Int64(bitPattern: replayPrefix | UInt64(replaySerial))
        event.setIntegerValueField(.eventSourceUserData, value: identifier)
        pendingReplays.append(event)
        replay(event)
    }

    private func discardPendingPresses() {
        let pendingDowns = Set(pendingReplays.filter { $0.type == .keyDown }.map {
            CGKeyCode($0.getIntegerValueField(.keyboardEventKeycode))
        })
        let pendingUps = Set(pendingReplays.filter { $0.type == .keyUp }.map {
            CGKeyCode($0.getIntegerValueField(.keyboardEventKeycode))
        })
        consumedKeyUps.formUnion(pendingDowns.subtracting(pendingUps))
        pendingReplays.removeAll { pendingDowns.contains(CGKeyCode($0.getIntegerValueField(.keyboardEventKeycode))) }
    }
}
