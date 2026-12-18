import SwiftUI

/// First launch: a three-step walkthrough card at the top of the reader, over the real chapter. Skip or step through.
struct Walkthrough: View {
    let done: () -> Void
    @State private var step = 0
    private let steps: [(icon: String, title: String, body: String)] = [
        ("link", "Tap a coloured verse", "Its colour shows how far its strongest cross reference reaches: gold nearby, blue across the Bible. Tap one to see where it points and jump there."),
        ("hand.tap", "Press and hold a verse", "Highlight it, bookmark it, add a note or share it as an image."),
        ("rainbow", "Listen, or open the Map", "The headphones read the chapter aloud. The Map tab draws every cross reference in the Bible as arcs."),
    ]

    var body: some View {
        let s = steps[step]
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("\(step + 1) of \(steps.count)").font(.caption.weight(.semibold)).foregroundStyle(Theme.secondary)
                Spacer()
                Button("Skip", action: done).font(.subheadline).foregroundStyle(Theme.secondary).buttonStyle(.plain)
            }
            featureRow(s.icon, s.title, s.body)
            Button {
                if step + 1 < steps.count { withAnimation(.easeInOut(duration: 0.2)) { step += 1 } } else { done() }
            } label: {
                Text(step + 1 < steps.count ? "Next" : "Start Reading").font(.headline).frame(maxWidth: .infinity).frame(height: Theme.control)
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
            Text("What's New in \(version)").font(.headline)
            featureRow("link", "Every verse is a link", "Coloured by its strongest cross reference. Tap to jump, then walk back.")
            featureRow("building.columns", "Witnesses", "Sources outside the Bible beside the verses they speak to.")
            Button(action: done) {
                Text("Continue").font(.headline).frame(maxWidth: .infinity).frame(height: Theme.control)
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

func featureRow(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent).frame(width: 36).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(body).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
}
