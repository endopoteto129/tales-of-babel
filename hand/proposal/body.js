const $=(s,e=document)=>e.querySelector(s);
const CH={
 ren:{n:'レン',c:'#f0c75e',hair:'#4a3326',coat:'#24305e',sub:'手',line:'…頼む、力を貸して！'},
 raiga:{n:'ライガ',c:'#d8394a',hair:'#c3283a',coat:'#20264a',sub:'剣',line:'使え、レン！',dir:'↑'},
 lilica:{n:'リリカ',c:'#9a63e0',hair:'#7d55c7',coat:'#232b63',sub:'魔法',line:'しっかり読みなさいよね！',dir:'→'},
 bram:{n:'ブラム',c:'#6e9a5c',hair:'#8d8f93',coat:'#4b5560',sub:'盾',line:'僕が前に立ちます！',dir:'↓'},
 sierra:{n:'シエラ',c:'#2fb7a8',hair:'#efe3c2',coat:'#e9ecef',sub:'銃',line:'無茶しないでね、レン君',dir:'←'}};
const CAST=[
 ['ren','レン','トリガー：手','戦えない心優しい青年。トリガーが出ないと思われていたが、本当のトリガーは「誰とでも繋げるその手」。','50% 22%'],
 ['raiga','ライガ','剣／R1＋↑','ひびの入った剣しか出せない剣士。熱くて口が悪い。レンの最初の相棒で、OVLの「手のつなぎ方」を思いつく。','50% 20%'],
 ['lilica','リリカ','魔法／R1＋→','白紙だらけの魔導書しか出せない魔術師。書き写した術しか撃てず、詠唱が遅い。インディグネイションの相方。','50% 20%'],
 ['bram','ブラム','盾／R1＋↓','戦場から逃げた元騎士。身の丈の大盾で、とにかく前に立つ。旅の料理番。','50% 20%'],
 ['sierra','シエラ','銃／R1＋←','人を撃てない町医者。白い拳銃は癒しの弾も撃てる。からかい上手。','50% 20%'],
 ['nox','ノクス王','敵','昔滅ぼされた小国の王。黒い籠手「拒む手」で、触れたものを異界へ送る。レンと対になる手。','50% 20%']];
$('#castlist').innerHTML=CAST.map(([k,n,s,d,pos])=>`<figure style="--c:${(CH[k]||{c:'#5b3a8c'}).c};--pos:${pos}"><img src="art/${k}.jpg" alt="${n}の設定画" loading="lazy" onerror="this.remove()"><figcaption><b>${n}</b><i>${s}</i><br>${d}</figcaption></figure>`).join('');

const SCENES=[
{id:'s1',name:'① 手を借りる',lead:'素手のレンは弱いパンチしか出せない。R1＋十字キーで仲間の手を握ると、その仲間のスタイルに変わる。',
 steps:['素手のパンチ','R1＋↑で剣を借りる','□で剣のコンボ','△でバリアを斬る'],at:[0,2.2,3.6,7.2],dur:11.4,
 keys:[['□','攻撃','スタイルで技が変わる。技名は歴代テイルズの名前'],['R1+↑','仲間の力を借りる','十字キーの向き＝仲間。切り替えにゲージは使わない'],['△','スタイルアクション','その場面に効く一手。剣ならバリアを壊す']]},
{id:'s2',name:'② 4つのスタイル',lead:'スタイルアクションは、敵の厄介な行動への答え。「この敵にはこの仲間」が見た目でわかるように、敵の行動ごとに色と印を決めます。',
 steps:['剣×バリア','魔法×特殊詠唱','盾×突進','銃×リジェネ'],at:[0,7,14,21],dur:28,
 keys:[['△','スタイルアクション','範囲内の敵の厄介な行動を止める'],['×','回避','剣スタイルはジャスト回避の猶予が長い'],['□','攻撃','魔法は火力最大だが隙が大きい。銃は当てるたびに回復']]},
{id:'s3',name:'③ ダブルスタイル',lead:'R1を押したまま十字キーを2つ順に押し、R1を離すとふたり憑依。片手に剣、片手に魔導書。△は両方の効果を持つ。',
 steps:['R1押しっぱなしで2人選ぶ','ふたりのカットイン','剣と魔法のコンボ','△でバリアと詠唱を同時に'],at:[0,2.1,3.3,8.2],dur:12,
 keys:[['R1+↑→','R1を押したまま2つ押して離す','1つだけ押して離せば、ふつうの1人スタイル'],['□','ふたり専用コンボ','遠くでも空振りしない。剣は斬撃を飛ばす'],['△','合わせ技のアクション','剣魔法なら、バリアも詠唱も一度に止める']]},
{id:'s4',name:'④ オートガード',lead:'被弾した瞬間、一定の確率で憑依中の仲間が飛び出して庇ってくれる。仲間のカットインが入り、ダメージは0。',
 steps:['敵の攻撃','仲間が飛び出す','防いだ！'],at:[0,1.5,2.5],dur:6,
 keys:[['','操作なし','確率で発動。盾スタイル中は発動しやすい(案)'],['','庇うのは憑依中の仲間','ダブル中はどちらかが出る'],['','ダメージ0','直後に□でつなぐと反撃しやすい']]},
{id:'s5',name:'⑤ OVL と 秘奥義',lead:'OVLゲージが満タンの時にL3＋R3。4人全員とつながり、弱いパンチが超強力なラッシュに。OVL中に秘奥義ゲージが満タンになると、ランダムな仲間とふたりで秘奥義。',
 steps:['L3＋R3でOVL','4人のカットイン','掛け声とラッシュ','秘奥義'],at:[0,1.2,2.6,8],dur:15.5,
 keys:[['L3+R3','OVL発動','OVLゲージは攻撃・被弾・ジャスト回避でたまる'],['□','超パンチのラッシュ','仲間が順に掛け声。連打するほど秘奥義ゲージが伸びる'],['','秘奥義は自動','満タンの瞬間、ランダムな仲間とふたりで放つ']]}];

const keySvg=k=>{const btn={'□':'<rect x="15" y="15" width="18" height="18" fill="none" stroke="#f08fc0" stroke-width="3.5"/>','△':'<path d="M24 13 35 32H13Z" fill="none" stroke="#5fd3b4" stroke-width="3.5"/>','×':'<path d="M15 15 33 33M33 15 15 33" stroke="#86b4f5" stroke-width="3.5"/>','○':'<circle cx="24" cy="24" r="9" fill="none" stroke="#f07a7a" stroke-width="3.5"/>'}[k];
 if(btn)return `<svg viewBox="0 0 48 48" role="img" aria-label="${k}ボタン"><circle cx="24" cy="24" r="23" fill="#1b2145" stroke="#f0c75e"/>${btn}</svg>`;
 if(!k)return `<svg viewBox="0 0 48 48" aria-hidden="true"><circle cx="24" cy="24" r="23" fill="none" stroke="#b98a2c" stroke-dasharray="4 4"/><circle cx="24" cy="24" r="6" fill="#b98a2c"/></svg>`;
 return k.split('+').map(s=>`<svg viewBox="0 0 48 48" role="img" aria-label="${s}"><rect x="1" y="9" width="46" height="30" rx="8" fill="#1b2145" stroke="#f0c75e"/><text x="24" y="30" text-anchor="middle" font-size="${s.length>2?13:17}" font-weight="700" fill="#fff">${s}</text></svg>`).join('')};
$('#scenes').innerHTML=SCENES.map(d=>`<section id="${d.id}"><div class="p"><h2>${d.name}</h2><p class="lead">${d.lead}</p></div>
<div class="stage"><canvas width="1440" height="810" role="img" aria-label="${d.name}の動き：${d.steps.join('、')}"></canvas><button class="play" type="button">止める</button></div>
<div class="steps">${d.steps.map(s=>`<button type="button">${s}</button>`).join('')}</div>
<div class="p"><div class="keys">${d.keys.map(k=>`<div class="key"><div class="k">${keySvg(k[0])}</div><div><b>${k[1]}</b><span>${k[2]}</span></div></div>`).join('')}</div></div></section>`).join('');

const STY=[
 ['剣','#d8394a','近接・シンプル。回避の猶予が長い','虎牙破斬 → 秋沙雨 → 魔神剣','バリアブレイク：範囲の敵のバリアを壊す斬撃','物理攻撃↑'],
 ['魔法','#9a63e0','遠距離・火力最大、隙が大きい','ファイアボール → アイシクル → ライトニング','詠唱封じ：範囲の敵の特殊詠唱を止める','魔法攻撃↑'],
 ['盾','#6e9a5c','近接・盾攻撃中は被ダメージ減','シールドバッシュ → 獅子戦吼 → 守護方陣','盾受け：範囲の敵の突進を止める','物理防御↑'],
 ['銃','#2fb7a8','遠距離・当てるたびにHP回復','連射 → 跳弾 → 狙撃(技名は仮)','再生封じ：範囲の敵のリジェネを止める','魔法防御↑'],
 ['剣＋魔法','linear-gradient(90deg,#d8394a 50%,#9a63e0 50%)','攻撃特化。遠くも戦えるが近いほど強い','魔神剣 → ファイアボール → 魔神剣 → ライトニング → 魔王炎撃波','バリアと特殊詠唱を同時に止める斬撃を飛ばす','物理攻撃↑ 魔法攻撃↑'],
 ['剣＋盾','linear-gradient(90deg,#d8394a 50%,#6e9a5c 50%)','近接特化。押し込み続ける','シールドバッシュ → 虎牙破斬 → 獅子戦吼 → 秋沙雨','バリアと突進を止める踏み込み斬り','物理攻撃↑ 物理防御↑'],
 ['剣＋銃','linear-gradient(90deg,#d8394a 50%,#2fb7a8 50%)','手数特化。斬って撃って途切れない','散沙雨 → 連射 → 秋沙雨 → 跳弾 → 閃空裂破','バリアとリジェネを止める連撃','物理攻撃↑ 魔法防御↑'],
 ['魔法＋盾','linear-gradient(90deg,#9a63e0 50%,#6e9a5c 50%)','安全と火力の両立。盾を構えたまま詠唱','守護方陣 → ファイアボール → アイシクル → インディグネイト(弱)','特殊詠唱と突進を止める障壁','魔法攻撃↑ 物理防御↑'],
 ['魔法＋銃','linear-gradient(90deg,#9a63e0 50%,#2fb7a8 50%)','遠距離特化。近づかせない','連射 → アイシクル → 跳弾 → サンダーブレード','特殊詠唱とリジェネを止める魔弾','魔法攻撃↑ 魔法防御↑'],
 ['盾＋銃','linear-gradient(90deg,#6e9a5c 50%,#2fb7a8 50%)','守り特化。盾の陰から撃ち、撃つたび回復','シールドバッシュ → 連射 → 獅子戦吼 → 狙撃','突進とリジェネを止める制圧射撃','物理防御↑ 魔法防御↑']];
$('#styles').innerHTML=STY.map(r=>`<tr><th><span style="background:${r[1]}"></span>${r[0]}</th><td>${r[2]}</td><td class="arte">${r[3]}</td><td>${r[4]}</td><td>${r[5]}</td></tr>`).join('');
$('#bars').innerHTML=[['HP','#4fa36c',100,'いつも'],['OVLゲージ','#f0c75e',70,'いつも。満タンでL3＋R3'],['秘奥義ゲージ','#d8394a',45,'OVL中だけ。満タンで自動発動']].map(r=>`<div class="r"><b>${r[0]}</b><div><i style="background:${r[1]};width:${r[2]}%"></i><small>${r[3]}</small></div></div>`).join('');
$('#asks').innerHTML=[
 '<b>コンセプトアートの方向</b>：バベルで選んだ「色数を絞ったグラフィック」を土台に、テーマ色を「紺の夜空と金の糸」にしました。このままでよいか。',
 '<b>仲間4人の名前と人物像</b>(ライガ・リリカ・ブラム・シエラ、敵はノクス王)。名前やキャラはまだ仮です。',
 '<b>銃の技名</b>：歴代テイルズに拳銃の定番技が少ないため、いまは仮の名前です。ほかの秘奥義(剣・盾・銃の仲間との技)も、使いたい歴代の名前があれば教えてください。',
 '<b>オートガードの確率</b>：まず20%、盾スタイル中は35%で試す予定です。',
 '<b>体験版の範囲</b>：4スタイル＋ダブル全6種＋OVL＋秘奥義を全部使える状態から始める予定です(ストーリー版1章では剣と魔法の2人から)。'].map(s=>`<li>${s}</li>`).join('');

/* ---------- 描画 ---------- */
const V=960,H=540,G=448;
const N='#1b2145',Y='#f0c75e',C='#fff6e0',INK='#0d1130';
const cl=(x,a=0,b=1)=>Math.min(b,Math.max(a,x)),ease=x=>1-(1-x)**3,mix=(a,b,t)=>a+(b-a)*t;
let c;
const FACE={};
['raiga','lilica','bram','sierra','ren'].forEach(k=>{const i=new Image();i.src='art/face_'+k+'.webp';FACE[k]=i});
const bgImg=new Image();bgImg.src='art/battle_bg.jpg';

function bg(t,tint){
 if(bgImg.complete&&bgImg.naturalWidth){c.drawImage(bgImg,0,0,V,H);c.fillStyle='#1b214533';c.fillRect(0,0,V,H)}
 else{const g=c.createLinearGradient(0,0,0,G);g.addColorStop(0,'#141a3d');g.addColorStop(.7,'#2c3770');g.addColorStop(1,'#4b4a7a');c.fillStyle=g;c.fillRect(0,0,V,G);
  c.fillStyle='#f6e7c033';for(let i=0;i<40;i++){c.fillRect((i*137)%V,(i*71)%300,2,2)}
  c.fillStyle='#252c5c';c.beginPath();c.moveTo(0,G);for(let x=0;x<=V;x+=60)c.lineTo(x,G-60-40*Math.sin(x*.013)-25*Math.sin(x*.031));c.lineTo(V,G);c.fill();
  c.fillStyle='#1d2450';c.beginPath();c.moveTo(0,G);for(let x=0;x<=V;x+=40)c.lineTo(x,G-24-18*Math.sin(x*.02+1));c.lineTo(V,G);c.fill()}
 const g2=c.createLinearGradient(0,G,0,H);g2.addColorStop(0,'#3a3f6e');g2.addColorStop(1,'#1b2145');c.fillStyle=g2;c.fillRect(0,G,V,H-G);
 c.fillStyle='#f0c75e22';c.fillRect(0,G,V,2);
 if(tint){c.fillStyle=tint;c.fillRect(0,0,V,H)}}

/* ポーズ：前傾, 前の腕, 後ろの腕, 足の開き, しゃがみ */
const POSE={idle:[3,1.15,1.45,16,0],ready:[8,.55,1.0,24,4],punch:[14,0,1.25,30,2],up:[6,-1.9,1.2,24,0],down:[16,.85,1.4,32,6],thrust:[18,-.05,1.35,36,8],
 cast:[-2,-.45,.4,20,0],brace:[12,.05,.35,36,12],shoot:[3,-.06,1.2,20,0],dodge:[-22,2.0,2.3,26,18],hurt:[-16,2.4,2.6,20,6],guard:[10,-.4,.2,34,10],rush:[20,-.1,1.4,38,10],rush2:[18,.2,-.1,36,8],cheer:[0,-1.2,-1.4,20,0]};
function poseAt(ks,t){let i=0;while(i<ks.length-1&&ks[i+1][0]<=t)i++;const k=ks[i],p=ks[Math.max(0,i-1)];const q=i?ease(cl((t-k[0])/.12)):1,qx=i?ease(cl((t-k[0])/(k[3]??.2))):1;
 const a=POSE[p[2]],b=POSE[k[2]];return{x:mix(p[1],k[1],qx),y:mix(p[4]||0,k[4]||0,qx),p:a.map((v,j)=>mix(v,b[j],q)),name:k[2],lt:t-k[0]}}

function limb(x0,y0,x1,y1,w,col){c.strokeStyle=INK;c.lineWidth=w+4;c.lineCap='round';c.beginPath();c.moveTo(x0,y0);c.lineTo(x1,y1);c.stroke();c.strokeStyle=col;c.lineWidth=w;c.beginPath();c.moveTo(x0,y0);c.lineTo(x1,y1);c.stroke()}
/* 人物。who=ren|raiga|...  o.f=向き(1右), o.s=大きさ, o.a=透明度, o.ghost=色だけの霊体 */
function person(who,x,y0,P,o={}){
 const ch=CH[who],s=(o.s||1)*1.18,f=o.f||1,[lean,aF,aB,st,cr]=P;
 const base=G-y0;const hip=[x,base-92*s+cr*s],sh=[x+lean*s*f,base-158*s+cr*s],hd=[x+lean*1.25*s*f,base-186*s+cr*s];
 c.save();c.globalAlpha*=o.a??1;
 if(o.ghost){c.shadowColor=ch.c;c.shadowBlur=24}
 const col=k=>o.ghost?ch.c:k;
 // 影
 if(!o.ghost&&!y0){c.fillStyle='#0d113066';c.beginPath();c.ellipse(x,G+4,42*s,7*s,0,0,7);c.fill()}
 // マフラー(レン)
 if(who=='ren'&&!o.ghost){const tt=(o.t||0);c.fillStyle='#c22a40';c.strokeStyle=INK;c.lineWidth=2.5;c.beginPath();c.moveTo(sh[0]-4*f,sh[1]-6);
  for(let i=1;i<=6;i++){c.lineTo(sh[0]-f*i*16*s,sh[1]+i*3*s+Math.sin(tt*9+i)*6*s)}for(let i=6;i>=1;i--){c.lineTo(sh[0]-f*i*16*s,sh[1]+i*3*s+10*s+Math.sin(tt*9+i)*6*s)}c.closePath();c.fill();c.stroke()}
 // 後ろの腕・足
 const hand=(a,len)=>[sh[0]+Math.cos(a)*len*s*f,sh[1]+Math.sin(a)*len*s];
 const hb=hand(aB,58);limb(sh[0],sh[1],hb[0],hb[1],11*s,col(o.dark||ch.coat));
 limb(hip[0],hip[1],x-st*s*f,G-y0,14*s,col('#20243f'));
 // 上着のすそ
 {const sw=Math.sin((o.t||0)*7)*4*s;c.fillStyle=col(ch.coat);c.strokeStyle=INK;c.lineWidth=3;c.beginPath();c.moveTo(hip[0]-15*s,hip[1]-6*s);c.lineTo(hip[0]+15*s,hip[1]-6*s);c.lineTo(hip[0]+(14+lean*.3)*s*f+sw,hip[1]+46*s);c.lineTo(hip[0]-(30+Math.abs(lean)*.6)*s*f+sw,hip[1]+40*s);c.closePath();c.fill();c.stroke();
  if(!o.ghost&&who!='ren'){c.fillStyle=ch.c;c.beginPath();c.moveTo(hip[0]-(30+Math.abs(lean)*.6)*s*f+sw,hip[1]+40*s);c.lineTo(hip[0]-(22)*s*f+sw,hip[1]+44*s);c.lineTo(hip[0]-8*s*f,hip[1]);c.closePath();c.fill()}}
 // 胴
 c.fillStyle=col(ch.coat);c.strokeStyle=INK;c.lineWidth=3;c.beginPath();c.moveTo(sh[0]-17*s,sh[1]-4*s);c.lineTo(sh[0]+17*s,sh[1]-4*s);c.lineTo(hip[0]+15*s,hip[1]+12*s);c.lineTo(hip[0]-15*s,hip[1]+12*s);c.closePath();c.fill();c.stroke();
 if(!o.ghost){c.fillStyle=who=='ren'?'#efe4c8':ch.c;c.beginPath();c.moveTo(sh[0]-5*s,sh[1]-4*s);c.lineTo(sh[0]+7*s,sh[1]-4*s);c.lineTo(hip[0]+4*s,hip[1]+8*s);c.lineTo(hip[0]-6*s,hip[1]+8*s);c.closePath();c.fill()}
 limb(hip[0],hip[1],x+st*s*f,G-y0,14*s,col('#262b4a'));if(!o.ghost){for(const fx of[x+st*s*f,x-st*s*f]){c.fillStyle='#3a2a2a';c.beginPath();c.roundRect(fx-8*s,G-y0-14*s,20*s*f,15*s,4);c.fill()}}
 // 頭
 c.fillStyle=col('#f3d9bd');c.beginPath();c.arc(hd[0],hd[1],17*s,0,7);c.fill();c.stroke();
 c.fillStyle=col(ch.hair);c.beginPath();c.moveTo(hd[0]-20*s*f,hd[1]+6*s);
 for(let i=0;i<7;i++){const a=Math.PI*(1.05+i*.16);c.lineTo(hd[0]+Math.cos(a)*24*s*f-(i%2?0:6*s*f),hd[1]+Math.sin(a)*22*s-(i%2?0:5*s))}
 c.lineTo(hd[0]+16*s*f,hd[1]-2*s);c.quadraticCurveTo(hd[0],hd[1]-10*s,hd[0]-10*s*f,hd[1]+10*s);c.closePath();c.fill();c.stroke();
 if(!o.ghost){c.fillStyle=INK;c.fillRect(hd[0]+8*s*f-(f<0?3:0),hd[1]-1*s,3*s,5*s)}
 // 前の腕
 const hf=hand(aF,58);limb(sh[0],sh[1],hf[0],hf[1],12*s,col(o.dark||ch.coat));
 c.fillStyle=col('#f3d9bd');c.beginPath();c.arc(hf[0],hf[1],7*s,0,7);c.fill();c.stroke();
 if(o.glow){c.fillStyle=Y;c.globalAlpha=.6+.3*Math.sin((o.t||0)*20);c.beginPath();c.arc(hf[0],hf[1],12*s,0,7);c.fill();c.globalAlpha=o.a??1}
 c.restore();
 return{hf,hb,hd,sh,aF,aB,f,s}}

/* 武器 */
function sword(h,a,f,col='#d8394a',len=96){c.save();c.translate(h[0],h[1]);c.scale(f,1);c.rotate(a-.25);
 c.fillStyle='#e9e4dc';c.strokeStyle=INK;c.lineWidth=2.5;c.beginPath();c.moveTo(8,-5);c.lineTo(len,-3);c.lineTo(len+12,4);c.lineTo(8,5);c.closePath();c.fill();c.stroke();
 c.strokeStyle=col;c.lineWidth=3;c.shadowColor=col;c.shadowBlur=10;c.beginPath();c.moveTo(len*.45,-3);c.lineTo(len*.5,1);c.lineTo(len*.55,-2);c.lineTo(len*.6,3);c.stroke();c.shadowBlur=0;
 c.fillStyle=Y;c.fillRect(2,-9,6,18);c.fillStyle='#3a2a2a';c.fillRect(-12,-3,14,6);c.restore()}
function book(h,t,col='#9a63e0'){const x=h[0],y=h[1]-26+Math.sin(t*4)*3;c.save();c.shadowColor=col;c.shadowBlur=18;c.fillStyle='#2a2f6a';c.strokeStyle=INK;c.lineWidth=2.5;
 c.beginPath();c.moveTo(x-26,y-12);c.lineTo(x,y-6);c.lineTo(x+26,y-12);c.lineTo(x+26,y+10);c.lineTo(x,y+16);c.lineTo(x-26,y+10);c.closePath();c.fill();c.stroke();
 c.fillStyle='#fff6e0';c.beginPath();c.moveTo(x-22,y-9);c.lineTo(x-1,y-4);c.lineTo(x-1,y+12);c.lineTo(x-22,y+7);c.fill();c.beginPath();c.moveTo(x+22,y-9);c.lineTo(x+1,y-4);c.lineTo(x+1,y+12);c.lineTo(x+22,y+7);c.fill();
 c.strokeStyle=col;c.lineWidth=1.5;for(let i=0;i<3;i++){c.beginPath();c.moveTo(x-18,y-3+i*4);c.lineTo(x-5,y+i*4);c.stroke()}c.restore()}
function shield(h,f,big=1){c.save();c.translate(h[0]+8*f,h[1]-6);c.scale(f*big,big);c.fillStyle='#8f98a3';c.strokeStyle=INK;c.lineWidth=3;c.beginPath();c.roundRect(-8,-62,36,108,8);c.fill();c.stroke();
 c.fillStyle='#6e9a5c';c.beginPath();c.roundRect(-2,-54,24,92,5);c.fill();c.fillStyle=Y;c.beginPath();c.moveTo(10,-30);c.lineTo(18,-10);c.lineTo(10,10);c.lineTo(2,-10);c.fill();c.restore()}
function gun(h,a,f){c.save();c.translate(h[0],h[1]);c.scale(f,1);c.rotate(a);c.fillStyle='#f1f2f4';c.strokeStyle=INK;c.lineWidth=2.5;c.beginPath();c.moveTo(-4,-8);c.lineTo(30,-8);c.lineTo(30,0);c.lineTo(6,0);c.lineTo(2,14);c.lineTo(-8,14);c.closePath();c.fill();c.stroke();c.fillStyle='#2fb7a8';c.fillRect(8,-6,10,3);c.restore()}
function hold(r,style,t){const [w1,w2]=style;const one=(w,h,a)=>{if(w=='sword')sword(h,a,r.f);if(w=='book')book(h,t);if(w=='shield')shield(h,r.f);if(w=='gun')gun(h,a,r.f)};
 if(w1)one(w1,r.hf,r.aF);if(w2)one(w2,r.hb,r.aB)}

/* 敵 */
function enemy(kind,x,t,o={}){const sh=o.shake?Math.sin(t*90)*5:0;x+=sh;c.save();c.fillStyle='#0d113066';c.beginPath();c.ellipse(x,G+4,kind=='boar'?90:55,9,0,0,7);c.fill();
 c.strokeStyle=INK;c.lineWidth=3;
 if(kind=='knight'){c.fillStyle='#3b4270';c.beginPath();c.moveTo(x-38,G);c.lineTo(x-30,G-110);c.lineTo(x-44,G-150);c.lineTo(x+40,G-150);c.lineTo(x+30,G-110);c.lineTo(x+38,G);c.closePath();c.fill();c.stroke();
  c.fillStyle='#262c55';c.beginPath();c.arc(x,G-176,26,0,7);c.fill();c.stroke();c.fillStyle='#ff4458';c.fillRect(x-20,G-180,22,5);
  c.fillStyle='#596191';c.beginPath();c.roundRect(x-72,G-130,26,70,6);c.fill();c.stroke()}
 if(kind=='mage'){const y=G-20+Math.sin(t*3)*6;c.fillStyle='#3a2b5e';c.beginPath();c.moveTo(x,y-200);c.lineTo(x+46,y-120);c.lineTo(x+52,y);c.lineTo(x-52,y);c.lineTo(x-46,y-120);c.closePath();c.fill();c.stroke();
  c.fillStyle=INK;c.beginPath();c.arc(x-6,y-150,20,0,7);c.fill();c.fillStyle='#c78bff';c.fillRect(x-18,y-152,12,4);c.strokeStyle='#8c6a3a';c.lineWidth=5;c.beginPath();c.moveTo(x-60,y);c.lineTo(x-70,y-210);c.stroke()}
 if(kind=='boar'){const y=G-(o.jump||0);c.fillStyle='#5b3d3a';c.beginPath();c.ellipse(x,y-70,92,58,0,0,7);c.fill();c.stroke();c.fillStyle='#43302f';c.beginPath();c.ellipse(x-80,y-62,38,34,0,0,7);c.fill();c.stroke();
  c.fillStyle='#f6efe0';c.beginPath();c.moveTo(x-108,y-50);c.quadraticCurveTo(x-130,y-70,x-120,y-96);c.lineTo(x-104,y-60);c.fill();c.stroke();c.fillStyle='#ff4458';c.fillRect(x-96,y-78,10,6);
  for(const lx of[-50,-20,30,60])limb(x+lx,y-30,x+lx+(o.run?Math.sin(t*30+lx)*12:0),y,16,'#43302f');c.fillStyle='#2a1f22';c.beginPath();c.moveTo(x-20,y-128);c.lineTo(x+40,y-140);c.lineTo(x+60,y-118);c.fill()}
 if(kind=='treant'){c.fillStyle='#3e5a3a';c.beginPath();c.moveTo(x-48,G);c.quadraticCurveTo(x-60,G-120,x-20,G-170);c.quadraticCurveTo(x+30,G-200,x+50,G-150);c.quadraticCurveTo(x+64,G-80,x+48,G);c.closePath();c.fill();c.stroke();
  c.fillStyle='#2b402b';c.beginPath();c.arc(x-30,G-190,34,0,7);c.arc(x+30,G-196,30,0,7);c.fill();c.fillStyle='#ffdf5e';c.fillRect(x-22,G-130,9,9);c.fillRect(x+4,G-130,9,9)}
 if(kind=='boss'){c.fillStyle='#2a2f55';c.beginPath();c.moveTo(x-90,G);c.lineTo(x-70,G-180);c.lineTo(x-100,G-250);c.lineTo(x+100,G-250);c.lineTo(x+70,G-180);c.lineTo(x+90,G);c.closePath();c.fill();c.stroke();
  c.fillStyle='#1a1e3e';c.beginPath();c.arc(x,G-290,44,0,7);c.fill();c.stroke();c.fillStyle='#b56bff';c.fillRect(x-34,G-296,40,8);c.fillStyle='#b56bff55';c.beginPath();c.arc(x,G-150,40,0,7);c.fill()}
 if(o.flash){c.globalCompositeOperation='lighter';c.globalAlpha=o.flash;c.fillStyle='#fff';c.fillRect(x-130,G-320,260,320)}
 c.restore()}

/* 効果 */
function slash(x,y,r,a0,a1,t,col='#fff6e0',w=.38){if(t<0||t>.34)return;const q=ease(cl(t/.12)),fd=1-cl((t-.12)/.22);c.save();c.globalAlpha=fd;c.translate(x,y);
 const e=mix(a0,a1,q),b=mix(a0,e,.15+.5*cl(t/.34));for(const[k,ww]of[[col,1],['#fff',.45]]){c.fillStyle=k;c.beginPath();c.arc(0,0,r,b,e,a1<a0);c.arc(0,0,r*(1-w*ww),e,b,a1>a0);c.fill()}c.restore()}
function crescent(x0,x1,y,t,d,col='#ff6b7d',s=1){if(t<0||t>d)return;const x=mix(x0,x1,t/d);c.save();c.translate(x,y);c.globalAlpha=1-Math.max(0,(t/d-.85)/.15);c.shadowColor=col;c.shadowBlur=20;c.fillStyle=col;c.beginPath();c.arc(0,0,46*s,-1.3,1.3);c.arc(-22*s,0,40*s,1.2,-1.2,true);c.fill();c.fillStyle='#fff';c.beginPath();c.arc(0,0,40*s,-1.1,1.1);c.arc(-14*s,0,36*s,1.05,-1.05,true);c.fill();c.restore()}
function orb(x0,y0,x1,y1,t,d,col,s=1){if(t<0||t>d)return;const q=t/d,x=mix(x0,x1,q),y=mix(y0,y1,q)-Math.sin(q*3.14)*30;c.save();c.shadowColor=col;c.shadowBlur=26;c.fillStyle=col;c.beginPath();c.arc(x,y,18*s,0,7);c.fill();c.fillStyle='#fff';c.beginPath();c.arc(x,y,9*s,0,7);c.fill();
 c.globalAlpha=.5;for(let i=1;i<5;i++){c.fillStyle=col;c.beginPath();c.arc(x-i*14*s,y+Math.sin(i)*4,(18-i*3)*s,0,7);c.fill()}c.restore()}
function bullet(x0,x1,y,t,col='#7ff5e3'){if(t<0||t>.12)return;const x=mix(x0,x1,t/.12);c.save();c.strokeStyle=col;c.lineWidth=4;c.shadowColor=col;c.shadowBlur=12;c.beginPath();c.moveTo(x-50,y);c.lineTo(x,y);c.stroke();c.restore()}
function bolt(x,t,d,w=1){if(t<0||t>d)return;c.save();c.globalAlpha=cl((d-t)/.2);c.strokeStyle='#e8d6ff';c.shadowColor='#b56bff';c.shadowBlur=30;for(let k=0;k<3;k++){c.lineWidth=(10-k*3)*w;c.beginPath();let px=x+(k-1)*12;c.moveTo(px,0);for(let y=0;y<G;y+=40){px=x+Math.sin(y*.07+t*40+k)*22*w;c.lineTo(px,y)}c.lineTo(x,G);c.stroke()}c.restore()}
function hit(x,y,t,s=1,col=Y){if(t<0||t>.3)return;const q=ease(t/.3);c.save();c.translate(x,y);c.globalAlpha=1-q*q;for(let i=0;i<9;i++){c.rotate(.698);c.fillStyle=i%2?col:'#fff';const r=(26+80*q)*s;c.beginPath();c.moveTo(r*.35,-6*s);c.lineTo(r*(i%3?1:1.5),0);c.lineTo(r*.35,6*s);c.fill()}c.restore()}
function num(v,x,y,t,col='#fff',z=34){if(t<0||t>.9)return;const q=ease(cl(t/.25));c.save();c.globalAlpha=cl((.9-t)/.25);txt(String(v),x,y-24*q,z*(1.4-.4*q),col,'center','Inter,"Hiragino Sans",sans-serif');c.restore()}
function txt(s,x,y,z,col=C,al='left',f='Shippori,"Hiragino Mincho ProN",serif',st=INK){c.font=`700 ${z}px ${f}`;c.textAlign=al;c.textBaseline='alphabetic';if(st){c.lineJoin='round';c.strokeStyle=st;c.lineWidth=z*.2;c.strokeText(s,x,y)}c.fillStyle=col;c.fillText(s,x,y)}
function say(s,x,y,t,d){if(t<0||t>d)return;c.save();c.globalAlpha=cl(t/.1)*cl((d-t)/.15);c.font='700 24px "Hiragino Sans","Noto Sans JP",sans-serif';const w=c.measureText(s).width+30;x=cl(x,w/2+12,V-w/2-12);c.fillStyle=C;c.strokeStyle=INK;c.lineWidth=2;c.beginPath();c.moveTo(x-w/2+6,y-32);c.lineTo(x+w/2+6,y-32);c.lineTo(x+w/2-6,y+12);c.lineTo(x+8,y+12);c.lineTo(x-4,y+26);c.lineTo(x-10,y+12);c.lineTo(x-w/2-6,y+12);c.closePath();c.fill();c.stroke();txt(s,x,y-2,24,N,'center','"Hiragino Sans","Noto Sans JP",sans-serif',null);c.restore()}
function shake(t,d,a=8){return t>0&&t<d?Math.sin(t*80)*a*(1-t/d):0}
/* テイルズ風の術技名 */
function arte(s,t,d,col=Y){if(t<0||t>d)return;const q=ease(cl(t/.14)),o=cl((d-t)/.2);c.save();c.globalAlpha=o;c.translate(mix(-60,0,q),0);c.font='700 30px Shippori,serif';const w=c.measureText(s).width+70;
 c.fillStyle='#0d1130d9';c.beginPath();c.moveTo(18,26);c.lineTo(18+w,26);c.lineTo(w,72);c.lineTo(0,72);c.closePath();c.fill();c.fillStyle=col;c.fillRect(0,70,w,3);txt(s,36,60,30,'#fff','left',undefined,null);c.restore()}
function banner(s,t,d,col=N,sub){if(t<0||t>d)return;const q=ease(cl(t/.16)),o=cl((d-t)/.18);c.save();c.globalAlpha=o;c.translate(mix(-V,0,q),0);c.fillStyle=col;c.beginPath();c.moveTo(0,222);c.lineTo(V,192);c.lineTo(V,288);c.lineTo(0,318);c.fill();c.fillStyle=Y;c.beginPath();c.moveTo(0,318);c.lineTo(V,288);c.lineTo(V,294);c.lineTo(0,324);c.fill();c.translate(V/2,272);c.rotate(-.031);txt(s,0,0,52,'#fff','center',undefined,null);if(sub)txt(sub,0,-58,22,Y,'center',undefined,null);c.restore()}
function note(s,x,y,t,d,col=Y){if(t<0||t>d)return;c.save();c.globalAlpha=cl(t/.12)*cl((d-t)/.2);txt(s,x,y,22,col,'center','"Hiragino Sans","Noto Sans JP",sans-serif');c.restore()}

/* 入力表示 */
function btn(k,x,y,r=26){c.save();c.translate(x,y);c.fillStyle=N;c.strokeStyle=Y;c.lineWidth=3.5;c.beginPath();const wide=k.length>1&&!'↑→↓←'.includes(k);if(wide)c.roundRect(-r*1.3,-r*.78,r*2.6,r*1.56,10);else c.arc(0,0,r,0,7);c.fill();c.stroke();c.lineWidth=5;const u=r*.42;
 if(k=='□'){c.strokeStyle='#f08fc0';c.strokeRect(-u,-u,u*2,u*2)}else if(k=='×'){c.strokeStyle='#86b4f5';c.beginPath();c.moveTo(-u,-u);c.lineTo(u,u);c.moveTo(u,-u);c.lineTo(-u,u);c.stroke()}else if(k=='△'){c.strokeStyle='#5fd3b4';c.beginPath();c.moveTo(0,-u*1.2);c.lineTo(u*1.15,u*.8);c.lineTo(-u*1.15,u*.8);c.closePath();c.stroke()}
 else if('↑→↓←'.includes(k)){c.fillStyle='#fff';c.rotate({'↑':0,'→':1.57,'↓':3.14,'←':-1.57}[k]);c.beginPath();c.moveTo(0,-u*1.2);c.lineTo(u,u*.2);c.lineTo(u*.4,u*.2);c.lineTo(u*.4,u);c.lineTo(-u*.4,u);c.lineTo(-u*.4,u*.2);c.lineTo(-u,u*.2);c.closePath();c.fill()}
 else txt(k,0,r*.3,r*.78,'#fff','center','"Hiragino Sans",sans-serif',null);c.restore()}
/* 入力列: [[時刻,キー,長さ]] を左下に並べる */
function inputs(list,t,x0=36,y0=120){let x=x0;for(const[a,k,d,hold]of list){const u=t-a;if(u<0||u>d)continue;const p=u<.1?1.3-.3*u/.1:1;c.save();c.globalAlpha=cl((d-u)/.15);c.translate(x,y0);c.scale(p,p);btn(k,0,0);c.restore();
  if(hold&&u<d){c.save();c.strokeStyle=Y;c.lineWidth=3;c.globalAlpha=.8;c.beginPath();c.arc(x,y0,32,-1.57,-1.57+6.28*cl(u/hold));c.stroke();c.restore()}x+=k.length>1&&!'↑→↓←'.includes(k)?78:62}}

/* カットイン(スカーレットネクサス風の斜め帯) */
function cutin(list,t,d){if(t<0||t>d)return;const n=list.length,q=ease(cl(t/.16)),o=cl((d-t)/.16);c.save();c.globalAlpha=o;
 c.fillStyle='#0d113099';c.fillRect(0,0,V,H);
 const W=n==1?560:n==2?440:205,gap=n==4?12:24,tot=n*W+(n-1)*gap,x0=(V-tot)/2;
 list.forEach((e,i)=>{const[k,ln]=Array.isArray(e)?e:[e,CH[e].line],ch=CH[k],dl=i*.06,qq=ease(cl((t-dl)/.16)),x=x0+i*(W+gap)+mix(n%2?-V:V,0,qq)*(i%2?-1:1),y=n==4?120:n==2?(i?250:110):150,h=n==4?300:n==2?190:240,sk=n==4?40:60;
  c.save();c.beginPath();c.moveTo(x+sk,y);c.lineTo(x+W+sk,y);c.lineTo(x+W-sk,y+h);c.lineTo(x-sk,y+h);c.closePath();c.fillStyle=ch.c;c.fill();c.clip();
  // 斜線の背景
  c.globalAlpha=.18;c.strokeStyle='#fff';c.lineWidth=10;for(let j=-10;j<30;j++){c.beginPath();c.moveTo(x+j*40+t*200,y);c.lineTo(x+j*40-120+t*200,y+h);c.stroke()}c.globalAlpha=1;
  const im=FACE[k];if(im&&im.complete&&im.naturalWidth){const r=h*(n==4?1.05:1.18)/im.naturalHeight,dw=im.naturalWidth*r,dh=im.naturalHeight*r;c.drawImage(im,x+(n==4?W/2:W*.36)-dw/2+mix(40,0,qq)+t*12,y+h-dh+(n==4?-20:8),dw,dh)}
  else{const P0=POSE.cheer;c.save();person(k,x+W*.32,0,[4,-.9,1.3,14,0],{s:h/150,f:1});c.restore()}
  c.restore();
  c.strokeStyle=Y;c.lineWidth=4;c.beginPath();c.moveTo(x+sk,y);c.lineTo(x+W+sk,y);c.lineTo(x+W-sk,y+h);c.lineTo(x-sk,y+h);c.closePath();c.stroke();
  txt(ch.n,x+(n==4?W/2:W-sk-10),y+h-(n==4?20:18),n==4?30:40,'#fff',n==4?'center':'right');
  if(n==1&&qq>.98)txt(ln,x+sk+10,y+h+36,26,Y,'left','"Hiragino Sans","Noto Sans JP",sans-serif');if(n==2)txt(ln,x+W+sk-24,y+34,21,'#fff','right','"Hiragino Sans","Noto Sans JP",sans-serif')});
 c.restore()}

/* HUD: 左下にレンのHP・スタイル・OVL */
function hud(st){const{hp=1,style=[],ovl=0,myst=-1,t=0}=st;c.save();c.fillStyle='#0d1130b3';c.beginPath();c.moveTo(24,H-86);c.lineTo(330,H-86);c.lineTo(316,H-20);c.lineTo(24,H-20);c.closePath();c.fill();
 txt('レン',40,H-56,22,'#fff');
 style.forEach((k,i)=>{if(k=='OVL'){c.fillStyle=Y;c.beginPath();c.moveTo(112,H-76);c.lineTo(250,H-76);c.lineTo(244,H-56);c.lineTo(106,H-56);c.closePath();c.fill();txt('OVL  4人とリンク',178,H-60,15,N,'center','"Hiragino Sans",sans-serif',null);return}const ch=CH[k];c.fillStyle=ch.c;c.beginPath();const x=104+i*70;c.moveTo(x+8,H-76);c.lineTo(x+66,H-76);c.lineTo(x+60,H-56);c.lineTo(x+2,H-56);c.closePath();c.fill();txt(ch.sub,x+34,H-60,16,'#fff','center','"Hiragino Sans",sans-serif',null)});
 if(!style.length)txt('素手',130,H-60,16,'#c9c3b4','center','"Hiragino Sans",sans-serif',null);
 c.fillStyle='#ffffff22';c.fillRect(40,H-46,270,8);c.fillStyle='#63c487';c.fillRect(40,H-46,270*hp,8);
 c.fillStyle='#ffffff22';c.fillRect(40,H-32,270,6);const full=ovl>=1;c.fillStyle=full?`hsl(45,95%,${60+15*Math.sin(t*12)}%)`:Y;c.fillRect(40,H-32,270*ovl,6);txt('OVL',314,H-26,13,full?Y:'#c9c3b4','left','"Hiragino Sans",sans-serif',null);
 if(myst>=0){c.fillStyle='#ffffff22';c.fillRect(40,H-104,270,8);c.fillStyle='#d8394a';c.fillRect(40,H-104,270*myst,8);txt('秘奥義',314,H-96,14,'#ff8a96','left','"Hiragino Sans",sans-serif',null)}
 c.restore()}
function ehp(v,name){c.save();c.fillStyle='#0d1130b3';c.beginPath();c.moveTo(V-360,22);c.lineTo(V-24,22);c.lineTo(V-36,70);c.lineTo(V-372,70);c.closePath();c.fill();txt(name,V-350,44,17,'#fff','left','"Hiragino Sans",sans-serif',null);c.fillStyle='#ffffff22';c.fillRect(V-350,54,300,8);c.fillStyle='#e0485c';c.fillRect(V-350,54,300*cl(v),8);c.restore()}
/* 敵の特殊行動の印 */
function barrier(x,t,d,brk=-1){if(t<0)return;const life=brk>=0?brk:d;if(t>life+.5)return;c.save();
 if(brk>=0&&t>brk){const u=(t-brk)/.5;c.globalAlpha=1-u;for(let i=0;i<14;i++){const a=i*.45,r=110+u*160;c.fillStyle='#7fd8ff';c.beginPath();c.moveTo(x+Math.cos(a)*r,G-110+Math.sin(a)*r*.9);c.lineTo(x+Math.cos(a+.15)*(r+30),G-110+Math.sin(a+.15)*(r+30)*.9);c.lineTo(x+Math.cos(a+.3)*r,G-110+Math.sin(a+.3)*r*.9);c.fill()}c.restore();return}
 c.globalAlpha=cl(t/.2)*(.75+.1*Math.sin(t*8));c.fillStyle='#4fb8ff33';c.strokeStyle='#9fe3ff';c.lineWidth=3;c.beginPath();c.ellipse(x,G-110,110,130,0,0,7);c.fill();c.stroke();
 c.globalAlpha*=.5;for(let i=-3;i<=3;i++)for(let j=-3;j<=3;j++){const hx=x+i*34+(j%2?17:0),hy=G-110+j*30;if(((hx-x)/110)**2+((hy-G+110)/130)**2>.8)continue;c.beginPath();for(let k=0;k<6;k++){const a=k*1.047;c.lineTo(hx+Math.cos(a)*15,hy+Math.sin(a)*15)}c.closePath();c.stroke()}
 c.restore();txt('バリア',x,G-260,20,'#9fe3ff','center','"Hiragino Sans",sans-serif')}
function chant(x,t,d,stop=-1){if(t<0)return;if(stop>=0&&t>stop+.6)return;const on=stop<0||t<stop;c.save();
 if(!on){const u=(t-stop)/.6;c.globalAlpha=1-u;c.strokeStyle='#c78bff';c.lineWidth=6;c.beginPath();c.arc(x,G-6,120+u*80,0,7);c.stroke();c.restore();txt('詠唱を止めた！',x,G-280,28,Y,'center');return}
 c.globalAlpha=cl(t/.2);c.translate(x,G-6);c.scale(1,.28);c.rotate(t*1.5);c.strokeStyle='#c78bff';c.shadowColor='#b56bff';c.shadowBlur=20;c.lineWidth=5;c.beginPath();c.arc(0,0,120,0,7);c.stroke();c.beginPath();c.arc(0,0,92,0,7);c.stroke();
 for(let k=0;k<6;k++){const a=k*1.047;c.beginPath();c.moveTo(Math.cos(a)*120,Math.sin(a)*120);c.lineTo(Math.cos(a+2.09)*120,Math.sin(a+2.09)*120);c.stroke()}c.restore();
 const p=cl(t/d);c.save();c.fillStyle='#0d1130cc';c.fillRect(x-70,G-268,140,10);c.fillStyle='#c78bff';c.fillRect(x-70,G-268,140*p,10);c.restore();txt('特殊詠唱',x,G-276,20,'#d9b3ff','center','"Hiragino Sans",sans-serif')}
function chargeMark(x0,x1,t,d){if(t<0||t>d)return;c.save();c.globalAlpha=.55+.3*Math.sin(t*20);c.fillStyle='#ff4458';c.beginPath();c.moveTo(x0,G-6);c.lineTo(x1+40,G-6);c.lineTo(x1+40,G-30);c.lineTo(x1,G-18);c.lineTo(x1+40,G-6);c.fill();
 c.fillRect(x1+40,G-30,x0-x1-40,24);c.beginPath();c.moveTo(x1+40,G-44);c.lineTo(x1-10,G-18);c.lineTo(x1+40,G+8);c.fill();c.restore();txt('突進',(x0+x1)/2,G-48,22,'#ff8a96','center','"Hiragino Sans",sans-serif')}
function regen(x,t,stop=-1){if(t<0)return;const on=stop<0||t<stop;c.save();if(on){for(let i=0;i<6;i++){const u=(t*.8+i/6)%1;c.globalAlpha=1-u;txt('+',x-60+i*24,G-60-u*160,26,'#8dffa8','center','Inter,sans-serif',null)}
 c.globalAlpha=.25+.1*Math.sin(t*6);c.fillStyle='#8dffa8';c.beginPath();c.ellipse(x,G-100,90,120,0,0,7);c.fill();c.restore();txt('リジェネ',x,G-300,20,'#8dffa8','center','"Hiragino Sans",sans-serif')}
 else{c.restore();if(t-stop<1)txt('再生を止めた！',x,G-270,28,Y,'center')}}
/* 金の糸(憑依のつながり) */
function thread(x0,y0,x1,y1,t,col=Y){c.save();c.strokeStyle=col;c.shadowColor=col;c.shadowBlur=14;c.lineWidth=2.5;c.globalAlpha=.85;c.beginPath();c.moveTo(x0,y0);c.bezierCurveTo(x0+(x1-x0)*.3,y0-60+Math.sin(t*3)*10,x0+(x1-x0)*.7,y1+60,x1,y1);c.stroke();c.restore()}
