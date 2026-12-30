import SwiftUI

/// Text size, typeface, line spacing, link and engraving colours, and the daily verse. Everything is stored on the device and applies at once.
struct ReadingSettings: View {
    @AppStorage("textSize") private var textSize = 19.0
    @AppStorage("serif") private var serif = false
    @AppStorage("spacing") private var spacing = 0.35
    @AppStorage("links") private var links = true
    @AppStorage("plateColours") private var plateColours = PlateColours.blue
    @AppStorage("verseReminder") private var reminder = false
    @AppStorage("verseMinute") private var minute = 8 * 60
    @State private var plans = false
    @ObservedObject private var pro = ProStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HStack {
                Text("Reading").font(.headline)
                Spacer()
                VersionPicker { plans = true }.labelsHidden().proPlans($plans)
            }
            Text("And David put his hand in his bag, and took thence a stone.")
                .font(.system(size: textSize, design: serif ? .serif : .default))
                .lineSpacing(textSize * spacing)
                .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
                .lineLimit(3)
            HStack(spacing: 12) {
                Image(systemName: "textformat.size.smaller").accessibilityHidden(true)
                Slider(value: $textSize, in: 13...34, step: 1).accessibilityLabel("Text size").accessibilityValue("\(Int(textSize)) points")
                Image(systemName: "textformat.size.larger").accessibilityHidden(true)
            }
            Picker("Typeface", selection: $serif) {
                Text("Sans").tag(false)
                Text("Serif").tag(true)
            }
            .pickerStyle(.segmented)
            Picker("Line spacing", selection: $spacing) {
                Text("Tight").tag(0.15)
                Text("Normal").tag(0.35)
                Text("Loose").tag(0.6)
            }
            .pickerStyle(.segmented)
            if pro.isPro {
                Toggle("Linked verses", isOn: $links)
                if links { LinkColourPicker() }
            }
            HStack {
                Text("Engravings").accessibilityHidden(true)
                Spacer()
                Picker("Engravings", selection: $plateColours) { ForEach(PlateColours.allCases) { Text($0.name).tag($0) } }.labelsHidden()
            }
            Divider()
            Toggle("Send me the verse of the day", isOn: $reminder)
            if reminder {
                DatePicker("At", selection: Binding(
                    get: { Calendar.current.startOfDay(for: .now).addingTimeInterval(Double(minute) * 60) },
                    set: { minute = Calendar.current.component(.hour, from: $0) * 60 + Calendar.current.component(.minute, from: $0) }
                ), displayedComponents: .hourAndMinute)
            }
        }
        .padding(24)
        .frame(minWidth: 320)
        .tint(Theme.accent)
        .task(id: "\(reminder)\(minute)") { await DailyVerse.schedule(on: reminder, minute: minute) { reminder = $0 } }
    }
}
