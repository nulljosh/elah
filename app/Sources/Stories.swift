import AVFoundation
import SwiftUI

/// A story told over the engravings: one audio file and its captions, both built by stories/make.py.
struct Story: Decodable {
    struct Cue: Decodable, Hashable {
        let start, end: Double
        let text, plate: String
        /// "Jonah 4:11" when the caption is scripture, word for word; nil for the dramatized telling.
        let ref: String?
    }
    let title: String
    let duration: Double
    let cues: [Cue]

    static let aroundTheFire: Story? = Bundle.main.url(forResource: "around-the-fire", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Story.self, from: $0) }

    func cue(at time: Double) -> Cue? { cues.last { $0.start <= time } ?? cues.first }
}

// ponytail: no lock screen controls; add MPRemoteCommandCenter if people listen with the phone locked.
@MainActor
final class StoryPlayer: ObservableObject {
    /// Posted on play, so the reader stops reading a chapter aloud over the story.
    static let started = Notification.Name("storyStarted")
    private let audio = Bundle.main.url(forResource: "around-the-fire", withExtension: "m4a")
        .flatMap { try? AVAudioPlayer(contentsOf: $0) }
    var time: Double { audio?.currentTime ?? 0 }
    /// Read from the player itself, so a phone call or the end of the story cannot leave the button wrong.
    var playing: Bool { audio?.isPlaying ?? false }

    func seek(_ to: Double) {
        guard let audio else { return }
        objectWillChange.send()
        audio.currentTime = max(0, min(to, audio.duration - 0.5))
    }

    func toggle() {
        guard let audio else { return }
        objectWillChange.send()
        if audio.isPlaying { audio.pause(); return }
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
        try? AVAudioSession.sharedInstance().setActive(true)
        #endif
        NotificationCenter.default.post(name: Self.started, object: nil)
        audio.play()
    }

    func stop() { audio?.pause() }
}

/// The engraving, the words as they are spoken, and the controls. Comes back to where you stopped.
struct StoryView: View {
    let story: Story
    let read: (VerseRef) -> Void
    @StateObject private var player = StoryPlayer()
    @AppStorage("storyTime") private var saved = 0.0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            TimelineView(.periodic(from: .now, by: 0.2)) { _ in
                let time = player.time
                VStack(spacing: 16) {
                    if let cue = story.cue(at: time) { scene(cue) }
                    controls(time)
                }
                .padding(Theme.page)
                .onChange(of: Int(time) / 10) { saved = time }   // an hour is long: keep the place even if the app is killed
            }
            .navigationTitle(story.title)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
        .onAppear { player.seek(saved < story.duration - 5 ? saved : 0) }
        .onDisappear { saved = player.time; player.stop() }
        #if os(macOS)
        .frame(minWidth: 520, minHeight: 720)
        #endif
    }

    @ViewBuilder private func scene(_ cue: Story.Cue) -> some View {
        if let plate = Plate.all.first(where: { $0.id == cue.plate }) {
            PlateView(plate: plate).aspectRatio(plate.ratio, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 16))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .animation(.easeInOut(duration: 0.6), value: plate.id)
        }
        ScrollView {
            VStack(spacing: 8) {
                Text(cue.text).font(.system(.title3, design: .serif)).multilineTextAlignment(.center)
                if let ref = cue.ref, let at = Bible.shared.ref(String(ref.prefix { $0 != "-" })) {
                    Button("\(ref) KJV") { dismiss(); read(at) }
                        .font(Theme.sans(15, .semibold)).foregroundStyle(Theme.accent)
                        .buttonStyle(.plain).frame(minHeight: 44)
                        .accessibilityHint("Opens the verse")
                }
            }
            .frame(maxWidth: Theme.measure)
            .frame(maxWidth: .infinity)
        }
        .frame(height: 170)
    }

    private func controls(_ time: Double) -> some View {
        VStack(spacing: 8) {
            Slider(value: Binding(get: { time }, set: { player.seek($0) }), in: 0...story.duration)
                .accessibilityLabel("Position")
                .accessibilityValue(clock(time))
            HStack {
                Text(clock(time)).frame(width: 56, alignment: .leading)
                Spacer()
                Button { player.seek(player.time - 15) } label: { Image(systemName: "gobackward.15").font(.title).frame(width: 48, height: 48) }
                    .accessibilityLabel("Back 15 seconds")
                Button { player.toggle() } label: {
                    Image(systemName: player.playing ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 56))
                }
                .accessibilityLabel(player.playing ? "Pause" : "Play")
                Button { player.seek(player.time + 15) } label: { Image(systemName: "goforward.15").font(.title).frame(width: 48, height: 48) }
                    .accessibilityLabel("Forward 15 seconds")
                Spacer()
                Text(clock(story.duration)).frame(width: 56, alignment: .trailing)
            }
            .font(Theme.sans(15)).monospacedDigit()
            .buttonStyle(.plain).foregroundStyle(Theme.accent)
            Text("A dramatized story with an AI voice. Verses are word for word from the King James Bible.")
                .font(Theme.sans(12, relativeTo: .caption)).foregroundStyle(Theme.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: Theme.measure)
    }

    private func clock(_ s: Double) -> String { Duration.seconds(s).formatted(.time(pattern: .minuteSecond)) }
}

/// Today's card: the story, how long it runs, and a play mark.
struct StoryCard: View {
    let story: Story
    var body: some View {
        HStack(spacing: 12) {
            // the first scripture's engraving: it reads better small than the crowd he opens in
            if let plate = Plate.all.first(where: { $0.id == story.cues.first(where: { $0.ref != nil })?.plate }) {
                PlateView(plate: plate, pixels: 640).frame(width: 72, height: 72).clipShape(RoundedRectangle(cornerRadius: 12))
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                Text("Jesus on his favourite verses").font(.headline)
                Text("\(max(1, Int((story.duration / 60).rounded()))) min, dramatized").font(Theme.sans(13)).foregroundStyle(Theme.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "play.circle.fill").font(.title).foregroundStyle(Theme.accent).accessibilityHidden(true)
        }
        .contentShape(Rectangle())
    }
}

#Preview {
    if let story = Story.aroundTheFire { StoryView(story: story) { _ in } }
}
