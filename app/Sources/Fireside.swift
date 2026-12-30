import SwiftUI

/// A story: one audio file, its captions and the mouth shapes, all built by stories/make.py.
struct Story: Decodable {
    struct Cue: Decodable, Hashable {
        let start, end: Double
        let text, scene: String
        /// "Jonah 4:11" when the caption is scripture, word for word; nil for the dramatized telling.
        let ref: String?
    }
    let title: String
    let duration: Double
    let cues: [Cue]
    /// [time, shape] each time the mouth changes: 0 shut, 1 teeth, 2 round, 3 wide, 4 open.
    let mouth: [[Double]]

    static let aroundTheFire: Story? = Bundle.main.url(forResource: "around-the-fire", withExtension: "json")
        .flatMap { try? Data(contentsOf: $0) }.flatMap { try? JSONDecoder().decode(Story.self, from: $0) }

    func cue(at time: Double) -> Cue? { cues.last { $0.start <= time } ?? cues.first }
}

/// "Around the fire", drawn and animated in code: the same picture plays in the app and renders to the video
/// (stories/render.swift). The stage is 1920 x 1080; a squarer frame shows its middle, so keep the action there.
struct Fireside: View {
    static let scenes: Set<String> = ["fire", "stranger", "well", "sea", "belly", "shore", "nineveh", "repent", "gourd", "cattle", "home"]
    let story: Story
    let time: Double
    /// Captions, title and end card baked into the picture, for the video.
    var captions = false

    var body: some View {
        ZStack {
            Canvas { context, size in paint(context, size) }
            if captions { words }
        }
    }

    // MARK: - Stage

    func paint(_ context: GraphicsContext, _ size: CGSize) {
        var g = context
        let scale = max(size.width / 1920, size.height / 1080)
        g.translateBy(x: size.width / 2, y: size.height / 2)
        g.scaleBy(x: scale, y: scale)
        g.translateBy(x: -960, y: -540)

        let now = max(0, min(time, story.duration - 0.01))
        // Scenes that share a set (the fire, the city) run on without a cut; only a change of set crossfades.
        func set(_ scene: String) -> String { scene == "stranger" ? "fire" : scene == "repent" ? "nineveh" : scene }
        var scene = story.cues.first?.scene ?? "fire", start = 0.0, arrived = 0.0
        var before: (scene: String, start: Double, arrived: Double)?
        for cue in story.cues where cue.start <= now && cue.scene != scene {
            if set(cue.scene) != set(scene) {
                before = (scene, start, arrived)
                arrived = cue.start
            }
            scene = cue.scene
            start = cue.start
        }
        if let before, now - arrived < 0.7 {
            draw(before.scene, g, now, now - before.start, held: now - before.arrived)
            var top = g
            top.opacity = (now - arrived) / 0.7
            top.drawLayer { layer in draw(scene, layer, now, now - start, held: now - arrived) }
        } else {
            draw(scene, g, now, now - start, held: now - arrived)
        }
    }

    /// `since` counts from the start of the scene, `held` from when the camera arrived on its set.
    func draw(_ scene: String, _ context: GraphicsContext, _ t: Double, _ since: Double, held: Double) {
        var g = context
        let push = 1 + 0.035 * ease(held / 12)
        g.translateBy(x: 960, y: 600)
        g.scaleBy(x: push, y: push)
        g.translateBy(x: -960, y: -600)
        switch scene {
        case "well": well(g, t, since)
        case "sea": sea(g, t, since)
        case "belly": belly(g, t, since)
        case "shore": shore(g, t, since)
        case "nineveh": nineveh(g, t, repented: nil)
        // when he is quoting God about the city, it has already repented
        case "repent": nineveh(g, t, repented: story.cue(at: t)?.ref == nil ? since : 100)
        case "gourd": gourd(g, t, since)
        case "cattle": cattle(g, t)
        case "home": home(g, t)
        default: fireside(g, t, guest: scene == "stranger" ? since : nil)
        }
    }

    // MARK: - Words, for the video

    private var words: some View {
        let gold = rgb(0xffd58a)
        let title = min(max((0.2 - time) / 0.9, 0), 1)
        let end = min(max((time - story.duration) / 0.9, 0), 1)
        return ZStack {
            LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: UnitPoint(x: 0.5, y: 0.64), endPoint: .bottom)
            if time >= 0, time <= story.duration, let cue = story.cue(at: time) {
                VStack(spacing: 8) {
                    Spacer()
                    Text(cue.text).font(.system(size: cue.ref == nil ? 43 : 44, weight: cue.ref == nil ? .regular : .medium, design: .serif))
                        .foregroundStyle(cue.ref == nil ? .white : rgb(0xffedc4))
                    if let ref = cue.ref {
                        Text("\(ref)  ·  King James Version").font(.system(size: 26, weight: .semibold)).foregroundStyle(gold)
                    }
                }
                .multilineTextAlignment(.center).shadow(color: .black, radius: 6)
                .frame(maxWidth: 1800).padding(.bottom, 26)
            }
            card("Around the Fire", "Jesus on his favourite verses",
                 "A dramatized story with an AI voice.\nVerses are word for word from the King James Bible.").opacity(title)
            card("Elah", "Read every verse he named.", "elah.jaybulb.com").opacity(end)
        }
    }

    private func card(_ title: String, _ line: String, _ small: String) -> some View {
        ZStack {
            Color.black.opacity(0.62)
            VStack(spacing: 26) {
                Text(title).font(.system(size: 112, weight: .semibold, design: .serif)).foregroundStyle(.white)
                Text(line).font(.system(size: 52, design: .serif)).foregroundStyle(rgb(0xffd58a))
                Text(small).font(.system(size: 30)).foregroundStyle(.white.opacity(0.75)).padding(.top, 30)
            }
            .multilineTextAlignment(.center)
        }
    }
}
