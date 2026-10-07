import Foundation
import AppKit
import SwiftUI

enum OverlayAppearanceProbe {
    private struct Failure: Error { let message: String }

    static func run() -> Int {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("AppSwitcher-appearance-probe-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent("appearance.json")
            let store = OverlayAppearanceStore(url: url)
            try require(store.style == .graphite && store.notice == nil, "missing preference uses graphite")
            try require(!FileManager.default.fileExists(atPath: url.path), "reading a missing preference does not write")
            for style in OverlayStyle.allCases {
                try require(store.select(style) && store.style == style && store.notice == nil, "save \(style.rawValue)")
                let reopened = OverlayAppearanceStore(url: url)
                try require(reopened.style == style && reopened.notice == nil, "reload \(style.rawValue)")
            }
            for (legacy, expected) in [("graphite", OverlayStyle.graphite), ("porcelain", .porcelain), ("smoke", .noirGold)] {
                let bytes = Data("{\"version\":1,\"style\":\"\(legacy)\"}".utf8)
                try bytes.write(to: url)
                let upgraded = OverlayAppearanceStore(url: url)
                try require(upgraded.style == expected && upgraded.notice == nil, "legacy \(legacy) opens as \(expected.title)")
                try require(try Data(contentsOf: url) == bytes, "opening legacy \(legacy) never rewrites user settings")
            }
            for source in ["invalid", "{\"version\":2,\"style\":\"smoke\"}", "{\"version\":1,\"style\":\"future\"}"] {
                let bytes = Data(source.utf8)
                try bytes.write(to: url)
                let damaged = OverlayAppearanceStore(url: url)
                try require(damaged.style == .graphite && damaged.notice != nil, "invalid preference has a visible fallback")
                let remaining = try Data(contentsOf: url)
                try require(remaining == bytes, "invalid preference remains untouched until explicit selection")
                try require(damaged.select(.porcelain) && damaged.notice == nil, "explicit selection repairs the preference")
            }
            // A file used as the parent is a deterministic write failure, even when running as root.
            let blocker = directory.appendingPathComponent("not-a-directory")
            try Data().write(to: blocker)
            let blocked = OverlayAppearanceStore(url: blocker.appendingPathComponent("appearance.json"))
            try require(!blocked.select(.noirGold) && blocked.style == .graphite && blocked.notice != nil, "write failure retains previous theme and explains failure")
            for style in OverlayStyle.allCases {
                let palette = OverlayPalette(style: style)
                for (name, foreground) in [("body", palette.text), ("secondary", palette.secondaryText), ("empty key", palette.mutedText), ("error", palette.warning)] {
                    let ratio = try palette.panelColors.map { try contrast(foreground, $0) }.min()!
                    try require(ratio >= 4.5, "\(style.title) \(name) contrast \(String(format: "%.2f", ratio)):1")
                }
                for selected in [false, true] {
                    for hovered in [false, true] {
                        let colors = palette.keyColors(selected: selected, hovered: hovered)
                        let ratio = try colors.map { try contrast(palette.keyText(selected: selected), $0) }.min()!
                        let letterRatio = try colors.map { try contrast(palette.keyLetter(selected: selected), $0) }.min()!
                        try require(min(ratio, letterRatio) >= 4.5, "\(style.title) key selected=\(selected) hovered=\(hovered) contrast \(String(format: "%.2f", min(ratio, letterRatio))):1")
                    }
                }
            }
            let regular = OverlayView.preferredSize(in: CGSize(width: 1440, height: 900))
            let crowded = OverlayView.preferredSize(in: CGSize(width: 1440, height: 900), hasNumberRow: true)
            let wide = OverlayView.preferredSize(in: CGSize(width: 2560, height: 1440))
            try require(regular.height < 650 && crowded.height > regular.height && wide.width <= OverlayTheme.maximumPanelWidth,
                        "keyboard content determines compact panel size and caps ultrawide width")
            let regularKeyWidth = (regular.width - OverlayTheme.panelPadding * 2 - 9 * OverlayTheme.keyGap) / 10
            let regularKeyHeight = (regular.height - OverlayTheme.panelChromeHeight - 2 * OverlayTheme.keyGap) / 3
            try require(abs(regular.width - 1232) < 0.1 && (1.26...1.28).contains(regularKeyHeight / regularKeyWidth),
                        "regular keyboard matches the approved 1232pt material prototype proportions")
            let keyboard = CGRect(x: 20, y: 106, width: 1290, height: 580)
            var viewport = KeyViewportPreference.defaultValue
            KeyViewportPreference.reduce(value: &viewport) { keyboard }
            try require(viewport == keyboard, "drag viewport receives keyboard bounds")
            KeyViewportPreference.reduce(value: &viewport) { .zero }
            try require(viewport == keyboard, "empty sibling cannot erase drag viewport or guide bounds")
            return 0
        } catch {
            print("FAIL appearance: \((error as? Failure)?.message ?? error.localizedDescription)")
            return 1
        }
    }

    private static func contrast(_ foreground: Color, _ background: Color) throws -> Double {
        func luminance(_ color: Color) throws -> Double {
            guard let rgb = NSColor(color).usingColorSpace(.sRGB) else { throw Failure(message: "color could not resolve to sRGB") }
            let components = [rgb.redComponent, rgb.greenComponent, rgb.blueComponent].map { value in
                let component = Double(value)
                return component <= 0.04045 ? component / 12.92 : pow((component + 0.055) / 1.055, 2.4)
            }
            return zip(components, [0.2126, 0.7152, 0.0722]).reduce(0) { $0 + $1.0 * $1.1 }
        }
        let a = try luminance(foreground), b = try luminance(background)
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    private static func require(_ condition: Bool, _ message: String) throws {
        guard condition else { throw Failure(message: message) }
        print("PASS appearance: \(message)")
    }
}
