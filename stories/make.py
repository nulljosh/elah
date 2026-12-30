#!/usr/bin/env python3
"""Builds "Around the Fire" from around-the-fire.json: the narration, captions and mouth shapes the app plays,
and the video, drawn by the app's own Fireside view (render.swift).

  python3 stories/make.py           # needs ELEVENLABS_API_KEY only for script parts not yet spoken
  python3 stories/make.py --sheet   # one still per caption on a contact sheet, no video

Verses are pulled from the app's own kjv.json by reference, so they cannot be mistyped. Speech is cached in out/
by text, voice and model: re-rendering costs no credits."""
import base64, hashlib, json, os, re, subprocess, sys, urllib.request
from pathlib import Path
import ambience

here = Path(__file__).resolve().parent
root, out = here.parent, here / 'out'
res = root / 'app/Sources/Resources'
story = json.loads((here / 'around-the-fire.json').read_text())
bible = {b['name']: b['chapters'] for b in json.loads((res / 'kjv.json').read_text())}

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


def viseme(ch):
    """The mouth shape a printed letter makes, near enough: 0 shut, 1 teeth, 2 round, 3 wide, 4 open."""
    c = ch.lower()
    if not c.isalpha() or c in 'mbp':
        return 0
    return 4 if c == 'a' else 3 if c in 'eiy' else 2 if c in 'ouwq' else 1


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
    """Speaks the script in batches (a segment with "new" starts one) and returns the parts, cues and mouth shapes."""
    batches = [[]]
    for seg in story['segments']:
        if seg.get('new') and batches[-1]:
            batches.append([])
        batches[-1].append(seg)
    parts, cues, mouth, clock = [], [], [], 0.0
    for batch in batches:
        texts = [verse(s['ref']) if 'ref' in s else s['say'] for s in batch]
        mp3, starts, ends = speak('\n\n'.join(texts))
        offset = 0
        for seg, text in zip(batch, texts):
            scene = seg['scene']
            for a, z in spans(text):
                # a "cut" changes the scene from the caption that starts with its words to the end of the segment
                scene = next((to for words, to in story.get('cuts', []) if text[a:z].startswith(words)), scene)
                cues.append({'start': round(clock + starts[offset + a], 3), 'end': round(clock + ends[offset + z - 1], 3),
                             'text': text[a:z].strip(), 'scene': scene, 'ref': seg.get('ref')})
            offset += len(text) + 2
        said = '\n\n'.join(texts)
        for i, (ch, t) in enumerate(zip(said, starts)):
            if ch == ' ' and i + 1 < len(starts) and starts[i + 1] - t < 0.15:
                continue   # a mouth does not close between words, only at a pause
            shape = viseme(ch)
            if not mouth or mouth[-1][1] != shape:
                mouth.append([round(clock + t, 3), shape])
        parts.append(mp3)
        clock += seconds(mp3)
    for c, n in zip(cues, cues[1:]):
        c['end'] = n['start']
    cues[0]['start'] = 0.0
    cues[-1]['end'] = round(clock, 3)
    return parts, cues, mouth, clock


def master(parts, path):
    """Joins the batches and brings the voice to -16 LUFS in two passes, so the level is even without pumping."""
    inputs = [x for p in parts for x in ('-i', str(p))]
    join = ''.join(f'[{i}:a]' for i in range(len(parts))) + f'concat=n={len(parts)}:v=0:a=1'
    target = 'loudnorm=I=-16:TP=-1.5:LRA=11'
    log = subprocess.run(['ffmpeg', '-hide_banner', *inputs, '-filter_complex', f'{join},{target}:print_format=json', '-f', 'null', '-'],
                         check=True, capture_output=True, text=True).stderr
    m = json.loads(log[log.rindex('{'):log.rindex('}') + 1])
    measured = (f":measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
                f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    subprocess.run(['ffmpeg', '-v', 'error', '-y', *inputs, '-filter_complex', f'{join},{target}{measured}',
                    '-ar', '44100', '-ac', '1', str(path)], check=True)


def mix(voice, bed, audio, length):
    """The voice over its sounds: the app's file is the story alone, the video's also has the title and end cards."""
    end = 'amix=inputs=2:normalize=0:duration={},alimiter=limit=0.89:level=0'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(voice), '-ss', str(ambience.LEAD), '-i', str(bed),
                    '-filter_complex', '[0:a][1:a]' + end.format('first'), '-ar', '44100', '-ac', '1', '-c:a', 'aac', '-b:a', '80k', str(audio)], check=True)
    full = out / 'mix.wav'
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', str(voice), '-i', str(bed), '-filter_complex',
                    f'[0:a]adelay={int(ambience.LEAD * 1000)}:all=1[v];[v][1:a]' + end.format('longest'), '-ar', '44100', '-ac', '1', str(full)], check=True)
    return full


def render(cues, length, audio, sheet):
    """Compiles the app's drawing into a small renderer and runs it."""
    tool = out / 'render'
    subprocess.run(['swiftc', '-O', '-parse-as-library', str(root / 'app/Sources/Theme.swift'), *map(str, sorted((root / 'app/Sources').glob('Fireside*.swift'))),
                    str(here / 'render.swift'), '-o', str(tool)], check=True)
    data = res / 'around-the-fire.json'
    if sheet:
        times = [-2] + [round((c['start'] + c['end']) / 2, 2) for c in cues] + [length + 3]
        subprocess.run([str(tool), str(data), '--sheet', str(out / 'sheet.png'), *map(str, times)], check=True)
        return out / 'sheet.png'
    target = out / 'around-the-fire.mp4'
    draw = subprocess.Popen([str(tool), str(data)], stdout=subprocess.PIPE)
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgba', '-s', '1920x1080', '-r', '25', '-i', '-',
                    '-i', str(audio), '-c:v', 'libx264', '-preset', 'medium', '-crf', '23',
                    '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '128k', '-shortest', '-movflags', '+faststart', str(target)],
                   stdin=draw.stdout, check=True)
    assert draw.wait() == 0, 'the renderer failed'
    return target


if __name__ == '__main__':
    out.mkdir(exist_ok=True)
    assert spans('One. Two, three.') == [(0, 16)] and len(spans('a' * 80 + '. ' + 'b' * 80 + '.')) == 2
    assert [viseme(c) for c in 'am o'] == [4, 0, 0, 2]
    parts, cues, mouth, length = narrate()
    audio = res / 'around-the-fire.m4a'
    master(parts, out / 'voice.wav')
    ambience.build(cues, length, out / 'ambience.wav')
    soundtrack = mix(out / 'voice.wav', out / 'ambience.wav', audio, length)
    (res / 'around-the-fire.json').write_text(json.dumps(
        {'title': story['title'], 'duration': round(length, 3), 'cues': cues, 'mouth': mouth}, ensure_ascii=False, separators=(',', ':')) + '\n')
    print(f'{length:.1f}s, {len(cues)} captions')
    print(render(cues, length, soundtrack, '--sheet' in sys.argv))
