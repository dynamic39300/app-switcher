import AppKit

// Only export public bundle artwork from fixed examples; never enumerate running apps or windows.
let destination = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: true)
let examples: [(String, String)] = [
    ("chrome", "/Applications/Google Chrome.app"),
    ("chatgpt", "/Applications/ChatGPT.app"),
    ("notion", "/Applications/Notion.app"),
    ("wechat", "/Applications/微信.app"),
    ("spotify", "/Applications/Spotify.app"),
    ("finder", "/System/Library/CoreServices/Finder.app"),
    ("terminal", "/System/Applications/Utilities/Terminal.app"),
    ("calendar", "/System/Applications/Calendar.app"),
    ("notes", "/System/Applications/Notes.app"),
    ("safari", "/System/Volumes/Preboot/Cryptexes/App/System/Applications/Safari.app"),
    ("mail", "/System/Applications/Mail.app"),
    ("photos", "/System/Applications/Photos.app")
]
for (name, path) in examples {
    guard FileManager.default.fileExists(atPath: path) else {
        print("Missing fixed example: \(name)")
        exit(1)
    }
    let icon = NSWorkspace.shared.icon(forFile: path)
    let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 128, pixelsHigh: 128,
                                 bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true,
                                 isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmap)
    icon.draw(in: NSRect(x: 0, y: 0, width: 128, height: 128))
    NSGraphicsContext.restoreGraphicsState()
    try bitmap.representation(using: .png, properties: [:])!.write(to: destination.appendingPathComponent("\(name).png"))
    print("Exported \(name)")
}
