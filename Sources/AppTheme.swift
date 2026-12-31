import AppKit
import SwiftUI

enum AppTheme {
    enum Background {
        static let base = NSColor(red: 9/255, green: 11/255, blue: 17/255, alpha: 1)
        static let surface = NSColor(red: 16/255, green: 21/255, blue: 31/255, alpha: 1)
        static let raised = NSColor(red: 25/255, green: 32/255, blue: 46/255, alpha: 1)
        static let prominent = NSColor(red: 37/255, green: 46/255, blue: 63/255, alpha: 1)

        static var baseColor: Color { Color(base) }
        static var surfaceColor: Color { Color(surface) }
        static var raisedColor: Color { Color(raised) }
        static var prominentColor: Color { Color(prominent) }
    }

    enum Border {
        static let primary = NSColor.white.withAlphaComponent(0.12)
        static let subtle = NSColor.white.withAlphaComponent(0.08)
        static var primaryColor: Color { Color(primary) }
        static var subtleColor: Color { Color(subtle) }
    }

    enum Accent {
        static let selection = Color(red: 0.27, green: 0.86, blue: 1.0)
        static let timecode = Color(red: 0.49, green: 0.84, blue: 1)
        static let primary = Color(red: 0.89, green: 0.94, blue: 1)
        static let violet = Color(red: 0.64, green: 0.35, blue: 1)
        static let pink = Color(red: 0.99, green: 0.29, blue: 0.63)
        static let amber = Color(red: 1, green: 0.68, blue: 0.28)
        static let lime = Color(red: 0.66, green: 0.94, blue: 0.38)
        static let spectrum = [violet, selection, Color(red: 0.3, green: 0.95, blue: 0.66), lime, amber, pink]
        static let action = LinearGradient(colors: [pink, violet, selection], startPoint: .leading, endPoint: .trailing)
    }

    enum Text {
        static let primary = NSColor.white.withAlphaComponent(0.96)
        static let secondary = NSColor.white.withAlphaComponent(0.70)
        static let tertiary = NSColor.white.withAlphaComponent(0.50)
        static var primaryColor: Color { Color(primary) }
        static var secondaryColor: Color { Color(secondary) }
        static var tertiaryColor: Color { Color(tertiary) }
    }

    enum Radius {
        static let sm: CGFloat = 6
        static let md: CGFloat = 10
    }

    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 6
        static let md: CGFloat = 10
        static let lg: CGFloat = 14
        static let xl: CGFloat = 20
    }
}

struct CutPanel: InsettableShape {
    var cut: CGFloat = 7
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let box = rect.insetBy(dx: insetAmount, dy: insetAmount)
        let amount = min(cut, box.width / 2, box.height / 2)
        let corners = [
            CGPoint(x: box.minX + amount, y: box.minY), CGPoint(x: box.maxX - amount, y: box.minY),
            CGPoint(x: box.maxX, y: box.minY + amount), CGPoint(x: box.maxX, y: box.maxY - amount),
            CGPoint(x: box.maxX - amount, y: box.maxY), CGPoint(x: box.minX + amount, y: box.maxY),
            CGPoint(x: box.minX, y: box.maxY - amount), CGPoint(x: box.minX, y: box.minY + amount)
        ]
        return Path { path in
            path.addLines(corners)
            path.closeSubpath()
        }
    }

    func inset(by amount: CGFloat) -> CutPanel {
        CutPanel(cut: cut, insetAmount: insetAmount + amount)
    }
}

struct StudioBackdrop: View {
    var body: some View {
        Canvas { context, size in
            var lines = Path()
            for x in stride(from: -size.height, through: size.width, by: 6) {
                lines.move(to: CGPoint(x: x, y: size.height))
                lines.addLine(to: CGPoint(x: x + size.height, y: 0))
            }
            context.stroke(lines, with: .color(AppTheme.Accent.selection.opacity(0.05)), lineWidth: 0.65)
        }
        .background(AppTheme.Background.baseColor)
        .allowsHitTesting(false)
    }
}

struct PanelChrome: ViewModifier {
    var colors: [Color]
    var cut: CGFloat = 7
    var focused: Bool = false

    func body(content: Content) -> some View {
        let shape = CutPanel(cut: cut)
        content
            .frame(minWidth: 0, maxWidth: .infinity, minHeight: 0, maxHeight: .infinity)
            .background(
                LinearGradient(
                    colors: [AppTheme.Background.raisedColor, AppTheme.Background.surfaceColor],
                    startPoint: .top,
                    endPoint: .bottom
                ),
                in: shape
            )
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(
                    LinearGradient(colors: colors.map { $0.opacity(focused ? 0.94 : 0.58) },
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: focused ? 1.25 : 1
                )
                .allowsHitTesting(false)
            }
            .shadow(color: colors[0].opacity(focused ? 0.18 : 0.09), radius: 7)
    }
}

extension View {
    func panelChrome(_ colors: [Color] = [AppTheme.Accent.selection, AppTheme.Border.primaryColor, AppTheme.Accent.violet],
                     cut: CGFloat = 7,
                     focused: Bool = false) -> some View {
        modifier(PanelChrome(colors: colors, cut: cut, focused: focused))
    }
}

struct PanelHeader: View {
    let icon: String
    let title: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(AppTheme.Accent.selection)
            Text(title)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .textCase(.uppercase)
                .tracking(0.6)
                .foregroundStyle(AppTheme.Text.primaryColor)
            Spacer()
        }
        .padding(.horizontal, 14)
        .frame(height: 34)
        .background(AppTheme.Background.raisedColor)
        .overlay(alignment: .bottom) {
            Rectangle().fill(AppTheme.Border.subtleColor).frame(height: 0.5)
        }
    }
}

struct StudioButtonStyle: ButtonStyle {
    var prominent = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 10)
            .frame(minHeight: 29)
            .foregroundStyle(prominent ? AppTheme.Background.baseColor : AppTheme.Accent.primary)
            .background {
                let shape = RoundedRectangle(cornerRadius: 5)
                if prominent {
                    shape.fill(AppTheme.Accent.action)
                } else {
                    shape.fill(AppTheme.Background.raisedColor)
                        .overlay(shape.strokeBorder(AppTheme.Border.primaryColor))
                }
            }
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

struct WorkspaceChip: View {
    let title: String
    let icon: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(title)
            }
            .font(.system(size: 11, weight: .semibold, design: .monospaced))
            .padding(.horizontal, 10)
            .frame(height: 28)
            .foregroundStyle(selected ? AppTheme.Background.baseColor : AppTheme.Text.secondaryColor)
            .background {
                let shape = RoundedRectangle(cornerRadius: 5)
                if selected {
                    shape.fill(AppTheme.Accent.action)
                } else {
                    shape.fill(AppTheme.Background.raisedColor)
                        .overlay(shape.strokeBorder(AppTheme.Border.primaryColor))
                }
            }
        }
        .buttonStyle(.plain)
    }
}
