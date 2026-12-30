"""The sound under the voice, made here from noise and sine waves, so there is nothing to license: fire and crickets
by the lake, birds at the well, the storm, the inside of the fish, the city. Times match what the drawing does
(app/Sources/Fireside*.swift), so thunder follows the flash and footsteps follow the feet."""
import array, math, random, wave

RATE, LEAD, TAIL = 32000, 4.0, 5.0   # render.swift has the same lead and tail
SET = {'stranger': 'fire', 'repent': 'nineveh'}


class Bed:
    """Mono samples covering the whole video; every time given to it is story time, where 0 is the first word."""

    def __init__(self, duration):
        self.a = array.array('f', [0.0]) * int((LEAD + duration + TAIL) * RATE)
        self.r = random.Random(7)

    def span(self, start, end):
        return max(0, int((start + LEAD) * RATE)), min(len(self.a), int((end + LEAD) * RATE))

    def noise(self, start, end, level, below, above=0, swell=None, fade=0.7, decay=0):
        """Noise kept between `above` and `below` Hz, at roughly `level` RMS."""
        i0, i1 = self.span(start - fade / 2, end + fade / 2)
        low = 1 - math.exp(-2 * math.pi * below / RATE)
        high = 1 - math.exp(-2 * math.pi * above / RATE) if above else 0
        gain = level / (0.577 * math.sqrt(low / (2 - low)))
        y = z = 0.0
        for i in range(i0, i1):
            y += low * (self.r.uniform(-1, 1) - y)
            z += high * (y - z)
            t = i / RATE - LEAD
            g = gain * max(0.0, min(1.0, (t - start + fade / 2) / fade, (end + fade / 2 - t) / fade))
            if swell:
                g *= swell(t)
            if decay:
                g *= math.exp(-max(0.0, t - start) / decay)
            self.a[i] += (y - z) * g

    def tone(self, at, seconds, pitch, level, decay=0, attack=0.005, to=None):
        """A sine struck at `at`; `decay` makes it ring down, `to` slides the pitch."""
        i0, i1 = self.span(at, at + seconds)
        phase = 0.0
        for i in range(i0, i1):
            t = i / RATE - LEAD - at
            phase += 2 * math.pi * (pitch if to is None else pitch + (to - pitch) * t / seconds) / RATE
            g = level * max(0.0, min(1.0, t / attack, (seconds - t) / attack))
            if decay:
                g *= math.exp(-t / decay)
            self.a[i] += math.sin(phase) * g

    def every(self, start, end, low, high):
        """Irregular moments between `start` and `end`."""
        t = start + self.r.uniform(0, low)
        while t < end:
            yield t
            t += self.r.uniform(low, high)

    def fire(self, start, end, level=1.0):
        self.noise(start, end, 0.007 * level, 220)
        for t in self.every(start, end, 0.02, 0.2):
            loud = 0.07 * level * self.r.random() ** 3 + 0.004
            self.noise(t, t + self.r.uniform(0.002, 0.012), loud, 7000, 1500, fade=0.001)

    def crickets(self, start, end, level=1.0):
        for pitch, pace in ((4300, 0.9), (3850, 1.4)):
            for t in self.every(start, end, pace * 0.9, pace * 1.2):
                for k in range(3):
                    self.tone(t + k * 0.035, 0.022, pitch, 0.006 * level, attack=0.006)

    def birds(self, start, end):
        for t in self.every(start, end, 0.6, 1.5):
            pitch = self.r.uniform(2300, 3200)
            for k in range(self.r.randint(2, 3)):
                self.tone(t + k * 0.12, 0.09, pitch, 0.011, attack=0.02, to=pitch * 1.3)

    def thud(self, at, level, pitch=70):
        self.tone(at, 0.4, pitch, level, decay=0.08, to=pitch * 0.6)

    def splash(self, at, level):
        self.noise(at, at + 0.9, level, 3000, 300, fade=0.02, decay=0.25)

    def chord(self, start, end, notes, level, attack=1.4):
        for n in notes:
            for detune in (1, 1.004):
                self.tone(start, end - start, n * detune, level, attack=min(attack, (end - start) / 2))

    def save(self, path):
        with wave.open(str(path), 'wb') as w:
            w.setnchannels(1)
            w.setsampwidth(2)
            w.setframerate(RATE)
            w.writeframes(array.array('h', (int(max(-1.0, min(1.0, v)) * 32767) for v in self.a)).tobytes())


def runs(cues, duration, key):
    """[name, start, end] for each unbroken stretch of the same scene (or set)."""
    out = []
    for c in cues:
        name = key(c['scene'])
        if not out or out[-1][0] != name:
            if out:
                out[-1][2] = c['start']
            out.append([name, c['start'], 0])
    out[0][1], out[-1][2] = -LEAD, duration + TAIL
    return out


def build(cues, duration, path):
    b = Bed(duration)
    for name, a, z in runs(cues, duration, lambda s: SET.get(s, s)):
        if name == 'fire':
            b.fire(a, z)
            b.crickets(a, z)
            b.noise(a, z, 0.005, 500, 80, swell=lambda t: (0.5 + 0.5 * math.sin(t * 1.3)) ** 2 * 1.6)   # the lake
        elif name == 'nineveh':
            b.noise(a, z, 0.008, 600, 120, swell=lambda t: 0.7 + 0.3 * math.sin(t * 0.8))
    for name, a, z in runs(cues, duration, str):
        if name == 'home':
            lines = [c['start'] for c in cues if c['scene'] == 'home']
            dawn = lines[1] if len(lines) > 1 else z
            b.fire(a, z, 0.35)
            b.crickets(a, dawn)
            b.birds(dawn + 0.2, dawn + 2.0)
            b.crickets(dawn + 2.4, z)
        elif name == 'stranger':
            for k in range(7):   # his feet touch down as the drawing bobs, sin(6 t)
                b.thud(a + k * math.pi / 6, 0.02 + 0.006 * k, 90)
        elif name == 'well':
            b.noise(a, z, 0.006, 700, 150, swell=lambda t: 0.7 + 0.3 * math.sin(t * 0.7))
            b.birds(a, z)
            for k in range(1, 7):
                b.thud(a + k * math.pi / 5, 0.03, 100)
        elif name == 'sea':
            b.noise(a, z, 0.022, 9000, 2500)   # rain
            b.noise(a, z, 0.022, 500, 150, swell=lambda t: 1 + 0.5 * math.sin(t * 0.9))
            b.noise(a, z, 0.024, 350, swell=lambda t: 0.4 + 1.2 * (0.5 + 0.5 * math.sin(t * 1.7)) ** 2)
            flash = a + 0.3
            while flash < z - 0.5:   # lightning every 4.6 s, thunder just after
                b.noise(flash + 0.35, min(flash + 2.8, z), 0.09, 130, fade=0.08, decay=0.9)
                flash += 4.6
            b.splash(a + 3.2, 0.05)
            verse = next((c['start'] for c in cues if c['scene'] == 'sea' and c['ref']), None)
            if verse is not None:
                b.splash(verse + 1.5, 0.08)
                b.thud(verse + 1.7, 0.22, 75)
        elif name == 'belly':
            b.noise(a, z, 0.016, 180)
            t = a + 0.2
            while t < z - 0.3:
                b.thud(t, 0.11, 58)
                b.thud(t + 0.24, 0.07, 52)
                t += 1.25
            for t in b.every(a, z, 0.4, 1.1):
                b.tone(t, 0.3, b.r.uniform(900, 1600), 0.012, decay=0.05)
            for k, pitch in enumerate((659, 784, 988)):   # one for each night
                b.tone(a + k * 1.2, 1.6, pitch, 0.018, decay=0.5)
        elif name == 'shore':
            b.noise(a, z, 0.02, 900, 100, swell=lambda t: 0.3 + 1.4 * (0.5 + 0.5 * math.sin(t * 1.4)) ** 2)
            b.splash(a + 0.05, 0.08)
            b.thud(a + 1.3, 0.14, 85)
        elif name == 'gourd':
            b.noise(a, z, 0.004, 7000, 4500, swell=lambda t: 0.3 + abs(math.sin(t * 19)))   # cicadas
            b.chord(a + 3.4, z + 0.8, (196, 247, 294, 392), 0.006, attack=1.0)   # the voice from above
        elif name == 'cattle':
            b.noise(a, z, 0.006, 600, 120)
            for t in (0.25, 0.85, 1.25):
                for pitch, level in ((540, 0.035), (800, 0.025), (1345, 0.008)):
                    b.tone(a + t, 0.7, pitch, level, decay=0.16)
    spoken = []   # a low chord under every quotation says "this part is scripture"
    for c in cues:
        if c['ref']:
            if spoken and c['start'] - spoken[-1][1] < 0.6:
                spoken[-1][1] = c['end']
            else:
                spoken.append([c['start'], c['end']])
    for a, z in spoken:
        b.chord(a - 0.3, z + 0.7, (147, 220, 294), 0.0035)
    b.save(path)
