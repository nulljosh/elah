#!/usr/bin/env python3
"""Builds "Around the Fire" from around-the-fire.json: the narration and cue file the app plays, and the video.

  python3 stories/make.py           # needs ELEVENLABS_API_KEY only for script parts not yet spoken
  python3 stories/make.py --sheet   # one still per caption on a contact sheet, no video

Verses are pulled from the app's own kjv.json by reference, so they cannot be mistyped. Speech is cached in out/
by text, voice and model: re-rendering costs no credits."""
import base64, hashlib, json, os, re, subprocess, sys, urllib.parse, urllib.request
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageOps

here = Path(__file__).resolve().parent
root, out, scans = here.parent, here / 'out', here / 'scans'
res = root / 'app/Sources/Resources'
story = json.loads((here / 'around-the-fire.json').read_text())
bible = {b['name']: b['chapters'] for b in json.loads((res / 'kjv.json').read_text())}

W, H, FPS = 1920, 1080, 25
LEAD, TAIL = 4.5, 6.0
NAVY, INK, PALE, SOFT, DIM = '#070e22', '#08102a', '#e9eefb', '#9fbaf5', '#7c8bb0'


def verse(ref):
    book, ch, a, z = re.match(r'(.+) (\d+):(\d+)(?:-(\d+))?$', ref).groups()
    return ' '.join(bible[book][int(ch) - 1][int(a) - 1:int(z or a)])


def speak(text):
    """Audio and per-character times for one stretch of script, cached."""
    spoken = text.replace('LORD', 'Lord')   # same length, so the times still index the printed text
    key = hashlib.sha1(f"{story['model']}|{story['voice']}|{spoken}".encode()).hexdigest()[:16]
    mp3, times = out / f'tts-{key}.mp3', out / f'tts-{key}.json'
    if not times.exists():
        req = urllib.request.Request(
            f"https://api.elevenlabs.io/v1/text-to-speech/{story['voice']}/with-timestamps?output_format=mp3_44100_128",
            json.dumps({'text': spoken, 'model_id': story['model']}).encode(),
            {'xi-api-key': os.environ['ELEVENLABS_API_KEY'], 'Content-Type': 'application/json'})
        try:
            d = json.load(urllib.request.urlopen(req, timeout=600))
        except urllib.error.HTTPError as e:
            sys.exit(f'ElevenLabs {e.code}: {e.read().decode()[:500]}')
        mp3.write_bytes(base64.b64decode(d['audio_base64']))
        times.write_text(json.dumps(d['alignment']))
    a = json.loads(times.read_text())
    assert ''.join(a['characters']) == spoken, 'the times do not line up with the text'
    return mp3, a['character_start_times_seconds'], a['character_end_times_seconds']


def seconds(path):
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', str(path)],
                                check=True, capture_output=True, text=True).stdout)


def spans(text, limit=105):
    """Caption-sized pieces of a segment as (from, to): whole sentences where they fit, else split at a pause."""
    bits = []
    for s in re.finditer(r'\S.*?(?:[.?!](?=\s|$)|$)', text):
        if len(s.group()) <= limit:
            bits.append((s.start(), s.end(), True))
        else:
            parts = list(re.finditer(r'\S[^,;:]*[,;:]?', s.group()))
            bits += [(s.start() + p.start(), s.start() + p.end(), p is parts[-1]) for p in parts]
    joined = []
    for a, z, ends in bits:
        # join short neighbours, but never run past a sentence end unless both halves are very short
        if joined and z - joined[-1][0] <= limit and (not joined[-1][2] or z - joined[-1][0] <= 60):
            joined[-1] = (joined[-1][0], z, ends)
        else:
            joined.append((a, z, ends))
    return [(a, z) for a, z, _ in joined]


def narrate():
    """Speaks the script in batches (a segment with "new" starts one) and returns the parts and cues."""
    batches = [[]]
    for seg in story['segments']:
        if seg.get('new') and batches[-1]:
            batches.append([])
        batches[-1].append(seg)
    parts, cues, clock = [], [], 0.0
    for batch in batches:
        texts = [verse(s['ref']) if 'ref' in s else s['say'] for s in batch]
        mp3, starts, ends = speak('\n\n'.join(texts))
        offset = 0
        for seg, text in zip(batch, texts):
            for a, z in spans(text):
                cues.append({'start': round(clock + starts[offset + a], 3), 'end': round(clock + ends[offset + z - 1], 3),
                             'text': text[a:z].strip(), 'plate': seg['plate'], 'ref': seg.get('ref')})
            offset += len(text) + 2
        parts.append(mp3)
        clock += seconds(mp3)
    for c, n in zip(cues, cues[1:]):
        c['end'] = n['start']
    cues[0]['start'] = 0.0
    cues[-1]['end'] = round(clock, 3)
    return parts, cues, clock


def master(parts, path):
    """Joins the batches and brings them to -16 LUFS in two passes, so the level is even without pumping."""
    inputs = [x for p in parts for x in ('-i', str(p))]
    join = ''.join(f'[{i}:a]' for i in range(len(parts))) + f'concat=n={len(parts)}:v=0:a=1'
    target = 'loudnorm=I=-16:TP=-1.5:LRA=11'
    log = subprocess.run(['ffmpeg', '-hide_banner', *inputs, '-filter_complex', f'{join},{target}:print_format=json', '-f', 'null', '-'],
                         check=True, capture_output=True, text=True).stderr
    m = json.loads(log[log.rindex('{'):log.rindex('}') + 1])
    measured = (f":measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
                f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    subprocess.run(['ffmpeg', '-v', 'error', '-y', *inputs, '-filter_complex', f'{join},{target}{measured}',
                    '-ar', '44100', '-ac', '1', '-c:a', 'aac', '-b:a', '64k', str(path)], check=True)


def picture(plate):
    """The engraving in navy and pale blue, large enough to push in on."""
    scan = scans / f'{plate}.jpg'
    if not scan.exists():
        name = urllib.parse.quote(story['scans'][plate])
        req = urllib.request.Request(f'https://commons.wikimedia.org/wiki/Special:FilePath/{name}', headers={'User-Agent': 'generic-client/1.0'})
        scan.write_bytes(urllib.request.urlopen(req, timeout=120).read())
    im = Image.open(scan).convert('L')
    if box := story.get('crop', {}).get(plate):   # left, top, right, bottom as fractions
        im = im.crop(tuple(round(f * (im.width if i % 2 == 0 else im.height)) for i, f in enumerate(box)))
    h = 960
    w = min(round(h * im.width / im.height), 880)
    h = round(w * im.height / im.width)
    big = ImageOps.autocontrast(im, cutoff=1).resize((w * 2, h * 2), Image.LANCZOS)
    return ImageOps.colorize(big, black=INK, white=PALE), (w, h)


def serif(size):
    return ImageFont.truetype('/System/Library/Fonts/NewYork.ttf', size)


def sans(size, weight='Regular'):
    return ImageFont.truetype(str(root / f'fonts/ElahSans-{weight}.ttf'), size)


def wrap(text, font, width):
    lines = ['']
    for word in text.split():
        trial = f'{lines[-1]} {word}'.strip()
        if font.getlength(trial) <= width or not lines[-1]:
            lines[-1] = trial
        else:
            lines.append(word)
    return lines


def balanced(text, font, width):
    """Wraps into as few lines as fit, then evens them so none is left with a single word."""
    lines = wrap(text, font, width)
    for narrower in range(width - 20, width // 2, -20):
        trial = wrap(text, font, narrower)
        if len(trial) > len(lines):
            break
        lines = trial
    return lines


def caption(cue, left):
    """One caption as a see-through layer: the words, and the reference when they are scripture."""
    layer = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(layer)
    width = W - left - 110
    font = serif(66 if cue['ref'] else 60)
    lines = balanced(cue['text'], font, width - (36 if cue['ref'] else 0))
    step = round(font.size * 1.36)
    top = (H - step * len(lines)) // 2
    x = left + (36 if cue['ref'] else 0)
    for i, line in enumerate(lines):
        d.text((x, top + i * step), line, font=font, fill='#ffffff' if cue['ref'] else PALE)
    if cue['ref']:
        d.rounded_rectangle((left, top + 8, left + 6, top + step * len(lines) - 8), 3, fill=SOFT)
        d.text((x, top + step * len(lines) + 34), f"{cue['ref'].replace('-', ' to ')}  ·  King James Version", font=sans(30, 'Semibold'), fill=SOFT)
    assert top > 120 and top + step * len(lines) + 90 < H - 120, f"caption too tall: {cue['text']}"
    return layer


def card(lines):
    im = Image.new('RGB', (W, H), NAVY)
    d = ImageDraw.Draw(im)
    top = (H - sum(f.size + gap for _, f, _, gap in lines)) // 2
    for text, font, fill, gap in lines:
        d.text((W // 2, top), text, font=font, fill=fill, anchor='ma')
        top += font.size + gap
    return im


def video(cues, length, audio, sheet):
    runs = []   # [start, end, plate]: each stretch on one engraving
    for c in cues:
        if runs and runs[-1][2] == c['plate']:
            runs[-1][1] = c['end']
        else:
            runs.append([c['start'], c['end'], c['plate']])
    pics = {p: picture(p) for p in {c['plate'] for c in cues}}
    column = max(w for _, (w, _) in pics.values())
    left = 90 + column + 100
    layers = [caption(c, left) for c in cues]

    def scene(i, t):
        start, end, plate = runs[i]
        big, (w, h) = pics[plate]
        zoom = 1 + 0.07 * min(max((t - start) / (end - start), 0), 1)
        cw, ch = big.width / zoom, big.height / zoom
        x, y = (big.width - cw) / 2, (big.height - ch) * 0.4
        frame = Image.new('RGB', (W, H), NAVY)
        frame.paste(big.resize((w, h), Image.BICUBIC, box=(x, y, x + cw, y + ch)), (90 + (column - w) // 2, (H - h) // 2))
        d = ImageDraw.Draw(frame)
        d.text((left, 90), 'AROUND THE FIRE', font=sans(28, 'Semibold'), fill=SOFT)
        d.text((left, H - 112), 'A dramatized story, AI voice. Verses are word for word.', font=sans(25), fill=DIM)
        d.text((left, H - 76), 'Engraving by Gustave Doré, 1866.', font=sans(25), fill=DIM)
        return frame

    title = card([('Around the Fire', serif(112), PALE, 36), ('Jesus on his favourite verses', serif(52), SOFT, 90),
                  ('A dramatized story with an AI voice.', sans(32), DIM, 14), ('Verses are word for word from the King James Bible.', sans(32), DIM, 0)])
    end = card([('Elah', serif(112), PALE, 36), ('Read every verse he named.', serif(52), SOFT, 90), ('elah.jaybulb.com', sans(32), DIM, 0)])

    def frame_at(t):
        """The picture at t seconds of narration; below 0 is the title, past the end the closing card."""
        if t >= length:
            return Image.blend(scene(len(runs) - 1, length), end, min((t - length) / 1.0, 1))
        n = next((i for i, c in enumerate(cues) if t < c['end']), len(cues) - 1)
        r = next(i for i, run in enumerate(runs) if t < run[1] or i == len(runs) - 1)
        f = scene(r, t)
        since = t - runs[r][0]
        if r and since < 0.8:
            f = Image.blend(scene(r - 1, t), f, max(since, 0) / 0.8)
        fade = min(max((t - cues[n]['start']) / 0.25, 0), 1)
        if fade < 1:
            f.paste(layers[n], (0, 0), layers[n].getchannel('A').point(lambda a: int(a * fade)))
        else:
            f.paste(layers[n], (0, 0), layers[n])
        if t < 0.8:
            return Image.blend(title, f, max(t + 0.8, 0) / 1.6) if t > -0.8 else title
        return f

    if sheet:
        stills = [title] + [frame_at((c['start'] + c['end']) / 2) for c in cues] + [frame_at(length + 3)]
        cols = 4
        page = Image.new('RGB', (cols * 480, -(-len(stills) // cols) * 270), 'white')
        for i, s in enumerate(stills):
            page.paste(s.resize((480, 270), Image.LANCZOS), (i % cols * 480, i // cols * 270))
        page.save(out / 'sheet.png')
        return out / 'sheet.png'

    target = out / 'around-the-fire.mp4'
    enc = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-',
                            '-i', str(audio), '-af', f'adelay={int(LEAD * 1000)}:all=1,apad', '-c:v', 'libx264', '-preset', 'slow', '-crf', '27', '-tune', 'film', '-pix_fmt', 'yuv420p',
                            '-c:a', 'aac', '-b:a', '128k', '-shortest', '-movflags', '+faststart', str(target)], stdin=subprocess.PIPE)
    for k in range(int((LEAD + length + TAIL) * FPS)):
        enc.stdin.write(frame_at(k / FPS - LEAD).tobytes())
    enc.stdin.close()
    assert enc.wait() == 0, 'ffmpeg failed'
    return target


if __name__ == '__main__':
    out.mkdir(exist_ok=True)
    scans.mkdir(exist_ok=True)
    assert spans('One. Two, three.') == [(0, 16)] and len(spans('a' * 80 + '. ' + 'b' * 80 + '.')) == 2
    parts, cues, length = narrate()
    audio = res / 'around-the-fire.m4a'
    master(parts, audio)
    (res / 'around-the-fire.json').write_text(json.dumps({'title': story['title'], 'duration': round(length, 3), 'cues': cues}, ensure_ascii=False, indent=1) + '\n')
    print(f'{length:.1f}s, {len(cues)} captions')
    print(video(cues, length, audio, '--sheet' in sys.argv))
