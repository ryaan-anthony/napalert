// Loaded in <head> before the page draws, so it never flashes the wrong colors.
/* SKY: the page's palette for a local time. Dark and light looks blend within themselves and swap at sunrise and sunset,
   because blending light text into dark text would pass through unreadable grey. */
const SKY=(()=>{
  const K='bg card key line ink soft rose sleep feed on warn act bed s1 s2 h1 h2 moon sun'.split(' '),L={
  night:'1c1219 291b24 35232e 48323e ecd8ca b99fa0 e2937c b39ac6 cfa669 1c1219 e2937c 7b3527 5d4569 21142a 46304f 2b1a26 1c1219 e6d6ec f3bd98',
  first:'2b1a2b 3a2538 493046 5f415a f5e0d4 cdb0b5 f09a80 bfa5d6 dcb070 23131f f09a80 7b3527 6d5080 3d2550 9c5264 4a2b41 2b1a2b eedff2 f7bd90',
  dawn:'fbe0d2 fff1e8 f3c6b4 e6bba8 43222f 78505b d9694f 9d7fc8 ad7a2a 2a1522 9c3a26 f3b39c 6b5096 f3a99b fbd3b4 e9a58f f6cdb5 6b5096 fff0c4',
  day:'c9e6f5 f3fafd b4d8ea b3d2e2 17303f 456170 dd6549 9385d3 a8761f 14222c a03a24 f3b39c 5b4d94 5db5e6 bfe6f5 8fcf9a b7e2ae 5b4d94 ffe683',
  late:'f4ecd6 fffaee e7d7b0 d6c69f 2b2b2b 5f5a4c d85f42 9580ce a0761c 1a1c1e 9a3822 f5b89a 60509a 86c3df fbe6b8 a5c78c c9d79c 60509a ffe683',
  gold:'fbdcb8 fff0da f3c78f e5b27c 442417 744d39 d7613f 9a7cc0 a87418 2a1510 98351b f8bd96 6b4a8c f2a65e f9d28f d98a4e f3bd7f 6b4a8c fff0b0',
  dusk:'2a1524 3a1f31 4a283e 623a50 f7dccb cfa9ab f0906f bd9dd2 dca65c 23131f f0906f 7b3527 6a4577 4a2350 a34a4c 5c2a42 2a1524 eedcf0 f9b17e'};
  const stars={night:.8,first:.35,dawn:0,day:0,late:0,gold:0,dusk:.35},rgb=h=>[0,2,4].map(i=>parseInt(h.substr(i,2),16)),pal={};for(const n in L)pal[n]=L[n].split(' ').map(rgb);
  // Sunrise and sunset in minutes after local midnight, from the date and time zone, for about 40 degrees north
  const sun=d=>{const y=d.getFullYear(),std=Math.max(new Date(y,0,1).getTimezoneOffset(),new Date(y,6,1).getTimezoneOffset()),N=Math.round((new Date(y,d.getMonth(),d.getDate())-new Date(y,0,1))/864e5)+1,R=Math.PI/180,dec=-23.44*R*Math.cos(2*Math.PI/365*(N+10)),B=2*Math.PI*(N-81)/364,eot=9.87*Math.sin(2*B)-7.53*Math.cos(B)-1.5*Math.sin(B),noon=720+std-eot-d.getTimezoneOffset(),H=Math.acos((Math.sin(-.833*R)-Math.sin(40*R)*Math.sin(dec))/(Math.cos(40*R)*Math.cos(dec)))/R*4;return[noon-H,noon+H]};
  function at(d){const[a,b]=sun(d),m=d.getHours()*60+d.getMinutes()+d.getSeconds()/60,S=[[0,'night'],[a-75,'night'],[a-12,'first'],[a,'first'],[a,'dawn'],[a+15,'dawn'],[a+50,'late'],[a+90,'day'],[b-110,'day'],[b-65,'late'],[b-15,'gold'],[b,'gold'],[b,'dusk'],[b+12,'dusk'],[b+75,'night'],[1441,'night']];
    let i=0;while(i<S.length-2&&m>=S[i+1][0])i++;const[t0,p]=S[i],[t1,q]=S[i+1],f=Math.min(1,Math.max(0,(m-t0)/((t1-t0)||1)));
    const o={};K.forEach((k,j)=>o[k]='#'+pal[p][j].map((v,c)=>Math.round(v+(pal[q][j][c]-v)*f).toString(16).padStart(2,'0')).join(''));o.stars=(stars[p]+(stars[q]-stars[p])*f).toFixed(2);o.light=m>=a&&m<b;return o}
  let was=null;
  function apply(d=new Date()){const o=at(d),e=document.documentElement;if(was!==null&&was!==o.light){e.classList.add('shift');setTimeout(()=>e.classList.remove('shift'),1800)}was=o.light;for(const k in o)if(k!=='light')e.style.setProperty('--'+k,o[k]);e.style.colorScheme=o.light?'light':'dark';const m=document.querySelector('meta[name=theme-color]');if(m)m.content=o.bg}
  apply();return{at,sun,apply};
})();
setInterval(()=>{if(!document.hidden)SKY.apply()},20000);
document.addEventListener('visibilitychange',()=>{if(!document.hidden)SKY.apply()});
document.addEventListener('turbo:load',()=>SKY.apply());
