// Used by read.html.
// Doré's engravings: the first heads its chapter, the others sit above the verse they show.
// retold.json adds the other chapters that tell what a plate shows.
const got=(f,no)=>fetch(f).then(x=>x.ok?x.json():no).catch(()=>no);
let PL=[];const plates=Promise.all([got('v/plates.json',[]),got('v/retold.json',{})]).then(([p,r])=>p.concat(p.flatMap(x=>(r[x.id]||[]).map(([book,chapter,verse])=>({...x,book,chapter,verse})))).sort((a,b)=>a.verse-b.verse));
const plate=(p,t)=>'<figure><span><i role="img" aria-label="Engraving by Gustave Doré: '+esc(p.title)+'" style="--p:url(v/plates/plate-'+p.id+'.png);aspect-ratio:'+(p.ratio||.8)+'"></i></span><figcaption>'+esc(p.title+', '+t+' '+p.chapter+':'+p.verse)+'. Gustave Doré, 1866.</figcaption></figure>';
