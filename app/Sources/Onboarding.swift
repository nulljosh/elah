import SwiftUI

/// First launch: a three-step walkthrough card at the top of the reader, over the real chapter. Skip or step through.
struct Walkthrough: View {
    let done: () -> Void
    @State private var step = 0
    @ObservedObject private var pro = ProStore.shared
    /// The coloured verses and the Map are Pro, so the card only points at what this reader can touch.
    private var steps: [(icon: String, title: LocalizedStringKey, body: LocalizedStringKey)] {
        let hold: (String, LocalizedStringKey, LocalizedStringKey) = ("hand.tap", "Press and hold a verse", "Highlight it, bookmark it, add a note or share it as an image.")
        guard pro.isPro else { return [hold, ("headphones", "Listen to any chapter", "The headphones read it aloud and outline the verse they are on.")] }
        return [("link", "Tap a coloured verse", "Gold links nearby, blue links across the Bible. Tap one to jump there."), hold,
                ("rainbow", "Listen, or open the Map", "The headphones read the chapter aloud. The Map tab draws every cross reference in the Bible as arcs.")]
    }

    var body: some View {
        let s = steps[min(step, steps.count - 1)]
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                HStack(spacing: 6) {
                    ForEach(steps.indices, id: \.self) { i in
                        Capsule().fill(i == step ? Theme.accent : Theme.secondary.opacity(0.3)).frame(width: i == step ? 18 : 6, height: 6)
                    }
                }
                .accessibilityHidden(true)
                Spacer()
                Button("Skip", action: done).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.accent)
                    .frame(minWidth: 44, minHeight: 44).contentShape(Rectangle()).buttonStyle(.plain)
            }
            .padding(.top, -10)
            featureRow(s.icon, s.title, s.body)
            if step == 0 && pro.isPro { ArcKey().padding(.leading, 52) }
            Button {
                if step + 1 < steps.count { withAnimation(.easeInOut(duration: 0.2)) { step += 1 } } else { done() }
            } label: {
                Text(step + 1 < steps.count ? "Next" : "Start Reading").font(.headline).frame(maxWidth: .infinity).frame(height: Theme.control).contentShape(Capsule())
            }
            .buttonStyle(.plain).foregroundStyle(.white).background(Theme.button, in: Capsule())
        }
        .padding(20)
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Welcome to Elah, step \(step + 1) of \(steps.count)")
    }
}

/// After an update: a small card at the bottom of the screen, not a full page.
struct WhatsNew: View {
    let version: String
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("What's New").font(Theme.sans(22, .bold, relativeTo: .title2))
                Text(version).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.secondary)
                Spacer()
                Button(action: done) { Image(systemName: "xmark").font(.subheadline.weight(.semibold)).frame(width: 44, height: 44) }
                    .buttonStyle(.plain).foregroundStyle(Theme.secondary).accessibilityLabel("Close")
            }
            .padding(.top, -10)
            featureRow("photo", "Pictures of the story", "Doré's engravings, each at the verse it shows. See them all on Today.")
            featureRow("link", "Every verse is a link", "Coloured by its strongest cross reference. Tap to jump, then walk back.")
            ArcKey().padding(.leading, 52)
            featureRow("building.columns", "Witnesses", "Sources outside the Bible beside the verses they speak to.")
            Button(action: done) {
                Text("Continue").font(.headline).frame(maxWidth: .infinity).frame(height: Theme.control).contentShape(Capsule())
            }
            .buttonStyle(.plain).foregroundStyle(.white).background(Theme.button, in: Capsule())
            .keyboardShortcut(.defaultAction)
        }
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .frame(maxWidth: 440)
        .padding(.horizontal, 16).padding(.bottom, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
    }
}

func featureRow(_ icon: String, _ title: LocalizedStringKey, _ body: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent).frame(width: 36).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(body).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
}

/// The link colours as a key: the five arc stops, nearby to across the Bible. Discrete dots, since only the icon tile gets a gradient.
struct ArcKey: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        HStack(spacing: 8) {
            Text("Nearby").font(.caption).foregroundStyle(Theme.secondary)
            ForEach(0..<5) { i in Circle().fill(Theme.arc(Double(i) / 4, dark: scheme == .dark)).frame(width: 10, height: 10) }
            Text("Across the Bible").font(.caption).foregroundStyle(Theme.secondary)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Colours run from gold for nearby links to blue for links across the Bible")
    }
}
