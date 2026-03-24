import SwiftUI

enum AppTheme {
    static func backgroundGradient(for scheme: ColorScheme) -> LinearGradient {
        LinearGradient(
            colors: [surfaceStart(for: scheme), surfaceMid(for: scheme), surfaceEnd(for: scheme)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static func primary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x8AB4F8) : Color(hex: 0x0057D8)
    }

    static func onPrimary(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x06214A) : .white
    }

    static func primaryContainer(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x1E3A66) : Color(hex: 0xD8E6FF)
    }

    static func onPrimaryContainer(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xD9E8FF) : Color(hex: 0x0E2D63)
    }

    static func surfaceStart(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x0D1624) : Color(hex: 0xF6FAFF)
    }

    static func surfaceMid(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x101B2B) : Color(hex: 0xEDF4FF)
    }

    static func surfaceEnd(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x122034) : Color(hex: 0xE8F1FF)
    }

    static func surfaceCard(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x172338) : Color(hex: 0xFDFEFF)
    }

    static func onSurface(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xE7EEF9) : Color(hex: 0x0F172A)
    }

    static func onSurfaceVariant(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0xB7C5DB) : Color(hex: 0x334155)
    }

    static func outline(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x3D5678) : Color(hex: 0xAFC2DE)
    }

    static func primaryRipple(for scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(hex: 0x8AB4F8, alpha: 0.2) : Color(hex: 0x0057D8, alpha: 0.2)
    }
}

extension Color {
    init(hex: UInt32, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}
