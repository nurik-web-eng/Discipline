import SwiftUI

/// Дизайн-система: тёмная тема, плотные отступы, высокий контраст.
enum Theme {

    // MARK: - Поверхности

    static let background = Color(red: 0.043, green: 0.051, blue: 0.063)   // #0B0D10
    static let surface = Color(red: 0.082, green: 0.094, blue: 0.114)      // #15181D
    static let surfaceHigh = Color(red: 0.110, green: 0.125, blue: 0.153)  // #1C2027
    static let border = Color.white.opacity(0.07)

    // MARK: - Текст и акцент

    static let text = Color.white.opacity(0.94)
    static let muted = Color.white.opacity(0.52)
    static let accent = Color(red: 0.184, green: 0.749, blue: 0.443)       // #2FBF71

    // MARK: - Ритуалы

    static let eat = Color(red: 0.961, green: 0.647, blue: 0.141)          // #F5A524
    static let pray = Color(red: 0.298, green: 0.553, blue: 1.0)           // #4C8DFF
    static let train = Color(red: 1.0, green: 0.361, blue: 0.478)          // #FF5C7A
    static let sleep = Color(red: 0.486, green: 0.424, blue: 0.965)        // #7C6CF6
    static let study = Color(red: 0.659, green: 0.333, blue: 0.969)        // #A855F7
    static let work = Color(red: 0.133, green: 0.722, blue: 0.812)         // #22B8CF
    static let reflect = Color(red: 0.184, green: 0.749, blue: 0.443)      // #2FBF71
    static let warning = Color(red: 0.961, green: 0.620, blue: 0.043)      // #F59E0B

    // MARK: - Метрики

    static let radius: CGFloat = 14
    static let tileRadius: CGFloat = 16
    static let padding: CGFloat = 12
    static let gap: CGFloat = 8

    static func color(for ritual: RitualType) -> Color {
        switch ritual {
        case .eat: return eat
        case .pray: return pray
        case .train: return train
        case .sleep: return sleep
        case .study: return study
        case .work: return work
        case .repeatRitual: return reflect
        }
    }
}

// MARK: - Карточка

struct SurfaceCard: ViewModifier {
    var tint: Color = Theme.surface

    func body(content: Content) -> some View {
        content
            .padding(Theme.padding)
            .background(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .fill(tint)
            )
            .overlay(
                RoundedRectangle(cornerRadius: Theme.radius, style: .continuous)
                    .stroke(Theme.border, lineWidth: 1)
            )
    }
}

// MARK: - Мелкие элементы

struct ChipLabel: View {
    let text: String
    var tint: Color = Theme.muted

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(tint.opacity(0.14), in: Capsule())
    }
}

struct IconBadge: View {
    let systemName: String
    let tint: Color
    var size: CGFloat = 28

    var body: some View {
        Image(systemName: systemName)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

/// Тонкая полоса прогресса вместо системного ProgressView — компактнее.
struct ThinProgress: View {
    let value: Double
    var tint: Color = Theme.accent

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, value)) * proxy.size.width)
            }
        }
        .frame(height: 4)
    }
}

extension View {
    func surfaceCard(_ tint: Color = Theme.surface) -> some View {
        modifier(SurfaceCard(tint: tint))
    }

    func screenBackground() -> some View {
        background(Theme.background.ignoresSafeArea())
    }
}

// MARK: - Кнопка «добавить» строкой

struct AddRowButton: View {
    let title: String
    var icon: String = "plus"
    var tint: Color = Theme.accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                Text(title)
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundStyle(tint)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// Главная кнопка внизу экрана.
struct PrimaryButton: View {
    let title: String
    var tint: Color = Theme.accent
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(tint.opacity(enabled ? 1 : 0.35), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }
}
