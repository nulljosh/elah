"""Makes the Doré plates: blue halftone dot masks for the app and the web, and plates.json, which says what each one shows and where.
Usage: python3 scripts/gen_plates.py <folder of scans named by the first column of plates.txt>
The scans are public domain, from Wikimedia Commons (Category:Doré's English Bible and Art depicting the New Testament by Gustave Doré)."""
import json, re, subprocess, sys
from pathlib import Path
root = Path(__file__).resolve().parent.parent
scans, out = Path(sys.argv[1]), root / 'app/Sources/Plates'
bible = json.loads((root / 'app/Sources/Resources/kjv.json').read_text())
number = {b['name']: i for i, b in enumerate(bible)}
plates, spanish = [], {}
# Scans with paper and a printed caption round the picture: the part to keep, in pixels.
crop = {'n08': '944x1238+9+7', 'n24': '916x1150+20+24', 'n32': '612x758+102+184', 'n41': '725x912+24+30'}
for line in (root / 'scripts/plates.txt').read_text().splitlines():
    key, ref, title, es = line.split('|')
    scan = scans / f'{key}.jpg'
    if not scan.exists():
        sys.exit(f'{scan} is missing')
    name, chapter, verse = re.match(r'(.+) (\d+):(\d+)$', ref).groups()
    book, chapter, verse = number[name], int(chapter), int(verse)
    assert bible[book]['chapters'][chapter - 1][verse - 1], ref
    ident = key.lower()
    subprocess.run(['magick', str(scan), *(['-crop', crop[key], '+repage'] if key in crop else []), '-colorspace', 'gray', '-shave', '1.2%x1.2%', '-resize', '900x', '-contrast-stretch', '1%x1%', '+repage', '-strip',
                    '-ordered-dither', 'h4x4a', '-transparent', 'black', f'PNG8:{out}/plate-{ident}.png'], check=True, stderr=subprocess.DEVNULL)
    w, h = map(int, subprocess.run(['magick', 'identify', '-format', '%w %h', f'{out}/plate-{ident}.png'], check=True, capture_output=True, text=True).stdout.split())
    plates.append(dict(id=ident, title=title, book=book, chapter=chapter, verse=verse, ratio=round(w / h, 4))); spanish[title] = es
plates.sort(key=lambda p: (p['book'], p['chapter'], p['verse']))
(root / 'app/Sources/Resources/plates.json').write_text('[\n' + ',\n'.join(json.dumps(p, ensure_ascii=False) for p in plates) + '\n]\n')
strings = root / 'app/Sources/es.lproj/Localizable.strings'
text = strings.read_text().split('\n/* Plates, written by scripts/gen_plates.py */')[0].rstrip('\n')
known = set(re.findall(r'^"(.+?)" = ', text, re.M))
strings.write_text(text + '\n\n/* Plates, written by scripts/gen_plates.py */\n' + ''.join(f'"{t}" = "{e}";\n' for t, e in spanish.items() if t not in known))
print(len(plates), 'plates in', len({(p['book'], p['chapter']) for p in plates}), 'chapters')
