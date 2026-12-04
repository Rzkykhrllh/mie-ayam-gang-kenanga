'use strict';
const RULES={day:180,cook:11,readyAt:.83,overAt:1.23,cruise:1.5,patience:105,gauge:1.55};
const stations=[['pesan','Pesan','Meja Pesanan'],['rebus','Rebus','Rebus Mi'],['topping','Topping','Tambah Topping'],['racik','Racik','Racik Bumbu'],['sajikan','Sajikan','Sajikan Pesanan']];
const ingredients={ayam:{name:'Ayam',sprite:'g'},pentol:{name:'Pentol',sprite:'h'},pangsit:{name:'Pangsit',sprite:'i'},daun:{name:'Daun Bawang',sprite:'j'}};
const seasonings={
  kecap:{name:'Kecap Manis'},
  cuka:{name:'Cuka'},
  tomat:{name:'Saus Tomat'},
  sambal:{name:'Saus Sambal'},
  merica:{name:'Merica'}
};
const orders=[
  {name:'Pak RT',actor:'rt',at:0,kind:'Keriting',items:{ayam:1,pangsit:2},spice:{merica:1},broth:'Pisah',line:'Mi keriting, ayam, dua pangsit. Mericanya dikit, kuahnya pisah, ya.'},
  {name:'Mbak Sari',actor:'sari',at:28,kind:'Kecil',items:{ayam:1,daun:1},spice:{kecap:1,cuka:1},broth:'Jadi Satu',line:'Mi kecil, ayam sama daun bawang. Kecap dan cuka dikit, terus kuahnya langsung siram.'},
  {name:'Dimas',actor:'dimas',at:60,kind:'Keriting',items:{ayam:1,pentol:1},spice:{sambal:2},broth:'Pisah',line:'Mi keriting, ayam sama pentol. Sambalnya dua, kuahnya pisahin, Bang.'}
];
const clamp=(n,lo=0,hi=1)=>Math.min(hi,Math.max(lo,n));
const currency=n=>'Rp'+Math.round(n).toLocaleString('id-ID');
const lower=s=>s.toLocaleLowerCase('id-ID');
const noodleSprite=kind=>kind==='Keriting'?'e':'f';
const basketSprite=kind=>kind==='Keriting'?'b':'c';
const makeState=()=>({page:'pesan',focus:0,active:null,elapsed:0,running:false,done:false,
  modal:null,next:1,lastArrivals:1,tip:0,noodle:'Keriting',pot:0,ingredient:null,seasoning:null,
  pots:[null,null,null,null],stock:[],people:orders.map(order=>({order,taken:null,bowl:null,result:null}))});
const visible=(state,p)=>state.elapsed>=p.order.at;
const activeFor=state=>state.people[state.active]||null;
const potRatio=(state,pot)=>(state.elapsed-pot.started)/RULES.cook;
const readiness=ratio=>ratio<RULES.readyAt?'Rebus':ratio<=RULES.overAt?'Siap angkat':'Kelewat';
function addPot(state,index){
  if(state.pots[index])return false;
  state.pots[index]={kind:state.noodle,started:state.elapsed,notified:false};
  state.pot=index;
  return true;
}
function lift(state,index){
  const pot=state.pots[index];
  if(!pot)return null;
  const ratio=potRatio(state,pot);
  const noodle={id:state.next++,kind:pot.kind,ratio};
  state.stock.push(noodle);
  state.pots[index]=null;
  return noodle;
}
function takeOrder(state,i){
  const p=state.people[i];
  if(!p||!visible(state,p)||p.result)return false;
  if(p.taken===null)p.taken=state.elapsed;
  state.active=i;
  return true;
}
function useStock(state,id){
  const p=activeFor(state);
  const i=state.stock.findIndex(n=>n.id===id);
  if(!p||p.bowl||i<0)return false;
  const [noodle]=state.stock.splice(i,1);
  p.bowl={noodle,toppings:[],spice:{},broth:null};
  return true;
}
function score(p,elapsed){
  const {order,bowl}=p;
  const waiting=Math.round(100*(.4*clamp(1-Math.max(0,p.taken-order.at-8)/RULES.patience)+
    .6*clamp(1-Math.max(0,elapsed-p.taken-45)/RULES.patience)));
  const n=bowl.noodle;
  const boil=Math.round(100*clamp(1-Math.max(0,Math.abs(n.ratio-1)-.15)/.8)*(n.kind===order.kind?1:.6));
  const mismatch=Object.keys(ingredients).reduce((sum,id)=>sum+
    Math.abs((order.items[id]||0)-bowl.toppings.filter(t=>t.id===id).length),0);
  const topping=Math.round(100*clamp(1-mismatch/Math.max(3,Object.values(order.items).reduce((a,b)=>a+b,0))));
  const spiceMismatch=Object.keys(seasonings).reduce((sum,id)=>sum+
    Math.max(0,Math.abs((order.spice[id]||0)-(bowl.spice[id]||0))-.15),0);
  const spice=Math.round(100*clamp(1-spiceMismatch/3));
  const broth=bowl.broth===order.broth?100:0;
  const scores=[waiting,boil,topping,spice,broth];
  const overall=Math.round(scores.reduce((a,b)=>a+b,0)/scores.length);
  return {scores,overall,tip:overall*40};
}
function serveOrder(state){
  const p=activeFor(state);
  if(!p?.bowl||p.result)return null;
  const result=score(p,state.elapsed);
  p.result=result;
  state.tip+=result.tip;
  state.modal={id:state.active,...result};
  return result;
}
