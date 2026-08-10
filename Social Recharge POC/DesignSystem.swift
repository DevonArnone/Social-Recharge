import SwiftUI
import UIKit

enum RechargeTheme {
    static let canvas = adaptive(
        light: UIColor(red: 0.957, green: 0.937, blue: 0.902, alpha: 1),
        dark: UIColor(red: 0.090, green: 0.086, blue: 0.078, alpha: 1)
    )

    static let surface = adaptive(
        light: UIColor(red: 1.000, green: 0.992, blue: 0.976, alpha: 1),
        dark: UIColor(red: 0.133, green: 0.125, blue: 0.114, alpha: 1)
    )

    static let field = adaptive(
        light: UIColor(red: 0.969, green: 0.945, blue: 0.910, alpha: 1),
        dark: UIColor(red: 0.173, green: 0.157, blue: 0.141, alpha: 1)
    )

    static let ink = adaptive(
        light: UIColor(red: 0.161, green: 0.141, blue: 0.122, alpha: 1),
        dark: UIColor(red: 0.953, green: 0.929, blue: 0.894, alpha: 1)
    )

    static let secondaryInk = adaptive(
        light: UIColor(red: 0.431, green: 0.396, blue: 0.357, alpha: 1),
        dark: UIColor(red: 0.718, green: 0.678, blue: 0.631, alpha: 1)
    )

    static let rule = adaptive(
        light: UIColor(red: 0.855, green: 0.820, blue: 0.773, alpha: 1),
        dark: UIColor(red: 0.239, green: 0.220, blue: 0.196, alpha: 1)
    )

    static let accent = adaptive(
        light: UIColor(red: 0.675, green: 0.306, blue: 0.220, alpha: 1),
        dark: UIColor(red: 0.890, green: 0.522, blue: 0.420, alpha: 1)
    )

    static let sage = adaptive(
        light: UIColor(red: 0.337, green: 0.435, blue: 0.333, alpha: 1),
        dark: UIColor(red: 0.576, green: 0.678, blue: 0.561, alpha: 1)
    )

    static let ochre = adaptive(
        light: UIColor(red: 0.569, green: 0.412, blue: 0.149, alpha: 1),
        dark: UIColor(red: 0.812, green: 0.651, blue: 0.333, alpha: 1)
    )

    static let slate = adaptive(
        light: UIColor(red: 0.337, green: 0.392, blue: 0.431, alpha: 1),
        dark: UIColor(red: 0.616, green: 0.690, blue: 0.733, alpha: 1)
    )

    static let maxContentWidth: CGFloat = 720
    static let pagePadding: CGFloat = 20

    private static func adaptive(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { traits in
            traits.userInterfaceStyle == .dark ? dark : light
        })
    }
}

extension Category {
    var themeColor: Color {
        switch self {
        case .friend:
            RechargeTheme.accent
        case .family:
            RechargeTheme.sage
        case .work:
            RechargeTheme.ochre
        case .acquaintance:
            RechargeTheme.slate
        }
    }

    var systemImage: String {
        switch self {
        case .friend:
            "person.2.fill"
        case .family:
            "house.fill"
        case .work:
            "briefcase.fill"
        case .acquaintance:
            "person.crop.circle"
        }
    }
}

struct InitialsBadge: View {
    let person: Person
    var size: CGFloat = 50

    var body: some View {
        Text(person.initials)
            .font(.system(size: size * 0.31, weight: .semibold, design: .rounded))
            .foregroundStyle(person.category.themeColor)
            .frame(width: size, height: size)
            .background(person.category.themeColor.opacity(0.12), in: Circle())
            .overlay {
                Circle()
                    .stroke(person.category.themeColor.opacity(0.24), lineWidth: 1)
            }
            .accessibilityHidden(true)
    }
}

struct EditorialPanel<Content: View>: View {
    @ViewBuilder let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RechargeTheme.surface, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(RechargeTheme.rule.opacity(0.7), lineWidth: 1)
        }
    }
}

struct EditorialSectionTitle: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .tracking(1.15)
            .foregroundStyle(RechargeTheme.secondaryInk)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }
}

struct RechargePrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(minHeight: 50)
            .padding(.horizontal, 18)
            .background(
                RechargeTheme.accent.opacity(configuration.isPressed ? 0.78 : 1),
                in: RoundedRectangle(cornerRadius: 13)
            )
            .opacity(isEnabled ? 1 : 0.42)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}
