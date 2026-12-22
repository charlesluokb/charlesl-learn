/* Reusable quiz widget. Usage: set window.QUIZ = {id,title,domains:[{id,name,weight}],questions:[{d,s,q,o:[...],a:index,why}]}
   then include this script. Renders into #quiz, shows a breakdown in #results when all questions are answered.
   Answers persist in localStorage under QUIZ.id. "Not sure" is recorded separately from wrong. */
(function(){
  const Q=window.QUIZ, KEY='quiz:'+Q.id;
  let st=JSON.parse(localStorage.getItem(KEY)||'{}'); // {qi: choiceIndex | -1 for unsure}
  const root=document.getElementById('quiz'), prog=document.getElementById('progress');
  const dname=id=>Q.domains.find(d=>d.id===id);
  function save(){localStorage.setItem(KEY,JSON.stringify(st));}
  function render(){
    root.innerHTML='';let lastD=null;
    Q.questions.forEach((x,i)=>{
      if(x.d!==lastD){lastD=x.d;const h=document.createElement('h2');const d=dname(x.d);h.textContent=`Domain ${x.d}: ${d.name} (${d.weight})`;root.appendChild(h);}
      const el=document.createElement('div');el.className='q';el.id='q'+i;
      el.innerHTML=`<div class="tag">Q${i+1} · ${x.s}</div><p class="text">${x.q}</p><div class="opts"></div><div class="why"></div>`;
      const opts=el.querySelector('.opts');
      x.o.forEach((t,j)=>{const b=document.createElement('button');b.className='opt';b.innerHTML=t;b.onclick=()=>answer(i,j);opts.appendChild(b);});
      const u=document.createElement('button');u.className='unsure';u.textContent="I don't know";u.onclick=()=>answer(i,-1);opts.appendChild(u);
      root.appendChild(el);
      if(i in st)paint(i);
    });
    update();
  }
  function answer(i,j){if(i in st)return;st[i]=j;save();paint(i);update();}
  function paint(i){
    const x=Q.questions[i],el=document.getElementById('q'+i),j=st[i];
    el.classList.add('done');
    el.querySelectorAll('.opt').forEach((b,k)=>{b.disabled=true;if(k===x.a)b.classList.add('correct');else if(k===j)b.classList.add('wrong');});
    el.querySelector('.unsure').disabled=true;
    const v=j===x.a?'<b class="ok">Correct.</b> ':j===-1?'<b class="uns">Gap noted.</b> ':'<b class="bad">Not quite.</b> ';
    el.querySelector('.why').innerHTML=v+x.why;
  }
  function tally(){
    const r={};Q.questions.forEach((x,i)=>{if(!(i in st))return;
      [['d'+x.d,dname(x.d).name],['s'+x.d+x.s,x.s]].forEach(([k,n])=>{r[k]=r[k]||{n,c:0,u:0,w:0,t:0};r[k].t++;
        if(st[i]===x.a)r[k].c++;else if(st[i]===-1)r[k].u++;else r[k].w++;});});
    return r;
  }
  function update(){
    const n=Object.keys(st).length,N=Q.questions.length;
    prog.textContent=`${n} of ${N} answered`;
    if(n===N)showResults();
  }
  function bar(o){const p=v=>(100*v/o.t).toFixed(1);return `<div class="bar"><i class="c" style="width:${p(o.c)}%"></i><i class="u" style="width:${p(o.u)}%"></i><i class="w" style="width:${p(o.w)}%"></i></div>`;}
  function showResults(){
    const r=tally(),res=document.getElementById('results');res.style.display='block';
    let h='<h2>Your baseline</h2><p class="sans" style="font-size:.85rem;color:var(--mute)">Green = correct · yellow = "I don\'t know" · red = wrong confident answer (the most valuable to fix).</p>';
    let txt=`${Q.title}\n`;
    Q.domains.forEach(d=>{
      const o=r['d'+d.id];if(!o)return;
      h+=`<div class="row"><div class="lbl"><b>Domain ${d.id}: ${d.name} (${d.weight})</b><span>${o.c}/${o.t}</span></div>${bar(o)}</div>`;
      txt+=`\nD${d.id} ${d.name} (${d.weight}): ${o.c}/${o.t} correct, ${o.u} unsure, ${o.w} wrong\n`;
      Q.questions.forEach((x,i)=>{if(x.d!==d.id)return;
        const s=st[i]===x.a?'OK':st[i]===-1?'UNSURE':'WRONG ('+'ABCD'[st[i]]+')';txt+=`  Q${i+1} [${x.s}] ${s}\n`;});
      const subs=[...new Set(Q.questions.filter(x=>x.d===d.id).map(x=>x.s))];
      subs.forEach(s=>{const o2=r['s'+d.id+s];h+=`<div class="row" style="margin-left:1rem"><div class="lbl"><span>${s}</span><span>${o2.c}/${o2.t}</span></div>${bar(o2)}</div>`;});
    });
    h+='<h3>Send this to your teacher</h3><p>Paste this into the chat and I will turn it into a learning record and plan the first real lesson.</p><textarea id="out" readonly></textarea><p><button class="btn" id="copy">Copy</button> <button class="btn alt" id="reset">Reset quiz</button></p>';
    res.innerHTML=h;document.getElementById('out').value=txt;
    document.getElementById('copy').onclick=()=>{navigator.clipboard.writeText(txt);};
    document.getElementById('reset').onclick=()=>{if(confirm('Clear all answers?')){localStorage.removeItem(KEY);location.reload();}};
  }
  render();
})();
