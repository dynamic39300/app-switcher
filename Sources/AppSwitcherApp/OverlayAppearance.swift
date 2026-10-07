import Foundation
import SwiftUI

/// UI-only preference. Never participates in candidate identity, rank, or keyboard mapping.
enum OverlayStyle: String, Codable, CaseIterable {
    case graphite, porcelain
    // Keep the persisted identifier so both upgrades and rollback preserve the user's preference.
    case noirGold = "smoke"

    var title: String {
        switch self { case .graphite: "立体曜黑"; case .porcelain: "银瓷"; case .noirGold: "墨金" }
    }
    var shortTitle: String {
        switch self { case .graphite: "曜黑"; case .porcelain: "银瓷"; case .noirGold: "墨金" }
    }
    var number: Int { Self.allCases.firstIndex(of: self)! + 1 }
    var colorScheme: ColorScheme { self == .porcelain ? .light : .dark }
    var travel: CGFloat { 2 }
}

/// Atomic, independently versioned appearance file. A failed write keeps the active theme.
final class OverlayAppearanceStore {
    private struct Record: Codable { let version: Int; let style: OverlayStyle }
    let url: URL
    private(set) var style: OverlayStyle = .graphite
    private(set) var notice: String?

    init(url: URL = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent("AppSwitcher/appearance.json")) {
        self.url = url
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        do {
            let record = try JSONDecoder().decode(Record.self, from: Data(contentsOf: url))
            guard record.version == 1 else { throw CocoaError(.fileReadCorruptFile) }
            style = record.style
        } catch {
            notice = "外观配置无法读取，暂用曜黑；重新选择样式可保存修复。"
        }
    }

    @discardableResult
    func select(_ newStyle: OverlayStyle) -> Bool {
        do {
            let data = try JSONEncoder().encode(Record(version: 1, style: newStyle))
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url, options: .atomic)
            style = newStyle
            notice = nil
            return true
        } catch {
            notice = "外观未能保存，已保留原样式；请检查磁盘空间或配置目录权限后重试。"
            return false
        }
    }
}

/// Opaque surfaces from the approved 2026-10-03 material prototypes.
struct OverlayPalette {
    let style: OverlayStyle
    private var light: Bool { style == .porcelain }
    private var gold: Bool { style == .noirGold }
    var panelColors: [Color] {
        (light ? [0xEFF2F4, 0xD2D8DC, 0xC4CCD1] : (gold ? [0x292929, 0x1E1F1F, 0x141515] : [0x333738, 0x222628, 0x181C1E])).map(color)
    }
    var background: Color { panelColors[2] }
    var surface: Color { keyColors(selected: false, hovered: false)[1] }
    var surfaceHover: Color { color(light ? 0xF7FAFC : (gold ? 0x383B33 : 0x51585B)) }
    var topEdge: Color { color(light ? 0xFFFFFF : (gold ? 0xE3C890 : 0xEEF5F7)).opacity(light ? 1 : 0.25) }
    var base: Color { color(light ? 0xAAB7C0 : (gold ? 0x0A0D0C : 0x0C1012)) }
    var emptySurface: Color { color(light ? 0xBDC8CF : (gold ? 0x171B18 : 0x182024)).opacity(0.35) }
    var text: Color { color(light ? 0x25323A : (gold ? 0xF0EDE5 : 0xF4F5F5)) }
    var secondaryText: Color { color(light ? 0x45555F : (gold ? 0xCDC6B6 : 0xC9CDD0)) }
    var mutedText: Color { color(light ? 0x45555F : (gold ? 0xAAA796 : 0xA5B0B7)) }
    var border: Color { color(light ? 0x72848F : (gold ? 0xC4B283 : 0xBDC9CC)).opacity(light ? 0.3 : 0.2) }
    var primary: Color { color(light ? 0x305D75 : (gold ? 0xDDC082 : 0xC9D8DF)) }
    var warning: Color { color(light ? 0x843615 : 0xFFE0B2) }
    var strongBorder: Color { text.opacity(0.65) }
    var panelGradient: LinearGradient { gradient(panelColors) }
    var panelRim: LinearGradient {
        gradient((light ? [0xFFFFFF, 0xB6C0C7, 0x778991, 0xF5FAFB] : (gold ? [0xEAD39B, 0x766747, 0x282923, 0xB99E67] : [0xB4BEC2, 0x444B4F, 0x121618, 0x7B858A])).map(color))
    }
    var innerRim: Color { color(light ? 0x84949F : (gold ? 0xDDC494 : 0xD9E3E5)).opacity(light ? 0.25 : 0.12) }
    var selectionIndicator: Color { color(light ? 0xDCEEF7 : (gold ? 0xDDC082 : 0x3D515C)) }
    func keyText(selected: Bool) -> Color { selected ? color(light ? 0xF8FCFF : (gold ? 0xFFF0BF : 0x151A1D)) : text }
    func keyLetter(selected: Bool) -> Color { selected ? keyText(selected: true) : color(light ? 0x455A68 : (gold ? 0xD8CDB1 : 0xEDF1F3)) }
    func keyColors(selected: Bool, hovered: Bool) -> [Color] {
        if selected { return (light ? [0x596C78, 0x3F505C, 0x253641] : (gold ? [0x37382F, 0x222722, 0x171D19] : [0xF3F5F5, 0xD5DCE0, 0xB8C1C4])).map(color) }
        if hovered { return (light ? [0xFFFFFF, 0xF7FBFD, 0xE8F0F5] : (gold ? [0x45473E, 0x32362E, 0x282D26] : [0x626A6D, 0x485154, 0x353E42])).map(color) }
        return (light ? [0xFFFFFF, 0xFCFDFD, 0xE2E8EC] : (gold ? [0x363735, 0x2C2E2B, 0x272927] : [0x555B5E, 0x393F42, 0x2C3134])).map(color)
    }
    func keyGradient(selected: Bool, hovered: Bool) -> LinearGradient {
        gradient(keyColors(selected: selected, hovered: hovered))
    }
    func keyRim(selected: Bool) -> LinearGradient {
        if selected { return gradient((light ? [0x8B9FAA, 0x263C49, 0x617A88] : (gold ? [0xFFF0BE, 0xBDA063, 0x736238, 0xE4C685] : [0xFFFFFF, 0x89989F])).map(color)) }
        return LinearGradient(colors: [topEdge, border.opacity(0.4), base, border], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
    func keyHighlight(selected: Bool) -> Color { selected && gold ? .black.opacity(0.45) : (light || selected ? .white.opacity(0.8) : topEdge) }
    func keyInset(selected: Bool) -> Color { (light && !selected ? color(0x8FA3B2) : .black).opacity(light ? 0.12 : 0.32) }
    private func gradient(_ colors: [Color]) -> LinearGradient { LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing) }
    private func color(_ hex: UInt32) -> Color {
        Color(red: Double((hex >> 16) & 255) / 255, green: Double((hex >> 8) & 255) / 255, blue: Double(hex & 255) / 255)
    }
}

struct MaterialKeycapStyle: ButtonStyle {
    let style: OverlayStyle
    let selected: Bool
    var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    func makeBody(configuration: Configuration) -> some View {
        let palette = OverlayPalette(style: style)
        let shape = RoundedRectangle(cornerRadius: OverlayTheme.keyRadius, style: .continuous)
        configuration.label
            .background {
                shape.fill(palette.keyGradient(selected: selected, hovered: hovered)
                    .shadow(.inner(color: palette.keyHighlight(selected: selected), radius: selected && style == .noirGold ? 3 : 1, y: 1))
                    .shadow(.inner(color: palette.keyInset(selected: selected), radius: style == .porcelain ? 4 : 1, y: -2)))
            }
            .overlay {
                shape.strokeBorder(palette.keyRim(selected: selected), lineWidth: 1)
            }
            .compositingGroup() // Shadow the solid keycap, not its text and application icon separately.
            .shadow(color: .black.opacity(configuration.isPressed ? 0.08 : (style == .porcelain ? 0.18 : 0.3)), radius: configuration.isPressed ? 0 : 2, y: configuration.isPressed ? 0 : 3)
            .offset(y: configuration.isPressed && !reduceMotion ? style.travel : 0)
            .padding(.horizontal, 1)
            .padding(.top, 1)
            .padding(.bottom, 4)
            .background(palette.base, in: shape)
            .overlay {
                shape.strokeBorder(contrast == .increased ? palette.strongBorder : palette.border.opacity(0.35), lineWidth: 1)
            }
            .overlay(alignment: .bottom) {
                if selected { Capsule().fill(palette.selectionIndicator).frame(width: 20, height: 3).padding(.bottom, 7).accessibilityHidden(true) }
            }
            .contentShape(shape)
            .animation(reduceMotion ? nil : .easeOut(duration: OverlayTheme.hoverDuration), value: hovered)
            .animation(reduceMotion ? nil : .easeOut(duration: configuration.isPressed ? 0.06 : 0.15), value: configuration.isPressed)
    }
}
