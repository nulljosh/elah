import SwiftUI

/// The colours of linked verses, picked in Reading Settings. Each set runs from a nearby link to one across the Bible.
/// The map and the icon keep the arc palette; only the links in the text and the cross reference list follow this.
enum LinkColours: String, CaseIterable, Identifiable {
    case arc, blue, forest, berry, own
    var id: String { rawValue }

    var name: LocalizedStringKey {
        switch self {
        case .arc: "Elah"
        case .blue: "Blue"
        case .forest: "Forest"
        case .berry: "Berry"
        case .own: "My own"
        }
    }

    static let ownNear = 0xd0612f, ownFar = 0x1745a8

    func stops(dark: Bool, near: Int = ownNear, far: Int = ownFar) -> [UInt32] {
        switch self {
        case .arc: dark ? Theme.arcDark : Theme.arcLight
        case .blue: dark ? [0x7fd4f0, 0x6ea8ff, 0xa9b4ff] : [0x1c87b0, 0x1f5fd0, 0x2b2f9e]
        case .forest: dark ? [0xb5d96b, 0x6fd08c, 0x57c7bd] : [0x5f8a1c, 0x1f7d47, 0x0f6b6e]
        case .berry: dark ? [0xff9db0, 0xf08ad0, 0xb79bff] : [0xc9304f, 0xa82a86, 0x5f3bb0]
        case .own: [near, far].map { dark ? Self.lifted(UInt32($0)) : UInt32($0) }
        }
    }

    /// Dark mode colours the words themselves, so a dark pick is mixed with white until it reads at 4.5:1 on the dark page.
    static func lifted(_ hex: UInt32) -> UInt32 {
        var c = hex
        for _ in 0..<20 where contrast(c, 0x0f1012) < 4.5 {
            c = [16, 8, 0].reduce(0) { out, shift in
                let v = Double(c >> UInt32(shift) & 0xff)
                return out | UInt32(min(255, (v + (255 - v) * 0.12).rounded(.up))) << UInt32(shift)
            }
        }
        return c
    }

    /// WCAG contrast between two colours.
    static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        func light(_ hex: UInt32) -> Double {
            func channel(_ shift: UInt32) -> Double {
                let v = Double(hex >> shift & 0xff) / 255
                return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
        }
        let x = light(a), y = light(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}

/// Reads the stored choice, so every view that draws a link changes the moment the setting does.
@propertyWrapper struct LinkPalette: DynamicProperty {
    @AppStorage("linkColours") private var set = LinkColours.arc
    @AppStorage("linkNear") private var near = LinkColours.ownNear
    @AppStorage("linkFar") private var far = LinkColours.ownFar
    /// A link's colour by how far it reaches, 0 to 1, and whether the page is dark.
    var wrappedValue: (Double, Bool) -> Color {
        let set = set, near = near, far = far
        return { t, dark in Theme.blend(set.stops(dark: dark, near: near, far: far), t) }
    }
}

/// The picker inside Reading Settings: the sets, two colour wells for "My own", and a strip showing the result.
struct LinkColourPicker: View {
    @AppStorage("linkColours") private var set = LinkColours.arc
    @AppStorage("linkNear") private var near = LinkColours.ownNear
    @AppStorage("linkFar") private var far = LinkColours.ownFar
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Link colours", selection: $set) { ForEach(LinkColours.allCases) { Text($0.name).tag($0) } }
            LinearGradient(colors: set.stops(dark: scheme == .dark, near: near, far: far).map { Color(hex: $0) }, startPoint: .leading, endPoint: .trailing)
                .frame(height: 8).clipShape(Capsule()).accessibilityHidden(true)
            HStack {
                Text("Nearby")
                Spacer()
                Text("Across the Bible")
            }
            .font(.caption).foregroundStyle(Theme.secondary)
            if set == .own {
                ColorPicker("Nearby links", selection: well($near), supportsOpacity: false)
                ColorPicker("Far links", selection: well($far), supportsOpacity: false)
            }
        }
    }

    private func well(_ hex: Binding<Int>) -> Binding<Color> {
        Binding(get: { Color(hex: UInt32(hex.wrappedValue)) }, set: { hex.wrappedValue = $0.hex ?? hex.wrappedValue })
    }
}

extension Color {
    /// 0xRRGGBB in sRGB, for storing a picked colour.
    var hex: Int? {
        #if os(iOS)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: nil) else { return nil }
        #else
        guard let c = NSColor(self).usingColorSpace(.sRGB) else { return nil }
        let r = c.redComponent, g = c.greenComponent, b = c.blueComponent
        #endif
        return [r, g, b].reduce(0) { $0 << 8 | Int((min(1, max(0, $1)) * 255).rounded()) }
    }
}
