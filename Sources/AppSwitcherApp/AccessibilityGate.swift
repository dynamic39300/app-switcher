import AppKit
import ApplicationServices

/// Application switching does not require AX permission; system settings are opened only on request.
@MainActor
enum AccessibilityGate {
    static func logStatus() {
        print("[permission] 辅助功能 = \(AXIsProcessTrusted())")
    }

    static func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
