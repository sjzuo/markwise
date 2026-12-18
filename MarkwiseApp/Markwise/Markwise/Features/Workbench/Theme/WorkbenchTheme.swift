#if os(macOS)
import SwiftUI

/// Native color tokens shared by the macOS workbench surfaces.
/// Values mirror the latest iMac Stitch design-system file.
enum WorkbenchTheme {
    struct Palette {
        let appBackground: Color
        let libraryRail: Color
        let fileTree: Color
        let documentCanvas: Color
        let inspector: Color
        let primaryInk: Color
        let secondaryInk: Color
        let mutedInk: Color
        let selection: Color
        let divider: Color
        let codeSurface: Color
    }

    static func palette(for colorScheme: ColorScheme) -> Palette {
        if colorScheme == .dark {
            return Palette(
                appBackground: Color(hex: 0x111111),
                libraryRail: Color(hex: 0x0D0D0E),
                fileTree: Color(hex: 0x151515),
                documentCanvas: Color(hex: 0x171717),
                inspector: Color(hex: 0x111111),
                primaryInk: Color(hex: 0xF5F5F5),
                secondaryInk: Color(hex: 0xA3A3A3),
                mutedInk: Color(hex: 0x6E6E6E),
                selection: Color(hex: 0x2A2A2A),
                divider: Color(hex: 0x262626),
                codeSurface: Color(hex: 0x121212)
            )
        }

        return Palette(
            appBackground: Color(hex: 0xF7F7F7),
            libraryRail: Color(hex: 0xEFEFEF),
            fileTree: Color(hex: 0xF3F3F3),
            documentCanvas: Color.white,
            inspector: Color(hex: 0xF7F7F7),
            primaryInk: Color(hex: 0x111111),
            secondaryInk: Color(hex: 0x555555),
            mutedInk: Color(hex: 0x8E8E93),
            selection: Color(hex: 0xE6E6E6),
            divider: Color(hex: 0xE2E2E2),
            codeSurface: Color(hex: 0xF4F4F4)
        )
    }

    static let compactCornerRadius: CGFloat = 6
    static let controlCornerRadius: CGFloat = 8
    static let floatingCornerRadius: CGFloat = 12

    static let spacing: [CGFloat] = [4, 8, 12, 16, 24, 32, 48]
}

private extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

#endif
