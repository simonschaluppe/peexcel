import { drawBuilding } from './gebaeude.js';
import { template } from './oberflaeche.js';
import { reports } from './berichte.js';

const root = document.querySelector('#pexl-haus');
const en = document.documentElement.lang.startsWith('en');
const t = (de, english) => en ? english : de;
const q = s => root.querySelector(s), all = s => [...root.querySelectorAll(s)];
const color = token => getComputedStyle(root).getPropertyValue('--' + token).trim();

async function loadCatalogue() {
  const response = await fetch(new URL('./v7.json', import.meta.url));
  if (!response.ok) throw new Error('V7: ' + response.status);
  const db = await response.json();
  const nRows = db.dims.reduce((n, d) => n * d.length, 1);
  // One signed int32 per metric and scenario, stored as four byte planes.
  const bytes = Uint8Array.from(atob(db.data), c => c.charCodeAt(0));
  const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
  const raw = new Uint8Array(await new Response(stream).arrayBuffer());
  if (nRows !== 43200 || raw.length !== 4 * nRows * db.keys.length) throw new Error('V7 dimensions');
  const fields = {};
  for(let c=0;c<db.keys.length;c++){
    const v=fields[db.keys[c]]=new Float64Array(nRows),o=4*c*nRows;
    for(let i=0;i<nRows;i++){
      const ix=o+i;
      v[i]=(raw[ix]|raw[ix+nRows]<<8|raw[ix+2*nRows]<<16|raw[ix+3*nRows]<<24)/db.scales[c];
    }
  }
  fields.QH=fields.heat;
  fields.saldo=fields.pv.map((v,i)=>v-fields.strom[i]);
  fields.GWP_lc_OE_total=fields.GWP_lc_total.map((v,i)=>v-fields.GWP_ee_total_construction[i]);
  return {db, fields};
}

const {db, fields} = await loadCatalogue().catch(error => {
  root.textContent = t('Die V7-Daten konnten nicht geladen werden. Bitte aktualisiere die Seite in einem aktuellen Browser.',
                       'Unable to load the V7 catalogue. Reload this page in a current browser.');
  throw error;
});
root.innerHTML = template(t);
for (const key of ['peq', 'peqm', 'knpeq']) {
  q('#ph-'+key).src = new URL('../illustrations/branding/v7-'+key+'.webp', import.meta.url);
}
const dims = db.dims;
const labels = en ? [
  ['Detached house · 1 storey','Detached house · 2 storeys','Terraced house · 2 storeys','Multi-family house · 2 storeys','Multi-family house · 4 storeys','Apartment block · 5 storeys','Apartment block · 7 storeys','Retail · 1 storey','Office · 2 storeys','School · 3 storeys'],
  ['Before 1919','1919–1944','1945–1959','1960–1979','1980–1989','1990–1999','10 cm insulation package','20 cm insulation package','30 cm insulation package'],
  ['Air-source heat pump','Ground-source heat pump','Ground source + free cooling','Groundwater heat pump','Vienna district heating','Renewable district heating','Biomass','Natural gas','Heating oil','Direct electric heating'],
  ['No PV','30% of roof area','70% of roof area','90% of roof area'],
  ['Conventional','Flexible'], ['Vienna','Innsbruck'], ['Light','Medium','Heavy']
] : [
  ['Einfamilienhaus · 1 Gesch.','Einfamilienhaus · 2 Gesch.','Reihenhaus · 2 Gesch.','Mehrfamilienhaus · 2 Gesch.','Mehrfamilienhaus · 4 Gesch.','Wohnblock · 5 Gesch.','Wohnblock · 7 Gesch.','Handel · 1 Gesch.','Büro · 2 Gesch.','Schule · 3 Gesch.'],
  ['Vor 1919','1919–1944','1945–1959','1960–1979','1980–1989','1990–1999','Dämmpaket 10 cm','Dämmpaket 20 cm','Dämmpaket 30 cm'],
  ['Luft-Wasser-Wärmepumpe','Erdwärmepumpe','Erdwärme + freie Kühlung','Grundwasserwärmepumpe','Fernwärme Wien','Erneuerbare Fernwärme','Biomasse','Erdgas','Heizöl','Direktstrom'],
  ['Keine Anlage','30 % der Dachfläche','70 % der Dachfläche','90 % der Dachfläche'],
  ['Konventionell','Flexibel'],['Wien','Innsbruck'],['Leicht','Mittel','Schwer']
];

const metrics = en ? [
  ['Primary energy','Demand and supply in kWh of primary energy per m² NFA per year. Brackets show the balance after the density adjustment.'],
  ['GHG balance','Construction and operation from 2025 to 2075 in kg CO₂e per m² GFA. The dashed line marks the reference budget of 320 including mobility.'],
  ['Heat balance','Losses and gains in kWh per m² of net floor area per year.'],
  ['Electricity balance','Electricity use and supply in kWh per m² of net floor area per year.']
] : [
 ["Primärenergie",'Bedarf und Deckung in kWh Primärenergie je m² NGF und Jahr. Die Klammern zeigen die Differenz einschließlich der Dichtebewertung.'],
 ['THG-Bilanz','Baukonstruktion und Betrieb 2025–2075 in kg CO₂e je m² BGF. Die gestrichelte Linie markiert das Referenzbudget von 320 einschließlich Mobilität.'],
 ['Wärmebilanz','Wärmeverluste und Wärmegewinne in kWh je m² Nettogrundfläche und Jahr.'],
 ["Strombilanz",'Stromanwendungen und Deckung in kWh je m² Nettogrundfläche und Jahr.']];
const name=(d,x)=>labels[d][x];
const defaults=[4,3,7,0,0,0,1];
const roof=[0,30,70,90];
const letters=['A','B','C','D'];
const fmt=x=>x.toLocaleString(en?'en-GB':'de-AT',{minimumFractionDigits:1,maximumFractionDigits:1});
const signed=(x,pos=true)=>(x<0?'−':x>0&&pos?'+':'')+(Math.abs(x)>0&&Math.abs(x)<.05?Math.abs(x).toFixed(4).replace('.',en?'.':','):fmt(Math.abs(x)));
const index=arr=>arr.reduce((s,n,i)=>s*dims[i].length+n,0);
const read=(arr,col)=>fields[col][index(arr)];
// Geometry, envelope, heating, PV, operation, weather, thermal mass.
const state={base:[5,3,7,0,0,0,2],mode:2,measure:0,overrides:[null,null,null,null],picked:[true,true,true,true],page:0,preview:0};

let editing=-1,rows=[],base=[];
const groups=[[0,1],[2],[3,4],[5,6],[7],[8],[9]];
const floorCount=[1,2,2,2,4,5,7,1,2,3];
const family=en?['Detached house','Terraced house','Multi-family house','Apartment block','Retail','Office','School']:['Einfamilienhaus','Reihenhaus','Mehrfamilienhaus','Wohnblock','Handel','Büro','Schule'];
const memory=new Map();
function renderType(){
  const g=state.base[0],group=groups.findIndex(all=>all.includes(g));
  q('#ph-type').value=String(group);
  const box=q('#ph-storeys');
  box.replaceChildren();
  if(group===-1||groups[group].length===1){
    box.textContent=group===-1?t("4 angenommen", "4 assumed"):floorCount[g]+t(" im Modell", " in model");
    return;
  }
  for(const geo of groups[group]){
    const b=node('button','',floorCount[geo]);
    b.type='button';
    b.setAttribute('aria-pressed',String(geo===g));
    b.onclick=()=>{
      if(state.base[0]===geo)return;
      state.base[0]=geo;
      editor(-1);render();
      q('#ph-storeys [aria-pressed=true]').focus();
    };
    box.append(b);
  }
}
function node(tag,cls,value){
  const el=document.createElement(tag);
  if(cls)el.className=cls;
  if(value!==undefined)el.textContent=value;
  return el;
}
function makeChoices(s,i,unknown){
  labels[i].forEach((label,j)=>s.add(new Option(label,String(j))));
  if(unknown&&i<4)s.add(new Option(t("Weiß ich nicht", "Unknown"),'-1'));
}
function solve(){
  base=state.base.map((n,i)=>n===-1?defaults[i]:n);
  const [,h,heating,p]=base;
  const priority=[0,1,base[5]===0?4:5,6,3,9];
  const heat=priority.filter(v=>v!==heating).slice(0,3);
  const betterHull=h<7?7:8;
  const nextPv=p<2?2:3;
  let list;
  if(state.mode===0)list=heat.map(v=>({2:v}));
  if(state.mode===1)list=[0,1,2,3].filter(v=>v!==p).map(v=>({3:v}));
  if(state.mode===2){
    const heatA={2:heat[0]};
    const plus=h<8?{1:betterHull}:p<3?{3:nextPv}:{3:2};
    const full={...heatA,1:betterHull,3:nextPv};
    if(h===8&&p===3){full[3]=2}
    list=[heatA,plus,full];
  }
  const out=[base];
  state.overrides[0]=null;
  for(let i=1;i<4;i++){
    const original=Object.assign(base.slice(),list[i-1]);
    let c=state.overrides[i]?Object.assign(base.slice(),state.overrides[i]):original;
    if(out.some(prev=>index(prev)===index(c))){
      state.overrides[i]=null;
      c=original;
      if(out.some(prev=>index(prev)===index(c))){
        c=labels[2].map((t,v)=>Object.assign(original.slice(),{2:v})).find(a=>!out.some(prev=>index(prev)===index(a)));
      }
    }
    out.push(c);
  }
  return out;
}
function brief(a,i){
  const parts=[];
  if(i===0){
    if(state.mode===1)return a[3]?t("PV auf ", "PV on ")+roof[a[3]]+t(" % des Dachs", "% of roof"):t("Ohne PV", "No PV");
    if(state.mode===2)return name(2,a[2])+' · '+name(1,a[1]);
    return name(2,a[2]);
  }
  if(base[2]!==a[2])parts.push(name(2,a[2]));
  if(base[1]!==a[1])parts.push(a[1]<6?name(1,a[1]):t("Dämmpaket ", "Insulation ")+(a[1]-5)*10+' cm');
  if(base[3]!==a[3])parts.push(a[3]?'PV '+roof[a[3]]+' %':t("Ohne PV", "No PV"));
  if(base[4]!==a[4])parts.push(name(4,a[4]));
  return parts.join(' + ');
}

function paintHouse(){
  drawBuilding({q, rows, state, floorCount, base, letters, family, groups, roof, node, t});
}
function numberline(table,title,values,bold=false){
  const row=node('div','numberline');
  for(const text of [title,...values])row.append(node(bold?'strong':'span','',text));
  table.append(row);
}
function meter(value,min,max,mark,color,pe){
  const m=node('div','meter'),r=node('div','pair');
  const number=pe?signed(value):fmt(value);
  const digit=node('b','',number);
  r.append(digit);
  if(pe)r.append(node('small','',value>0?t("über Ziel", "above target"):value<0?t("unter Ziel", "below target"):t("am Ziel", "at target")));
  const track=node('div','rail'),bar=node('span'),rule=node('i');
  const pos=v=>(v-min)/(max-min||1)*100+'%';
  bar.style.background=color;
  bar.style.left=pos(Math.min(value,0));
  bar.style.width=Math.abs(value)/(max-min||1)*100+'%';
  rule.style.left=pos(mark);
  rule.style.background=pe?'var(--sub)':'var(--sun)';
  track.append(bar,rule);
  m.setAttribute('aria-label',(pe?t("Primärenergie ", "Primary energy "):'CO₂e ')+number);
  m.append(r,track);
  return m;
}
// Preserve the original V7 balances in every chart. The GIS adjustment only
// affects renewable district heating and is shown as a separate comparison.
function needsReview(a) {
  return a[2]===5 && ((read(a,'gis')>read(a,'PEI_saldo_target')) !== (read(a,'PEI_balance')>0));
}

function renderRows(){
  const balances=rows.map(a=>read(a,'PEI_balance')),ghgs=rows.map(a=>read(a,'GWP_lc_total'));
  const low=Math.min(0,...balances),high=Math.max(0,...balances),max=Math.max(340,...ghgs);
  const ambiguous=letters.filter((_,i)=>needsReview(rows[i]));
  const hits=letters.filter((l,i)=>balances[i]>0&&!ambiguous.includes(l));
  q('#ph-eligible').textContent=hits.length?t('Über Ziel · ','Above target · ')+hits.join(', '):t('Keine Variante über dem Ziel','No variant above target');
  if(ambiguous.length&&!hits.length)q('#ph-eligible').textContent=t("Zielvergleich prüfen", "Check target");
  q('#ph-fw').hidden=!rows.some(a=>a[2]===5);

  q('#ph-fw').textContent=ambiguous.length
    ? t('Zielvergleich offen für ','Check the target for ')+ambiguous.join(', ')+t('. Die Warmwasserkorrektur in PEXL GIS ändert das Vorzeichen. Angezeigt sind die V7-Werte.', '. The hot water adjustment in PEXL GIS reverses the sign. Values shown are from V7.')
    : t('Erneuerbare Fernwärme · V7-Werte ohne Warmwasserkorrektur von PEXL GIS.', 'Renewable district heating · V7 values exclude the PEXL GIS hot water adjustment.');
  q('#ph-peq').style.filter=hits.length?'none':'grayscale(.85)';
  q('#ph-pack').hidden=!rows.some(a=>a[1]>=6);
  const box=q('#ph-rows');box.replaceChildren();
  rows.forEach((a,i)=>{
    const row=node('div','cmp'),b=node('button','choose');
    b.type='button';b.dataset.view=String(i);
    b.setAttribute('aria-pressed',String(i===state.preview));
    b.setAttribute('aria-label',t('Skizze anzeigen','Show sketch')+' · '+letters[i]+' · '+brief(a,i));
    const title=node('span','caseTitle',brief(a,i));
    if(i===0)title.append(node('span','ref',t("Ausgangslage", "Baseline")));
    b.append(node('span','letter',letters[i]),title);
    b.onclick=()=>{
      state.preview=i;all('[data-view]').forEach((el,k)=>el.setAttribute('aria-pressed',String(i===k)));
      paintHouse();
    };
    const pe=balances[i],ghg=ghgs[i],unclear=ambiguous.includes(letters[i]);
    const status=meter(pe,low,high,0,unclear?'var(--warm)':'var(--peq)',true);
    if(unclear)status.querySelector('small').textContent=t("prüfen", "check");
    row.append(b,status,meter(ghg,0,max,320,'var(--blue)',false));
    if(i){
      const e=node('button','edit');e.type='button';e.setAttribute('aria-label',t('Variante '+letters[i]+' bearbeiten','Edit variant '+letters[i]));
      e.setAttribute('aria-expanded',String(editing===i));e.setAttribute('aria-controls','ph-editor');
      e.innerHTML='<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round" aria-hidden="true"><path d="M4 16 17 3Q18 2 19 3L21 5Q22 6 21 7L8 20 3 21Z M14 6 18 10"/></svg>';
      e.onclick=()=>editor(i);row.append(e);
    }
    box.append(row);
  });
  const table=q('#ph-table');table.replaceChildren();
  const add=(...args)=>numberline(table,...args);
  add(t("Primärenergie", "Primary energy"),letters,true);
  add(t("Projektwert", "Project value"),rows.map((a,i)=>signed(balances[i]+read(a,'PEI_saldo_target'))));
  add(t("Zielwert", "Target"),rows.map(a=>signed(read(a,'PEI_saldo_target'))));
  add(t("Differenz", "Difference"),balances.map(v=>signed(v)),true);
  add(t("Weitere Jahreswerte", "Other annual values"),letters,true);
  for(const [k,l] of [['heat',t('Heizwärmebedarf','Space heating demand')],['end',t("Endenergiebedarf", "Final energy demand")],['strom',t("Strombedarf", "Electricity demand")],['pv',t("PV-Ertrag", "PV generation")],['saldo',t("Strombilanz", "Electricity balance")]])add(l,rows.map(a=>signed(read(a,k),k==='saldo')));

  table.append(node('div','small',t('Jahreswerte in kWh je m² NGF. Der Projektwert entspricht dem Export abzüglich des Imports. Geschoßflächenzahl für die Zielberechnung: ', 'Annual values in kWh per m² NFA. Project value equals exports minus imports. Floor area ratio used for the target: ')+read(base,'FSI').toLocaleString(en?'en-GB':'de-AT',{minimumFractionDigits:2,maximumFractionDigits:2})));
  if(rows.some(a=>a[2]===5)){
    add(t("Projektwert korrigiert¹", "Adjusted value¹"),rows.map(a=>a[2]===5?signed(read(a,'gis')):'–'));
    add(t("Differenz korrigiert¹", "Adjusted difference¹"),rows.map(a=>a[2]===5?signed(read(a,'gis')-read(a,'PEI_saldo_target')):'–'));

    table.append(node('div','small',t('¹ PEXL GIS korrigiert bei erneuerbarer Fernwärme den Primärenergiefaktor für Warmwasser. Für den Vergleich oben und die Diagramme gelten die ursprünglichen V7-Werte.', '¹ PEXL GIS adjusts the primary energy factor for hot water from renewable district heating. The comparison and charts use the original V7 values.')));
  }
  add(t("CO₂e · kg/m² BGF", "CO₂e · kg/m² GFA"),letters,true);
  add(t("Baukonstruktion", "Construction"),rows.map(a=>fmt(read(a,'GWP_ee_total_construction'))));
  add(t("Betrieb", "Operation"),rows.map(a=>fmt(read(a,'GWP_lc_OE_total'))));
  add(t("Gesamt", "Total"),ghgs.map(fmt),true);
}
const plot=q('#ph-plot');
let redraw=0,attempt=0,started=false;
function queuePlot(){clearTimeout(redraw);redraw=setTimeout(drawPlot,20)}
function drawPlot(){
  if(state.page!==0)return;
  const id=state.measure,pe=id===0,thg=id===1;

  const idx=rows.map(index);
  const traces=reports[id].map(([key,role,token,de,english]) => {
    const total = key === 'GWP_lc_total';
    return {
      meta: {var_name:key, role}, name: t(de, english),
      type: total ? 'scatter' : 'bar',
      ...(total ? {mode:'markers'} : {}),
      marker: {color:color(token), ...(total ? {size:9,symbol:'diamond'} : {})}
    };
  });
  const compact=plot.clientWidth<590,foreground=getComputedStyle(root).color;

  const unit=thg?t('kg CO₂e/m² BGF','kg CO₂e/m² GFA'):pe?t('kWh PE/(m² NGF a)','kWh PE/(m² NFA yr)'):t('kWh/(m² NGF a)','kWh/(m² NFA yr)');
  q('#ph-description').textContent=metrics[id][1];
  if(!window.Plotly){
    if(attempt++<35){plot.textContent=t("Diagramme werden geladen …", "Loading charts …");redraw=setTimeout(drawPlot,180);return}
    plot.replaceChildren(node('div','small',t("Plotly ist nicht verfügbar. Beiträge in ", "Charts unavailable. Values in ")+unit));
    const grid=node('div','numbers');
    numberline(grid,t("Beitrag", "Contribution"),letters,true);
    for(const t of traces)numberline(grid,t.name.replaceAll('<br>',' '),idx.map(j=>fmt(fields[t.meta.var_name][j])));
    plot.append(grid);return;
  }
  if(!started){plot.replaceChildren();started=true}
  const chart=[],sum=[0,0,0,0],demand=[0,0,0,0],supply=[0,0,0,0];
  const scale=compact?10:12;
  const pointLabels=letters.map((l,i)=>l+' · '+brief(rows[i],i));
  const pair=!thg;
  for(const trace of traces){
    const key=trace.meta.var_name,role=trace.meta.role;
    trace.y=idx.map(j=>fields[key][j]);
    if(trace.y.every(v=>v===0)&&trace.type==='bar'&&!(pe&&key==='PEI_sub_PV'))continue;

    const side = role === 'Bedarf' ? t('Bedarf','Demand') : t('Deckung','Supply');
    trace.x=pair?[letters.slice(),letters.map(()=>side)]:letters.slice();
    trace.customdata=pointLabels;
    trace.hovertemplate='<b>%{customdata}</b><br>'+trace.name+'<br>%{y:.1f} '+unit+'<extra></extra>';
    if(trace.type==='bar'){
      trace.y.forEach((v,i)=>{if(role==='Bedarf')demand[i]+=v;else if(role==='Deckung')supply[i]+=v;else sum[i]+=Math.max(0,v)});
      trace.textposition='inside';trace.texttemplate='%{y:.1f}';trace.constraintext='inside';trace.textfont={size:scale};
    }
    chart.push(trace);
  }
  const top=Math.max(1,...sum,...demand,...supply,...(thg?[320]:[]));
  const bottom=thg?Math.min(0,...chart.flatMap(t=>t.y)):0;
  const shapes=[],annotations=[];
  if(thg){
    shapes.push({type:'line',xref:'paper',x0:0,x1:1,y0:320,y1:320,line:{color:color('thg-text'),width:1.8,dash:'dash'}});
  }
  if(pe){
    for(let i=0;i<4;i++){
      const x=2*i+.5,v=fields.PEI_balance[idx[i]],y=demand[i],z=supply[i];
      const line={color:color('peq'),width:1.8};
      for(const [x0,x1,y0,y1] of [[x,x,y,z],[x-.12,x+.12,y,y],[x-.12,x+.12,z,z]])shapes.push({type:'line',x0,x1,y0,y1,line});
      annotations.push({x,y:Math.max(y,z)+top*.035,yanchor:'bottom',showarrow:false,text:'<b>'+signed(v)+'</b>',font:{size:scale+1,color:foreground}});
    }
  }
  const layout={barmode:thg?'relative':'stack',separators:en?'.,':',.',showlegend:false,autosize:false,width:Math.floor(plot.clientWidth),height:310,
    margin:{t:8,b:pair?(compact?82:55):30,l:compact?45:55,r:9},paper_bgcolor:'rgba(0,0,0,0)',plot_bgcolor:'rgba(0,0,0,0)',
    font:{family:'Segoe UI, sans-serif',color:foreground,size:scale},hoverlabel:{namelength:-1},
    xaxis:{type:pair?'multicategory':'category',tickangle:compact&&pair?-55:0,showgrid:false,showdividers:true,dividercolor:'rgba(125,142,150,.52)',dividerwidth:1,fixedrange:true},
    yaxis:{range:[bottom*1.1,top*(pe?1.19:1.09)],gridcolor:'rgba(125,142,150,.29)',zerolinecolor:'rgba(125,142,150,.55)',griddash:'dot',fixedrange:true},
    uniformtext:{mode:'hide',minsize:10},annotations,shapes,hovermode:'closest',bargap:.22};
  const legend=q('#ph-legend');legend.replaceChildren();
  const config={displayModeBar:false,responsive:false,displaylogo:false,scrollZoom:false};
  Plotly.react(plot,chart,layout,config).then(()=>{
    legend.replaceChildren();
    chart.forEach((t,i)=>{
      const a=node('button','cursor-interaction'),swatch=node('i');
      a.type='button';a.setAttribute('aria-pressed','true');swatch.style.backgroundColor=t.marker?.color||'var(--sub)';
      if(t.type==='scatter')swatch.style.transform='rotate(45deg)';
      a.append(swatch,document.createTextNode(t.name.replaceAll('<br>',' ')));
      a.onclick=()=>{
        const on=a.getAttribute('aria-pressed')!=='true';
        a.setAttribute('aria-pressed',String(on));Plotly.restyle(plot,{visible:on?true:'legendonly'},[i]);
        if(pe){const hid=!!legend.querySelector('[aria-pressed=false]');Plotly.relayout(plot,{annotations:hid?[]:annotations,shapes:hid?[]:shapes})}
      };legend.append(a);
    });
  });
}
let lastWidth=0;
new ResizeObserver(entries=>{
  const w=Math.round(entries[0].contentRect.width);
  if(w!==lastWidth&&w){lastWidth=w;queuePlot()}
}).observe(plot);
function editor(i){
  editing=i;
  const active=i>0;
  q('#ph-editor').hidden=!active;
  q('#ph-controls').hidden=active;
  all('.edit').forEach((el,k)=>el.setAttribute('aria-expanded',String(i===k+1)));
  if(active){
    q('#ph-editor-title').textContent=t('Variante '+letters[i]+' anpassen','Edit variant '+letters[i]);
    all('[data-edit]').forEach(s=>s.value=String(rows[i][+s.dataset.edit]));
    validateEdit();
    q('[data-edit="1"]').focus();
  }
}
function validateEdit(){
  const draft=base.slice();
  all('[data-edit]').forEach(s=>draft[+s.dataset.edit]=+s.value);
  const same=rows.some((a,i)=>i!==editing&&index(a)===index(draft));
  q('#ph-duplicate').hidden=!same;
  q('#ph-apply').disabled=same;
  return draft;
}
function closeEditor(){
  const which=editing;
  editor(-1);
  all('.edit')[which-1]?.focus();
}
function count(){
  const n=state.picked.filter(Boolean).length;

  q('#ph-count').textContent=n?(n===1?t('1 Variante','1 variant'):n+t(' Varianten',' variants'))+' · '+state.picked.map((yes,i)=>yes?letters[i]:'').filter(Boolean).join(', '):t('Keine Variante ausgewählt','No variants selected');
  q('#ph-download').disabled=!n;
}

function downloadCsv(){
  const columns = [
    ['Variante','Variant'],['Gebäude','Building'],['Hülle','Envelope'],['Heizung','Heating'],
    ['Dach-PV','Rooftop PV'],[t("Betrieb", "Operation"),'Operation'],['Wetter','Weather'],['Speichermasse','Thermal mass'],
    ['NGF (m²)','NFA (m²)'],[t("Projektwert", "Project value"),'Project value'],['PEQ-Zielwert','PEQ target'],
    [t("Differenz", "Difference"),'Difference'],['THG (kg CO₂e/m² BGF, 2025–2075)','GHG (kg CO₂e/m² GFA, 2025–2075)'],
    ['Heizwärmebedarf','Space heating demand'],[t("Strombedarf", "Electricity demand"),'Electricity demand'],[t("PV-Ertrag", "PV generation"),'PV generation'],
    [t("Endenergiebedarf", "Final energy demand"),'Final energy demand'], ['Datensatz','Dataset'],['Mobilität','Mobility'],
    ['Projektwert PEXL GIS (kWh/(m² NGF a))','PEXL GIS project value (kWh/(m² NFA yr))'],
    ['Zielvergleich prüfen','Review target comparison']
  ];
  const header = columns.map(([de,english],i) =>
    t(de,english) + ([9,10,11,13,14,15,16].includes(i)?t(' (kWh/(m² NGF a))',' (kWh/(m² NFA yr))'):''));
  const csv = [header];
  rows.forEach((a,i)=>{
    if(!state.picked[i]) return;
    const target=read(a,'PEI_saldo_target'), delta=read(a,'PEI_balance');
    csv.push([letters[i], ...a.map((value,dimension)=>name(dimension,value)), db.area[a[0]],
      target+delta, target, delta, ...['GWP_lc_total','heat','strom','pv','end'].map(key=>read(a,key)),
      'V7 · PEXL 1.13.1_dev',t('ausgeschlossen','excluded'),
      a[2]===5 ? read(a,'gis') : '', needsReview(a) ? t('ja','yes') : '']);
  });
  const quote = value => typeof value==='number'
    ? value.toFixed(4).replace('.',en?'.':',')
    : '"'+value.replaceAll('"','""')+'"';
  const content = csv.map(row=>row.map(quote).join(en?',':';')).join('\r\n');
  const url=URL.createObjectURL(new Blob(['\uFEFF',content],{type:'text/csv;charset=utf-8'}));
  const link=document.createElement('a');
  link.href=url;
  link.download=t('PEXL-Gebaeudevergleich-V7.csv','PEXL-building-comparison-V7.csv');
  link.click();
  setTimeout(()=>URL.revokeObjectURL(url),2000);
}

function renderSelection(){
  const list=q('#ph-selection');list.replaceChildren();
  rows.forEach((a,i)=>{
    const l=node('label','choice'),c=node('input','cursor-interaction');
    c.type='checkbox';c.checked=state.picked[i];
    c.onchange=()=>{state.picked[i]=c.checked;count();};
    const desc=node('span','',letters[i]+' · '+(i?brief(a,i):t("Ausgangsgebäude", "Baseline")));
    desc.append(node('span','small',[name(1,a[1]),name(2,a[2]),roof[a[3]]+' % PV',name(4,a[4])].join(' · ')));
    l.append(c,desc);
    list.append(l);
  });
  count();
}
function render(){
  rows=solve();
  renderType();
  all('[data-base]').forEach(s=>s.value=String(state.base[+s.dataset.base]));
  all('[data-mode]').forEach(btn=>btn.setAttribute('aria-pressed',String(+btn.dataset.mode===state.mode)));
  q('#ph-metric').value=String(state.measure);
  const assumptions=state.base.map((n,i)=>n===-1?name(i,base[i]):'').filter(Boolean);
  q('#ph-guess').hidden=!assumptions.length;
  q('#ph-guess').textContent=t("Für das Beispiel angenommen · ", "Assumed for this example · ")+assumptions.join(' · ');
  all('select').forEach(el=>{el.setAttribute('data-tooltip',el.selectedOptions[0]?.textContent||'')});

  q('#ph-assume').textContent=[name(5,base[5]),en?name(6,base[6])+' thermal mass':['leichte','mittlere','schwere'][base[6]]+' Speichermasse',name(4,base[4])].join(' · ');
  q('#ph-model').textContent=t("Referenzgebäude · ", "Reference building · ")+fmt(db.area[base[0]])+t(" m² Nettogrundfläche", " m² net floor area");
  q('#ph-compare').hidden=state.page!==0;
  q('#ph-excel').hidden=state.page!==1;
  renderRows();
  paintHouse();
  q('#ph-reports').hidden=state.page!==0;
  if(!state.page)queuePlot();
  if(state.page===1)renderSelection();
}
function remember(){
  const key=[state.mode,...state.base.slice(1,5)].join('/');
  memory.set(key,{overrides:state.overrides.slice(),picked:state.picked.slice(),measure:state.measure});
}
function suggest(){
  state.preview=0;
  const prev=memory.get([state.mode,...state.base.slice(1,5)].join('/'));
  state.overrides=prev?.overrides.slice()||[null,null,null,null];
  state.picked=prev?.picked.slice()||[true,true,true,true];
  if(prev)state.measure=prev.measure;
  state.page=0;
  editor(-1);
  render();
}
family.forEach((s,i)=>q('#ph-type').add(new Option(s,String(i))));
q('#ph-type').add(new Option(t("Weiß ich nicht", "Unknown"),'-1'));
q('#ph-type').onchange=e=>{
  const chosen=+e.target.value;
  state.base[0]=chosen===-1?-1:groups[chosen].at(-1);
  editor(-1);render();
};
all('[data-base]').forEach(s=>{
  const i=+s.dataset.base;makeChoices(s,i,true);
  s.onchange=()=>{
    remember();
    state.base[i]=+s.value;
    if([5,6].includes(i)){editor(-1);render();}
    else suggest();
  };
});
all('[data-mode]').forEach(b=>b.onclick=()=>{
  if(state.mode===+b.dataset.mode)return;
  remember();
  state.mode=+b.dataset.mode;state.measure=0;suggest();
});
all('[data-edit]').forEach(s=>{makeChoices(s,+s.dataset.edit,false);s.onchange=validateEdit});
metrics.forEach(([label],i)=>q('#ph-metric').add(new Option(label,String(i))));
q('#ph-metric').onchange=e=>{state.measure=+e.target.value;queuePlot();};
q('#ph-apply').onclick=()=>{
  const draft=validateEdit(),over={};
  if(editing<1||q('#ph-apply').disabled)return;
  for(const d of [1,2,3,4])if(draft[d]!==base[d])over[d]=draft[d];
  state.overrides[editing]=over;state.preview=editing;render();closeEditor();
};
q('#ph-cancel').onclick=closeEditor;
q('#ph-next').onclick=()=>{state.page=1;state.preview=0;render();q('#ph-back').focus();};
q('#ph-back').onclick=()=>{state.page=0;render();q('#ph-next').focus();};

q('#ph-download').onclick=downloadCsv;
render();
