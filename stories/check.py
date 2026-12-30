#!/usr/bin/env python3
"""Transcribes each stretch of the story on its own and compares it with the captions, to catch a skipped or garbled verse.
Whole-file transcripts drop passages, so this cuts the audio at picture and verse changes. Needs whisper-cli and
stories/out/ggml-base.en.bin (huggingface.co/ggerganov/whisper.cpp). Spelling differences such as Hear/Here are fine."""
import difflib,json,re,subprocess
from pathlib import Path
here=Path(__file__).resolve().parent
S=str(here/'out')
res=str(here.parent/'app/Sources/Resources')+'/'
cues=json.load(open(res+'around-the-fire.json'))['cues']
runs=[]
for c in cues:
    key=(c['plate'],c['ref'])
    if runs and runs[-1][0]==key: runs[-1][2]=c['end']; runs[-1][3]+=' '+c['text']
    else: runs.append([key,c['start'],c['end'],c['text']])
words=lambda t:re.findall(r"[a-z]+",t.lower().replace('’',''))
for (plate,ref),a,z,text in runs:
    subprocess.run(['ffmpeg','-v','error','-y','-ss',str(a),'-to',str(z),'-i',res+'around-the-fire.m4a','-ar','16000','-ac','1',S+'/seg.wav'],check=True)
    heard=subprocess.run(['whisper-cli','-m',S+'/ggml-base.en.bin','-f',S+'/seg.wav','-nt'],capture_output=True,text=True).stdout.strip()
    w,h=words(text),words(heard)
    r=difflib.SequenceMatcher(None,w,h).ratio()
    print(f'{a:6.1f}-{z:6.1f} {r:.2f} {ref or "-"}')
    if r<0.999: print('   script:',text,'\n   heard: ',heard.replace('\n',' '))
