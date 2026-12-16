import AppKit
import SwiftUI

@main
struct FrontPagesApp: App {
    // Plain `let`: App is created once. (SwiftUI's @State is a macro needing Xcode's plugin; we build with SwiftPM.)
    private let model = AppModel()
    private let menuBarIcon: NSImage? = Self.loadMenuBarIcon()

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model)
        } label: {
            if let icon = menuBarIcon {
                Image(nsImage: icon)
                    .renderingMode(.original)
            } else {
                Image(systemName: "newspaper")
            }
        }

        Window("FrontPages Settings", id: "settings") {
            SettingsView(model: model)
        }
        .windowResizability(.contentMinSize)
    }

    private static func loadMenuBarIcon() -> NSImage? {
        let source = Bundle.main.url(forResource: "AppIcon", withExtension: "icns")
            .flatMap(NSImage.init(contentsOf:))
            ?? NSImage(named: "AppIcon")
        guard let source else { return nil }

        var proposedRect = NSRect(x: 0, y: 0, width: 1024, height: 1024)
        guard let fullCG = source.cgImage(forProposedRect: &proposedRect, context: nil, hints: nil) else {
            return nil
        }

        // Crop out the transparent padding around the rounded-square artwork (visible art is ~100..923 of 1024).
        let side = min(fullCG.width, fullCG.height)
        let inset = CGFloat(side) * (100.0 / 1024.0)
        let cropSide = CGFloat(side) - 2 * inset
        let cropRect = CGRect(
            x: (CGFloat(fullCG.width) - cropSide) / 2,
            y: (CGFloat(fullCG.height) - cropSide) / 2,
            width: cropSide,
            height: cropSide
        ).integral
        guard cropRect.width > 0, cropRect.height > 0, let cropped = fullCG.cropping(to: cropRect) else {
            return nil
        }

        let pointSize: CGFloat = 18
        let targetSize = NSSize(width: pointSize, height: pointSize)
        let result = NSImage(size: targetSize)
        let colorSpace = CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB()

        for scale in [1, 2] {
            let pixels = Int(pointSize) * scale
            guard let ctx = CGContext(
                data: nil,
                width: pixels,
                height: pixels,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { continue }
            ctx.interpolationQuality = .high
            ctx.draw(cropped, in: CGRect(x: 0, y: 0, width: pixels, height: pixels))
            if let scaled = ctx.makeImage() {
                let rep = NSBitmapImageRep(cgImage: scaled)
                rep.size = targetSize
                result.addRepresentation(rep)
            }
        }

        guard !result.representations.isEmpty else { return nil }
        result.isTemplate = false
        return result
    }
}

struct MenuContent: View {
    @Bindable var model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Text(model.status)
        Divider()
        Button("Download Now") { model.runNow() }.disabled(model.isRunning)
        Button("Open FrontPages Folder") { model.openFolder() }
        Button("Settings…") {
            openWindow(id: "settings")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut(",")
        Divider()
        Button("Quit FrontPages") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
