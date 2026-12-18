import SwiftUI
import UIKit

/// The Discover palette, shared by native screens and the WebKit reader.
enum LanReadColors {
    static let paper = color(light: 0xF7F1E6, dark: 0x0A0F18)
    static let surface = color(light: 0xFFFAF1, dark: 0x151E2F)
    static let ink = color(light: 0x221E19, dark: 0xF1ECE3)
    static let secondary = color(light: 0x625A50, dark: 0xAAB1BD)
    static let accent = color(light: 0x784B1E, dark: 0xE8B56A)
    static let selection = color(light: 0xEEE2CE, dark: 0x2B3040)
    static let rule = ink.opacity(0.16)
    static let success = color(light: 0x426047, dark: 0xA6C8A7)
    static let warning = color(light: 0x914622, dark: 0xF1AA82)

    private static func color(light: Int, dark: Int) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }

    // Resolve explicitly because reader HTML can be prepared off the main thread.
    static func css(_ color: Color, isDark: Bool) -> String {
        let traits = UITraitCollection(userInterfaceStyle: isDark ? .dark : .light)
        let resolved = UIColor(color).resolvedColor(with: traits)
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: nil)
        return String(format: "#%02X%02X%02X", Int((red * 255).rounded()),
                      Int((green * 255).rounded()), Int((blue * 255).rounded()))
    }
}

extension View {
    func lanReadPage() -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(LanReadColors.ink, LanReadColors.secondary)
            .tint(LanReadColors.accent)
            .background(LanReadColors.paper.ignoresSafeArea())
    }

    func lanReadControlSurface() -> some View {
        let shape = RoundedRectangle(cornerRadius: 10)
        return background(LanReadColors.surface, in: shape)
            .overlay { shape.strokeBorder(LanReadColors.rule, lineWidth: 0.7) }
    }

    func lanReadList() -> some View {
        scrollContentBackground(.hidden)
            .lanReadPage()
    }
}
