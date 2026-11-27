import SwiftUI

/// The app's one accent (spec 08 Hikâye 5): a warm amber in place of the system camera's yellow.
/// #FFB46B on black is about 11:1, on the card's dark gray above 8:1.
extension Color {
    static let accent = Color(red: 1.0, green: 0.706, blue: 0.42)
}

extension ShapeStyle where Self == Color {
    static var accent: Color { Color.accent }
}

extension Font {
    /// Big titles in the system serif (New York); no font file is bundled (Hikâye 5.2).
    static func display(_ style: Font.TextStyle) -> Font { .system(style, design: .serif) }
}
