#if os(macOS)
import SwiftUI

/// Typography tokens mirrored from the iMac Stitch design system.
enum WorkbenchTypography {
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        Font.custom("Epilogue", size: size, relativeTo: .largeTitle).weight(weight)
    }
    static func ui(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Font.custom("Geist", size: size, relativeTo: .body).weight(weight)
    }
    static func mono(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        Font.custom("Geist Mono", size: size, relativeTo: .body).weight(weight)
    }
}
#endif
