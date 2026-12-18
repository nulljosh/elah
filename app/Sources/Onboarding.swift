import SwiftUI

/// First launch: what Elah is and how to use it. After an update: what changed. Apple Stocks style, then out of the way.
struct Onboarding: View {
    var whatsNew = false
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Spacer(minLength: 32)
            VStack(alignment: .leading, spacing: 0) {
                Text(whatsNew ? "What's New in" : "Welcome to").foregroundStyle(Theme.secondary)
                Text("Elah").foregroundStyle(Theme.accent)
            }
            .font(Theme.sans(40, .bold, relativeTo: .largeTitle))
            .padding(.bottom, 40)
            VStack(alignment: .leading, spacing: 28) {
                if whatsNew {
                    row("link", "Every verse is a link", "Each verse takes the colour of its strongest cross reference. Tap it to jump there, then walk back along the chain.")
                    row("building.columns", "Witnesses", "Roman and Jewish writers, inscriptions and the Dead Sea Scrolls, shown beside the verses they speak to.")
                    row("book", "Opens on 1 Timothy 2:12", "And on the Mac, the new icon.")
                } else {
                row("link", "Every verse is a link", "Its colour shows how far its strongest cross reference reaches: gold nearby, blue across the Bible. Tap a verse to jump, then walk back.")
                row("rainbow", "The Map", "Every cross reference in the Bible as one picture of arcs. Drag along the chapters to light one up.")
                row("headphones", "Read, listen, keep", "Nine Bibles offline. Hear any chapter aloud. Press and hold a verse to highlight, bookmark, note or share it.")
                }
            }
            Spacer(minLength: 32)
            Text("No account, no ads, no tracking. Everything stays on your device.")
                .font(.footnote).foregroundStyle(Theme.secondary).padding(.bottom, 16)
            Button(action: done) {
                Text("Continue").font(.headline).frame(maxWidth: .infinity).frame(height: Theme.control)
            }
            .buttonStyle(.plain).foregroundStyle(.white).background(Theme.button, in: Capsule())
            .keyboardShortcut(.defaultAction)
        }
        .padding(.horizontal, 32).padding(.bottom, 24)
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
    }

    private func row(_ icon: String, _ title: String, _ body: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon).font(.title2).foregroundStyle(Theme.accent).frame(width: 36).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline)
                Text(body).foregroundStyle(Theme.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
