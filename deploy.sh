#!/bin/sh
# Copy the brand files the landing shares with the repo, then deploy the Worker.
set -e
cd "$(dirname "$0")"
mkdir -p landing/fonts
cp brand/tokens.css brand/mark.svg icon.svg landing/
cp brand/tokens.css brand/icon-1024.png landing/brand/
cp fonts/*.woff2 fonts/OFL.txt landing/fonts/
mkdir -p landing/v && for v in kjv bsb asv nheb ylt darby webster bbe geneva; do cp app/Sources/Resources/$v.json landing/v/; done
cp app/Sources/Resources/xrefs.json app/Sources/Resources/plates.json app/Sources/Resources/retold.json app/Sources/Resources/witnesses.json landing/v/
python3 -c 'import re,json;s=open("app/Sources/TodayView.swift").read();print(json.dumps(re.findall(chr(34)+"([^"+chr(34)+"]+)"+chr(34),s.split("static let verses = [")[1].split("]")[0])))' > landing/v/today.json
mkdir -p landing/v/plates && cp app/Sources/Plates/plate-*.png landing/v/plates/
cp favicon.svg favicon-32.png apple-touch-icon.png landing/ 2>/dev/null || true
[ "$1" = "--copy-only" ] && exit 0
npx wrangler deploy
