import AppKit
import AppSwitcherCore

/// Explicit, local UI verification. Only synthetic candidates; never activates another user's app.
@MainActor
enum OverlayDragProbe {
    private struct Failure: Error { let message: String }

    static func run() async -> Int {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("AppSwitcher-theme-ui-\(UUID().uuidString)")
        let appearance = OverlayAppearanceStore(url: directory.appendingPathComponent("appearance.json"))
        let panel = OverlayPanel(appearance: appearance)
        let originalMouse = NSEvent.mouseLocation
        defer {
            panel.hide(restorePrevious: true)
            postMouse(.mouseMoved, at: originalMouse)
            try? FileManager.default.removeItem(at: directory)
        }
        do {
            try verifyPlacement()
            guard CGPreflightPostEventAccess() else {
                print("SKIP overlay-drag: event posting permission unavailable; no prompt requested")
                return 2
            }
            let q = Key("Q", letter: true)
            let w = Key("W", letter: true)
            let map = Dictionary(uniqueKeysWithValues: [q, w].enumerated().map { index, key in
                (key, Candidate(id: "drag-probe.\(index)", groupID: "drag-probe.\(index)",
                                displayName: "合成测试 \(key.label)", target: .application(pid: -1)))
            })
            var activations: [Key] = []
            var quitRequests: [Key] = []
            var settings = 0
            panel.onKey = { activations.append($0) }
            panel.onQuit = { quitRequests.append($0) }
            panel.onSettings = { settings += 1 }
            panel.onCancel = { _ in panel.hide(restorePrevious: false) }
            guard await until({ NSRunningApplication.current.isFinishedLaunching }) else {
                throw Failure(message: "synthetic probe app did not finish launching")
            }
            panel.show(keyMap: map)
            await settle()
            var visiblePanel = NSApp.windows.first(where: { $0 is NSPanel && $0.isVisible })
            for _ in 0..<20 where visiblePanel == nil {
                try? await Task.sleep(for: .milliseconds(100))
                visiblePanel = NSApp.windows.first(where: { $0 is NSPanel && $0.isVisible })
            }
            guard let window = visiblePanel else {
                throw Failure(message: "synthetic panel missing")
            }
            guard await until({ window.isKeyWindow && NSApp.isActive }) else {
                throw Failure(message: "synthetic panel did not become active")
            }
            guard let content = window.contentView else { throw Failure(message: "panel content missing") }
            try require(accessibilityFrame(label: "外观：\(OverlayStyle.graphite.title)", in: content) != nil,
                        "toolbar is accessible by semantic labels")
            try require(accessibilityFrame(label: "切换应用模式", in: content) == nil
                        && accessibilityFrame(label: "切换窗口模式", in: content) == nil,
                        "application-only toolbar has no mode controls")
            // Replay the observed global echo between the real button's mouse-down/up.
            let inside = CGPoint(x: window.frame.minX + 52, y: window.frame.maxY - 130)
            postMouse(.mouseMoved, at: inside)
            await settle()
            postMouse(.leftMouseDown, at: inside)
            await settle()
            panel.handleGlobalMouseDown(globalMouseDown(at: inside))
            postMouse(.leftMouseUp, at: inside)
            await settle()
            try require(activations == [q], "global echo of an inside click preserves exactly one button activation")
            activations.removeAll()
            panel.handleGlobalMouseDown(globalMouseDown(at: inside, type: .rightMouseDown))
            try require(panel.isVisible && activations.isEmpty, "inside right-click observation does not cancel or activate")

            let outside = CGPoint(x: window.frame.minX - 8, y: window.frame.midY)
            panel.handleGlobalMouseDown(globalMouseDown(at: outside))
            try require(!panel.isVisible && activations.isEmpty, "outside global click dismisses without activating")
            panel.show(keyMap: map)
            await settle()
            try require(window.isKeyWindow && NSApp.isActive, "panel can reopen after outside cancellation")
            let start = window.frame
            try await drag(window, from: CGPoint(x: start.midX, y: start.maxY - 12),
                           to: CGPoint(x: start.midX + 24, y: start.maxY - 36))
            try require(abs(window.frame.minX - start.minX) > 8 || abs(window.frame.minY - start.minY) > 8,
                        "background mouse drag moves the native panel")
            let moved = window.frame
            panel.update(keyMap: [:], isLoading: true)
            await settle()
            panel.update(keyMap: map)
            await settle()
            try require(window.frame == moved, "loading and content updates preserve the dragged frame")

            let beforeTitle = window.frame
            try await drag(window, from: CGPoint(x: beforeTitle.minX + 140, y: beforeTitle.maxY - 42),
                           to: CGPoint(x: beforeTitle.minX + 116, y: beforeTitle.maxY - 22))
            try require(window.frame != beforeTitle, "title text also allows dragging")
            let beforeEmptyKey = window.frame
            let keyWidth = (beforeEmptyKey.width - OverlayTheme.panelPadding * 2 - 9 * OverlayTheme.keyGap) / 10
            let emptyKey = CGPoint(x: beforeEmptyKey.minX + OverlayTheme.panelPadding + 2.5 * keyWidth + 2 * OverlayTheme.keyGap,
                                   y: beforeEmptyKey.maxY - 130)
            try await drag(window, from: emptyKey, to: CGPoint(x: emptyKey.x + 18, y: emptyKey.y - 18))
            try require(window.frame != beforeEmptyKey, "empty keycap allows dragging")
            let beforeFooter = window.frame
            let footer = CGPoint(x: beforeFooter.midX, y: beforeFooter.minY + 28)
            try await drag(window, from: footer, to: CGPoint(x: footer.x - 18, y: footer.y + 18))
            try require(window.frame != beforeFooter, "footer background allows dragging")
            try require(activations.isEmpty, "dragging never activates a candidate")

            panel.update(keyMap: map)
            await settle()
            let quitKeyWidth = (window.frame.width - OverlayTheme.panelPadding * 2 - 9 * OverlayTheme.keyGap) / 10
            let quitPoint = CGPoint(x: window.frame.minX + OverlayTheme.panelPadding + quitKeyWidth - 22,
                                    y: window.frame.maxY - 96)
            postMouse(.mouseMoved, at: quitPoint)
            await settle()
            try await click(window, at: quitPoint)
            try require(quitRequests == [q] && activations.isEmpty,
                        "application X requests quit once without activating the card")

            // Q is the first populated key in the three-row synthetic keyboard.
            try await click(window, at: CGPoint(x: window.frame.minX + 52, y: window.frame.maxY - 130))
            try require(activations == [q], "candidate click still selects exactly its target")
            try await key(124, window: window)
            try await key(36, window: window)
            try require(activations == [q, w], "arrow selection and Enter remain usable after dragging")
            let frameBeforeTab = window.frame
            let activationsBeforeTab = activations
            try await key(48, window: window)
            try await key(48, window: window, modifiers: .maskShift)
            try require(panel.keyMap == map && window.frame == frameBeforeTab && activations == activationsBeforeTab,
                        "Tab and Shift-Tab keep the application snapshot without switching or activating")
            try await key(36, window: window)
            try require(activations == activationsBeforeTab + [w], "Tab preserves the selected application for Enter")
            try await key(12, window: window)
            try require(activations == activationsBeforeTab + [w, q], "direct Q key still activates its application after Tab")
            try await click(window, at: CGPoint(x: window.frame.maxX - 73, y: window.frame.maxY - 41))
            try require(settings == 1, "settings button remains clickable")
            try await key(43, window: window, modifiers: .maskCommand)
            try require(settings == 2, "Command-comma opens the same settings action")
            postMouse(.mouseMoved, at: CGPoint(x: window.frame.minX + 160, y: window.frame.maxY - 42))
            await settle()

            let beforeThemes = window.frame
            let keyFramesBeforeThemes = [q, w].map { accessibilityFrame(label: "\($0.label)，合成测试 \($0.label)，应用入口", in: content) }
            try require(keyFramesBeforeThemes.allSatisfy { $0 != nil }, "material comparison has accessible key frames")
            let previousActivations = activations
            for style in OverlayStyle.allCases {
                panel.changeStyle(style)
                await settle()
                guard panel.style == style && panel.keyMap == map && window.frame == beforeThemes else {
                    throw Failure(message: "\(style.rawValue) changed style, mapping or frame (style=\(panel.style.rawValue), map=\(panel.keyMap == map), frame=\(window.frame), expected=\(beforeThemes))")
                }
                print("PASS overlay-drag: \(style.rawValue) preserves mapping and frame")
                let keyFramesAfter = [q, w].map { accessibilityFrame(label: "\($0.label)，合成测试 \($0.label)，应用入口", in: content) }
                try require(keyFramesAfter == keyFramesBeforeThemes, "\(style.title) preserves actual key positions and hit areas")
                try await key(36, window: window)
                try require(activations.last == w, "\(style.rawValue) preserves selected target for Enter")
                try require(OverlayAppearanceStore(url: appearance.url).style == style, "\(style.rawValue) survives preference reload")
            }
            try require(activations.count == previousActivations.count + 3, "theme changes themselves never activate a candidate")
            panel.changeStyle(.graphite)
            try await key(19, window: window, modifiers: .maskCommand)
            try require(panel.style == .porcelain, "Command-2 switches to porcelain in the overlay")
            try await key(20, window: window, modifiers: .maskCommand)
            try require(panel.style == .noirGold, "Command-3 switches to noir gold in the overlay")
            try await key(18, window: window, modifiers: .maskCommand)
            try require(panel.style == .graphite, "Command-1 switches back to graphite")
            guard let content = window.contentView,
                  let themeFrame = accessibilityFrame(label: "外观：\(OverlayStyle.noirGold.title)", in: content) else {
                throw Failure(message: "noir gold theme button missing from accessibility tree")
            }
            try await click(window, at: CGPoint(x: themeFrame.midX, y: themeFrame.midY))
            try require(panel.style == .noirGold && window.frame == beforeThemes, "theme button click changes style without dragging")
            panel.changeStyle(.graphite)

            let screens = NSScreen.screens.sorted { $0.visibleFrame.width > $1.visibleFrame.width }
            if let large = screens.first, let small = screens.last, screens.count > 1 {
                panel.hide(restorePrevious: false)
                postMouse(.mouseMoved, at: CGPoint(x: large.visibleFrame.midX, y: large.visibleFrame.midY))
                await settle()
                panel.show(keyMap: map)
                await settle()
                let largeFrame = window.frame
                let drop = CGPoint(x: small.visibleFrame.midX, y: small.visibleFrame.maxY - 100)
                try await drag(window, from: CGPoint(x: largeFrame.midX, y: largeFrame.maxY - 12), to: drop)
                try require(small.visibleFrame.contains(window.frame), "large-to-small display drag fits entirely on destination")
                try require(window.frame.width <= OverlayView.preferredSize(in: small.visibleFrame.size).width + 1,
                            "cross-display drop shrinks an oversized panel")
                let crossFrame = window.frame
                panel.update(keyMap: map)
                await settle()
                try require(window.frame == crossFrame, "content update stays on the destination display")
                let returnDrop = CGPoint(x: large.visibleFrame.midX, y: large.visibleFrame.maxY - 100)
                try await drag(window, from: CGPoint(x: crossFrame.midX, y: crossFrame.maxY - 12), to: returnDrop)
                try require(large.visibleFrame.contains(window.frame), "small-to-large display drag lands on destination")
            } else {
                print("NOTE overlay-drag: only one display; real cross-display drag not exercised")
            }
            try await click(window, at: CGPoint(x: window.frame.maxX - 34, y: window.frame.maxY - 41))
            try require(!panel.isVisible, "close button remains clickable")
            panel.show(keyMap: map)
            await settle()
            if let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) {
                try require(abs(window.frame.midX - screen.visibleFrame.midX) < 2
                            && abs(window.frame.midY - screen.visibleFrame.midY) < 2,
                            "next presentation recenters on the pointer display")
            }
            try await key(53, window: window)
            try require(!panel.isVisible, "Escape still dismisses the panel")
            return 0
        } catch {
            print("FAIL overlay-drag: \((error as? Failure)?.message ?? error.localizedDescription)")
            return 1
        }
    }

    private static func verifyPlacement() throws {
        let desktop = CGRect(x: 0, y: 0, width: 1440, height: 900)
        let unchanged = CGRect(x: 100, y: 100, width: 900, height: 500)
        try require(OverlayPlacement.fittedFrame(unchanged, in: desktop) == unchanged,
                    "in-bounds local moves retain position and size")
        let oversized = CGRect(x: 100, y: 100, width: 900, height: 600)
        try require(OverlayPlacement.fittedFrame(oversized, in: desktop).height
                        <= OverlayView.preferredSize(in: desktop.size).height + 1,
                    "oversized local panel shrinks to the new compact height")
        for visible in [desktop, CGRect(x: -1280, y: -200, width: 1280, height: 720),
                        CGRect(x: 1512, y: -458, width: 2560, height: 1440),
                        CGRect(x: 0, y: 1000, width: 760, height: 430)] {
            let fitted = OverlayPlacement.fittedFrame(CGRect(x: -2000, y: 2500, width: 2400, height: 1200), in: visible)
            try require(visible.insetBy(dx: 16, dy: 16).contains(fitted), "drop containment for synthetic display \(visible.size)")
        }
    }

    private static func require(_ condition: Bool, _ message: String) throws {
        guard condition else { throw Failure(message: message) }
        print("PASS overlay-drag: \(message)")
    }

    private static func accessibilityFrame(label: String, in element: Any, depth: Int = 0) -> CGRect? {
        // SwiftUI's accessibility objects expose these selectors without adopting the full protocol.
        guard depth < 30, let accessible = element as? NSObject else { return nil }
        let labelSelector = NSSelectorFromString("accessibilityLabel")
        let childrenSelector = NSSelectorFromString("accessibilityChildren")
        if accessible.responds(to: labelSelector), accessible.value(forKey: "accessibilityLabel") as? String == label,
           accessible.responds(to: NSSelectorFromString("accessibilityFrame")) {
            return (accessible.value(forKey: "accessibilityFrame") as? NSValue)?.rectValue
        }
        guard accessible.responds(to: childrenSelector),
              let children = accessible.value(forKey: "accessibilityChildren") as? [Any] else { return nil }
        for child in children {
            if let frame = accessibilityFrame(label: label, in: child, depth: depth + 1) { return frame }
        }
        return nil
    }

    private static func settle() async { try? await Task.sleep(for: .milliseconds(250)) }

    private static func until(_ predicate: () -> Bool) async -> Bool {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while !predicate() {
            guard ContinuousClock.now < deadline else { return false }
            try? await Task.sleep(for: .milliseconds(50))
        }
        return true
    }

    private static func validate(_ window: NSWindow, at point: CGPoint? = nil) throws {
        guard window.isVisible, window.isKeyWindow, NSApp.isActive,
              point.map({ window.frame.contains($0) }) ?? true else {
            throw Failure(message: "synthetic panel lost focus or pointer target; visible=\(window.isVisible), key=\(window.isKeyWindow), active=\(NSApp.isActive), point=\(String(describing: point)), frame=\(window.frame)")
        }
    }

    private static func drag(_ window: NSWindow, from start: CGPoint, to end: CGPoint) async throws {
        try validate(window, at: start)
        postMouse(.leftMouseDown, at: start)
        await settle()
        for step in 1...18 {
            let fraction = CGFloat(step) / 18
            postMouse(.leftMouseDragged, at: CGPoint(x: start.x + (end.x - start.x) * fraction,
                                                   y: start.y + (end.y - start.y) * fraction))
            try? await Task.sleep(for: .milliseconds(25))
        }
        postMouse(.leftMouseUp, at: end)
        await settle()
    }

    private static func click(_ window: NSWindow, at point: CGPoint) async throws {
        try validate(window, at: point)
        postMouse(.leftMouseDown, at: point)
        postMouse(.leftMouseUp, at: point)
        await settle()
    }

    private static func postMouse(_ type: CGEventType, at point: CGPoint) {
        guard let main = NSScreen.screens.first else { return }
        let quartz = CGPoint(x: point.x, y: main.frame.maxY - point.y)
        let event = CGEvent(mouseEventSource: nil, mouseType: type, mouseCursorPosition: quartz, mouseButton: .left)
        event?.post(tap: .cghidEventTap)
    }

    private static func globalMouseDown(at point: CGPoint, type: NSEvent.EventType = .leftMouseDown) -> NSEvent {
        NSEvent.mouseEvent(with: type, location: point, modifierFlags: [],
                           timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: 0,
                           context: nil, eventNumber: 0, clickCount: 1, pressure: 1)!
    }

    private static func key(_ code: CGKeyCode, window: NSWindow, modifiers: CGEventFlags = []) async throws {
        try validate(window)
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
            event?.flags = modifiers
            event?.postToPid(ProcessInfo.processInfo.processIdentifier)
        }
        await settle()
    }
}
