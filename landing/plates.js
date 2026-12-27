// Used by read.html.
// Doré's engravings: the first heads its chapter, the others sit above the verse they show.
let PL=[];const plates=fetch('v/plates.json').then(x=>x.ok?x.json():[]).catch(()=>[]);
const plate=(p,t)=>'<figure><span><i role="img" aria-label="Engraving by Gustave Doré: '+esc(p.title)+'" style="--p:url(v/plates/plate-'+p.id+'.png);aspect-ratio:'+(p.ratio||.8)+'"></i></span><figcaption>'+esc(p.title+', '+t+' '+p.chapter+':'+p.verse)+'. Gustave Doré, 1866.</figcaption></figure>';
