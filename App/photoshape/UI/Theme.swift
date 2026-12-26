import SwiftUI

/// The look of the app: the seventies stripes (spec 08 Hikâye 5, 2026-12-26). Screens to read are cream paper with
/// dark ink; screens to look at a photo (camera, review) stay dark, so the light around it does not mislead the eye.
extension Color {
    /// #F7BD45, on dark grounds only: about 10:1 on `night`. The third stripe.
    static let accent = Color(red: 0.969, green: 0.741, blue: 0.271)
    /// #A8321A, the accent on cream: about 5.6:1 there.
    static let rust = Color(red: 0.659, green: 0.196, blue: 0.102)
    /// #F6E8CD: the paper.
    static let cream = Color(red: 0.965, green: 0.910, blue: 0.804)
    /// #ECD6AE: boxes on the paper.
    static let sand = Color(red: 0.925, green: 0.839, blue: 0.682)
    /// #FFFAF0: the white edge of a printed photo.
    static let print = Color(red: 1.0, green: 0.980, blue: 0.941)
    /// #2E1C13: text on the paper.
    static let ink = Color(red: 0.180, green: 0.110, blue: 0.075)
    /// Quieter text on the paper, still above 4.5:1 on `sand`.
    static let inkSoft = Color.ink.opacity(0.76)
    /// #241711: the ground of the dark screens.
    static let night = Color(red: 0.141, green: 0.090, blue: 0.067)
    /// #3B271D: buttons on the dark ground.
    static let bark = Color(red: 0.231, green: 0.153, blue: 0.114)

    /// Red, orange, yellow, green: from the outside in.
    static let stripes = [Color(red: 0.851, green: 0.282, blue: 0.169), Color(red: 0.941, green: 0.529, blue: 0.165),
                          accent, Color(red: 0.290, green: 0.612, blue: 0.565)]
}

extension ShapeStyle where Self == Color {
    static var accent: Color { Color.accent }
}

extension Font {
    /// Big titles: Fraunces Black (SIL OFL, Fonts/Fraunces-OFL.txt), a soft seventies serif. Grows with Dynamic Type.
    static func display(_ style: Font.TextStyle) -> Font {
        let size: CGFloat = switch style {
        case .largeTitle: 33
        case .title: 27
        case .title2: 24
        default: 20
        }
        return .custom("Fraunces-72ptSuperSoftBlackNonWonky", size: size, relativeTo: style)
    }
}

/// The four stripes as a straight band.
struct StripeBand: View {
    var thickness: CGFloat = 7
    var body: some View {
        VStack(spacing: 0) {
            ForEach(Color.stripes.indices, id: \.self) { Color.stripes[$0].frame(height: thickness) }
        }
        .accessibilityHidden(true)
    }
}

/// The four stripes turning around the top right corner of the first screen.
struct StripeCorner: View {
    var body: some View {
        ZStack {
            ForEach(Color.stripes.indices, id: \.self) { i in
                Circle().strokeBorder(Color.stripes[i], lineWidth: 17).padding(CGFloat(i) * 17)
            }
        }
        .frame(width: 317, height: 317)
        .offset(x: 158.5, y: -158.5)
        .accessibilityHidden(true)
    }
}

/// The app's name as it is written on its screens.
struct Wordmark: View {
    var body: some View {
        Text(verbatim: "photoshape").displayFont(.title2).dynamicTypeSize(...DynamicTypeSize.xLarge)
            .accessibilityHidden(true)
    }
}

extension View {
    /// A big title. The screens' rounded system design would replace the title font, so it is switched off here.
    func displayFont(_ style: Font.TextStyle) -> some View { font(.display(style)).fontDesign(nil) }

    /// The white edge of a printed photo, wider at the bottom.
    func printed(edge: CGFloat = 7, bottom: CGFloat = 22) -> some View {
        padding(EdgeInsets(top: edge, leading: edge, bottom: bottom, trailing: edge))
            .background(Color.print, in: RoundedRectangle(cornerRadius: 3))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
    }

    /// The main button of a screen.
    func mainButton(onDark: Bool = false) -> some View {
        font(.headline).frame(maxWidth: .infinity).padding(.vertical, 15)
            .background(onDark ? Color.cream : Color.ink, in: Capsule())
            .foregroundStyle(onDark ? Color.ink : Color.cream)
    }

    /// A screen to read: ink on cream.
    func paperScreen() -> some View {
        toolbarBackground(Color.cream, for: .navigationBar).toolbarBackgroundVisibility(.visible, for: .navigationBar)
            .foregroundStyle(Color.ink).tint(Color.rust).fontDesign(.rounded).preferredColorScheme(.light)
    }
}
