export function drawBuilding({q, rows, state, floorCount, base, letters, family, groups, roof, node, t}){
 const svg=q('#ph-art'),view=state.preview||0;
 const [g,,,solar]=rows[view],f=floorCount[g],terrace=g===2,block=g===5||g===6;
 const period=base[1],historic=period<2,mid=period>=2&&period<4,modern=period>=6;
 const court=block&&period<=1,school=g===9,office=g===8,shop=g===7;
 const hip=historic&&g<7&&!terrace;
 const lowGable=(office||school)&&period<=2||shop&&historic;
 const pitched=lowGable||(!hip&&!modern&&!block&&g<7&&(period<3||g<3));
 const W=[135,128,81,170,174,202,198,195,182,179][g],D=[98,92,96,98,97,96,95,115,105,107][g];
 const w=court?175:W,d=court?149:D,H=court?(f===7?96:81):[52,86,86,78,109,111,125,56,81,91][g];
 const slope=court?.365:.345,roofH=hip?(court?16:27):lowGable?(historic?25:21):pitched?33:4;
 const baseY=123-(w+d)*slope/2+(H+roofH)/2;
 const pt=([x,y,z=0])=>[+(200+(d-w)*.5+x-y).toFixed(2),+(baseY+(x+y)*slope-z).toFixed(2)];
 let out='';
 const add=s=>out+=s;
 const coords=vs=>vs.map(v=>pt(v).join(',')).join(' ');
 const poly=(vs,c,edge='none',sw=.7)=>add('<polygon points="'+coords(vs)+'" fill="'+c+'" stroke="'+edge+'" stroke-linejoin="round" stroke-width="'+sw+'"/>');
 const line=(vs,c,sw=.8)=>add('<polyline points="'+coords(vs)+'" fill="none" stroke="'+c+'" stroke-width="'+sw+'" stroke-linecap="round"/>');
 const rect=(x,y,a,b,c)=>add('<rect x="'+x+'" y="'+y+'" width="'+a+'" height="'+b+'" fill="'+c+'"/>');
 const plane=(x,y,a,b,z,c)=>poly([[x,y,z],[x+a,y,z],[x+a,y+b,z],[x,y+b,z]],c);
 const put=(x,y,z)=>pt([x,y,z]).join(' ');
 const tree=(x,y,k=1)=>{
   add('<g transform="translate('+put(x,y,0)+') scale('+k+')"><ellipse cx="5" cy="0" rx="16" ry="3" fill="#668571" opacity=".19"/><path d="M0 0v-31" stroke="#705944" stroke-width="2.6"/><path d="M-11-18Q-19-24-11-34Q-10-49 0-51Q8-51 12-36Q21-24 10-17Q-1-11-11-18" fill="#649277"/><path d="M-11-18Q-18-25-10-35Q-9-49 0-51Q8-48 5-34Q4-18-11-18" fill="#a5be79"/><path d="M1-5L0-38M0-21L-7-29M0-26L7-34" stroke="#416954" stroke-width="1.7" fill="none"/></g>');
 };
 function wall(x,y,length,side,inner=false){
   const bayN=Math.max(2,Math.round(length/(historic?18:shop?31:g<3?33:26)));
   const bay=length/bayN,sh=H/f,accent=historic?'#ab805b':'#9a7351';
   const plaster=historic?(period===1?(side?'#c99471':'#f0ceb0'):(side?'#d5bb94':'#f1debb')):modern?(side?'#bacdd0':'#fafbf8'):mid?(side?'#c5bca1':'#f4e3bf'):(side?'#b8c5c6':'#e9ebdf');
   add('<g transform="matrix('+(side?-1:1)+' '+slope+' 0 1 '+put(x,y,H)+')">');
   rect(0,0,length,H,inner?'#baa68d':plaster);
   if(historic){
     rect(0,H-sh,length,sh,side?'#b99f7c':'#d6bd95');
     for(let r=0;r<5;r++)rect(0,H-r*sh/5-.7,length,.65,'#ae916e');
     for(let i=0;i<bayN;i+=4)rect(i*bay,0,1.8,H-sh,'#fff2d6');
   }
   if((office||shop)&&!historic)rect(0,H*.16,length,H*.68,'#547983');
   if(!historic&&g>=3&&g<7&&period>=3)rect(bay*.27,0,bay*.7,H,modern?'#a8784f':'#a3b2a7');
   if(school&&!historic)rect(length*.45,0,length*.14,H,'#c79850');
   for(let j=0;j<f;j++){
     const y0=j*sh;
     if(historic&&j){rect(0,y0-.5,length,1,'#b89a79');rect(0,y0,length,1,'#faebcd')}
     if((office||school||shop)&&!historic)rect(0,y0+1,length,2.4,side?'#9caba8':'#f0ece4');
     for(let i=0;i<bayN;i++){
       const entry=!side&&!inner&&j===f-1&&i===(terrace?0:Math.floor(bayN/2));
       const bw=bay*(entry?.59:historic?.43:office||shop?.91:school?.82:modern?.68:.55);
       const xx=(i+.5)*bay-bw/2,yy=y0+sh*.2,hh=sh*(entry?.8:historic?.6:modern||office||shop?.68:.53);
       if(historic){
         rect(xx-1.6,yy-1.4,bw+3.2,hh+2.6,side?'#eddbb6':'#fff2d4');
         if(j>0&&j<f-1)add('<path d="M'+(xx-2)+' '+(yy-1.3)+'l'+(bw/2+2)+' -2.7 '+(bw/2+2)+' 2.7z" fill="#fff5df" stroke="#bca07e" stroke-width=".45"/>');
         rect(xx-2.2,yy+hh+1,bw+4.4,1.1,'#ab8d6a');
       }
       if(entry){
         const fill=historic?'#734a32':'#98643f';
         rect(xx,yy,bw,hh,fill);
         if(historic)add('<path d="M'+xx+' '+yy+'q'+(bw/2)+' '+(-sh*.4)+' '+bw+' 0" fill="'+fill+'"/>');
         rect(xx+bw*.13,yy+hh*.09,bw*.74,hh*.34,'#cfd9cf');
         rect(xx+bw*.49,yy,.8,hh,'#573b2b');
         if(!historic)rect(xx-2,yy-2,bw+4,2.4,'#405864');
         continue;
       }
       const glass=(i+3*j)%8===1&&!office?'#f1c781':side?'#51707a':'#7397a4';
       rect(xx,yy,bw,hh,'#344e5b');
       rect(xx+1,yy+1.3,bw-1.6,hh-2,glass);
       rect(xx+bw*.48,yy,.85,hh,historic?'#efdfbc':'#314c5b');
       if(historic||school||shop)rect(xx,yy+hh*.33,bw,.8,historic?'#f3e5c7':'#3e5d6e');
       if(!historic&&!side&&!inner&&g>=3&&g<7&&i%3===1&&j<f-1){
         rect(xx-3,yy+hh*.65,bw+6,hh*.38,period>=4?'#5e7d83':'#cfac83');
         rect(xx-4,yy+hh,bw+8,1.8,'#fffae9');
         for(let m=0;m<5;m++)rect(xx-2+(bw+4)*m/5,yy+hh*.65,.6,hh*.36,'#455f63');
       }
     }
   }
   rect(0,H-1.9,length,1.9,'#817865');
   rect(-.7,0,length+1.4,2.2,historic?'#aa855f':'#8c9a98');
   if(historic){rect(-1.5,-1,length+3,1.9,'#fff3d4');rect(-.5,2.8,length+1,1,'#f8eaca')}
   add('</g>');
 }
 function moduleRoof(ps,color,nx,ny,tiles=false){
   poly(ps,color,tiles?'#88412d':'#4e5961',.6);
   const lerp=(a,b,k)=>a.map((v,i)=>v+(b[i]-v)*k);
   const at=(u,v)=>lerp(lerp(ps[0],ps[1],u),lerp(ps[3],ps[2],u),v);
   if(tiles){
     const bands=court?4:hip?8:10,cols=terrace?15:31;
     for(let j=0;j<bands;j++){
       const v=j/bands,u=(j+1)/bands;
       if(j%3===0)poly([at(0,v),at(1,v),at(1,u),at(0,u)],'#ffcc871c');
       line([at(0,v),at(1,v)],'#823626a8',.72);
       line([at(0,v+.012),at(1,v+.012)],'#ffc59991',.52);
       for(let i=1;i<cols;i++){
         const x=(i-(j%2)*.5)/cols;
         line([at(x,v),at(x,u)],'#7633237d',.5);
       }
     }
   }
   if(!solar)return;
   const top=(1-Math.sqrt(roof[solar]/100))/2;
   for(let i=0;i<nx;i++)for(let j=0;j<ny;j++){
     const u=t=>top+(i+t)/nx*(1-2*top),v=t=>top+(j+t)/ny*(1-2*top);
     poly([at(u(.025),v(.04)),at(u(.975),v(.04)),at(u(.975),v(.96)),at(u(.025),v(.96))],(i+j)%3?'#143d60':'#1c5073','#9bc4db',.56);
     line([at(u(.48),v(.06)),at(u(.48),v(.94))],'#6c9cbe',.42);
   }
 }
 function chimney(x,y,z){
   poly([[x,y,z],[x+5,y,z],[x+5,y,z+13],[x,y,z+13]],'#b39a79');
   poly([[x+5,y,z],[x+5,y-5,z],[x+5,y-5,z+13],[x+5,y,z+13]],'#8b745a');
   plane(x-1,y-6,7,7,z+13,'#ecdbbc');
 }
 const lot=terrace?91:court?10:21;
 plane(-lot,-11,w+2*lot,d+27,0,'#c6d9c8');
 plane(-lot,d+4,w+2*lot,14,0,'#e0dbcf');
 plane(-lot,d+18,w+2*lot,9,0,'#bcc9c8');
 line([[-lot,d+23,0],[w+lot,d+23,0]],'#eef2f1',1.8);
 plane(6,6,w+5,d-1,0,'#9bafa3');
 const ghost=x=>{
   add('<g stroke="#709097" stroke-dasharray="4 3" stroke-width="1.4" fill="none" opacity=".78">');
   const outline=a=>[[a,0,0],[a,0,H],[a,d/2,H+(pitched?roofH:0)],[a,d,H],[a,d,0],[a,0,0]];
   const vs=outline(x),v2=outline(x+w);
   for(const a of [vs,v2,[vs[1],v2[1]],[vs[2],v2[2]],[vs[3],v2[3]],[vs[4],v2[4]],[[x,d,H/2],[x+w,d,H/2]]]){
     add('<polyline points="'+coords(a)+'"/>');
   }
   add('</g>');
 };
 if(terrace)ghost(-w);else{tree(-8,d-21,.92);tree(w-9,-6,.85)}
 if(court){
   plane(23,23,w-46,d-46,0,'#a1bd86');
   wall(27,27,w-54,false,true);wall(27,27,d-54,true,true);
   tree(w*.48,d*.46,1.2);tree(w*.43,d*.66,.85);
   poly([[w-27,27,H],[w-27,d-27,H],[w-27,d-27,0],[w-27,27,0]],'#b39e7a');
   poly([[27,d-27,H],[w-27,d-27,H],[w-27,d-27,0],[27,d-27,0]],'#c5b28a');
 }
 wall(0,d,w,false);
 if(!terrace)wall(w,0,d,true);
 else{
   const rise=pitched?roofH:0;
   poly([[w,0,0],[w,d,0],[w,d,H],[w,d/2,H+rise],[w,0,H]],'#c7d4d1','#6e8988');
   add('<g transform="matrix(-1 '+slope+' 0 1 '+put(w,0,H)+')">');
   for(let i=6;i<d+H;i+=7)add('<path d="M'+Math.max(0,i-H)+' '+Math.min(H,i)+'L'+Math.min(i,d)+' '+Math.max(0,i-d)+'" stroke="#86a4a1" stroke-width=".8"/>');
   add('</g>');
 }
 if(hip){
   const r=court?13:Math.min(d/2-2,40);
   const frame=(m,z)=>[[m,m,z],[w-m,m,z],[w-m,d-m,z],[m,d-m,z]];
   const a=frame(-1.3,H+1),b=frame(r,H+roofH),c=frame(27,H);
   if(!court)plane(r,r,w-2*r,d-2*r,H+roofH,'#bd5536');
   for(const i of [0,3,1,2]){
     const j=(i+1)%4;
     if(court)moduleRoof([c[j],c[i],b[i],b[j]],i%2?'#bd593b':'#973f2c',7,1,true);
     moduleRoof([a[i],a[j],b[j],b[i]],['#aa442d','#a5402c','#d6613a','#bb4d30'][i],8,court?1:2,true);
     line([b[i],b[j]],'#ea9364',1.8);
     line([a[i],b[i]],'#f6ae7a',1.4);
   }
   for(const x of [w*.2,w*.68])chimney(x,r,H+roofH-3);
   if(!solar){
     for(let i=0;i<5;i++){
       const x=18+i*(w-36)/4;
       add('<g transform="matrix(1 '+slope+' 0 1 '+put(x,d-4,H+5)+')"><path d="M-6 0v-8l6-4 6 4v8z" fill="#dbcaa8"/><path d="M-7-8l7-5 7 5" stroke="#893724" stroke-width="2" fill="none"/><rect x="-3.3" y="-7" width="6.6" height="6.4" fill="#3c5965"/></g>');
     }
   }
 }else if(pitched){
   const ridge=H+roofH;
   if(!terrace)poly([[w,0,H],[w,d,H],[w,d/2,ridge]],historic?'#d8b18c':mid?'#beac89':'#d4c7b1');
   const red=historic?'#d86038':mid?'#c75434':'#ad4936';
   for(const yy of [-2,d+2]){
     const pts=[[-1,yy,H],[w+1,yy,H],[w+1,d/2,ridge],[-1,d/2,ridge]];
     moduleRoof(pts,yy<0?'#a1402c':red,terrace?5:7,3,true);
     line([pts[1],pts[2]],'#963522',2.2);
     line([pts[0],pts[1]],'#873722',1.55);
   }
   line([[-1,d/2,ridge],[w+1,d/2,ridge]],'#8f3422',3.3);
   line([[-1,d/2,ridge+1],[w+1,d/2,ridge+1]],'#f1a173',1.7);
   if(lowGable){
     line([[w,4,H+1],[w,d/2,ridge-2],[w,d-4,H+1]],'#fff0d4',2.4);
     for(const y of [d*.42,d*.58])add('<g transform="matrix(-1 '+slope+' 0 1 '+put(w,y,H+roofH*.57)+')"><rect x="-3.5" y="-1.5" width="7" height="8" fill="#fbe8c6"/><rect x="-2.5" y="0" width="5" height="5.5" fill="#674938"/></g>');
     chimney(w*.78,d*.44,ridge-6);
   }
   chimney(w*.17,d*.41,ridge-8);
 }else{
   plane(-1,-1,w+2,d+2,H,'#fbfcf1');
   moduleRoof([[4,4,H],[w-4,4,H],[w-4,d-4,H],[4,d-4,H]],modern?'#91ac88':'#9ba9ac',terrace?5:9,5);
   if(!solar){
     for(let i=0;i<(shop?4:2);i++){
       const x=10+i*25;
       poly([[x,33,H],[x+18,33,H],[x+18,33,H+6],[x,33,H+6]],'#667983');
       poly([[x+18,33,H],[x+18,22,H],[x+18,22,H+6],[x+18,33,H+6]],'#43535c');
       plane(x,22,18,11,H+6,'#e0e5e0');
     }
   }
 }
 if(terrace){ghost(w);tree(-24,d+7,.84);tree(w+48,d+6,.83)}
 else {tree(w+9,d*.44,.87);tree(w*.32,d+9,.69);tree(w*.85,d+9,.87)}
 svg.innerHTML=out;
 const style=court?t('Gründerzeit · Blockrand mit Innenhof','Historic courtyard block'):terrace?t('Reihenmittelhaus','Mid-terrace house'):historic&&g<7?t('Gründerzeit','Historic building'):block?t('Wohnblock','Apartment block'):family[groups.findIndex(l=>l.includes(g))]+(lowGable?t(' · flaches Satteldach',' · low-pitched roof'):'');
 const caption=q('#ph-caption');
 const summary=letters[view]+' · '+style;
 const sub=(solar?roof[solar]+t(' % Dach-PV','% rooftop PV'):t('Ohne PV','No PV'))+(terrace?t(' · Schraffiert ist die Trennwand ohne Wärmefluss. V7 setzt Fenster in vier Richtungen an.',' · Hatching marks the party wall. V7 assumes windows in all four orientations.'):'');
 caption.replaceChildren(node('strong','',summary),node('span','',sub));
 svg.setAttribute('aria-label',summary+'. '+sub);
}
