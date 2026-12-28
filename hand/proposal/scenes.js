/* レン本体 + 憑依した仲間の霊 + 金の糸 */
function ren(ks,t,style=[],spirits=[],o={}){const P=poseAt(ks,t);
 spirits.forEach((k,i)=>{const gx=P.x-70-i*46,gy=P.y+20+Math.sin(t*2+i)*6;person(k,gx,gy,POSE.idle,{ghost:1,a:.28,s:1.08,f:1,t});thread(P.x-6,G-P.y-150,gx+10,G-gy-150,t+i,CH[k].c)});
 if(o.aura){c.save();c.globalAlpha=.35+.15*Math.sin(t*16);const g=c.createRadialGradient(P.x,G-P.y-100,10,P.x,G-P.y-100,150);g.addColorStop(0,'#fff3b0');g.addColorStop(1,'#f0c75e00');c.fillStyle=g;c.fillRect(P.x-160,G-P.y-260,320,280);c.restore()}
 const r=person('ren',P.x,P.y,P.p,{t,glow:o.glow||o.aura});hold(r,style,t);return{...P,...r}}
const at=(t,a)=>t-a;

const DRAW={
s1(t){bg(t);
 const kx=620,brk=8.45,bar0=6.55;
 const hitsP=[.45,.95,1.45],hitsS=[3.78,4.02,4.55,4.7,4.85,5.0,5.15],slashHit=6.05;
 const flash=[...hitsP,...hitsS,slashHit,brk,9.3,9.55,9.9].some(a=>t>=a&&t<a+.08);
 enemy('knight',kx,t,{shake:flash});
 barrier(kx,at(t,bar0),9,brk-bar0);
 const sword=t>3.4,ks=[[0,330,'ready'],[.38,470,'punch',.12],[.55,470,'ready'],[.88,475,'punch'],[1.05,475,'ready'],[1.38,480,'punch'],[1.6,470,'idle'],[2.2,420,'idle'],
  [3.6,470,'up'],[3.78,480,'down'],[3.98,485,'up'],[4.45,490,'thrust'],[4.6,490,'ready'],[4.68,495,'thrust'],[4.8,490,'ready'],[4.95,495,'thrust'],[5.1,495,'thrust'],[5.3,420,'ready'],[5.85,400,'down'],[6.3,400,'ready'],
  [7.15,470,'down'],[7.4,450,'hurt'],[7.7,430,'ready'],[8.25,440,'up'],[8.4,470,'down'],[8.9,470,'ready'],[9.25,480,'up'],[9.5,485,'down'],[9.85,490,'thrust'],[10.3,470,'ready']];
 ren(ks,t,sword?['sword']:[],sword?['raiga']:[]);
 hitsP.forEach((a,i)=>{hit(kx-60,G-140,at(t,a),.6,'#ccc');num(3,kx-20+i*16,G-210,at(t,a),'#d9d3c4',26)});
 note('素手だと…弱い',300,180,at(t,1.6),.9,'#d9d3c4');
 slash(520,G-120,110,-1.9,.9,at(t,3.62),'#ff8a96');slash(525,G-120,120,1.2,-1.6,at(t,3.82),'#ff8a96');
 hitsS.forEach((a,i)=>{hit(kx-50+(i*23%40),G-120-(i*37%60),at(t,a));num([84,91,42,45,40,47,52][i],kx-70+(i%3)*58,G-210-(i%2)*40,at(t,a),'#fff')});
 crescent(450,kx-40,G-110,at(t,5.85),.25);hit(kx-40,G-110,at(t,slashHit),1.2);num(120,kx,G-220,at(t,slashHit),Y,40);
 arte('虎牙破斬',at(t,3.6),.85);arte('秋沙雨',at(t,4.45),.85);arte('魔神剣',at(t,5.8),.8);
 // はじかれる
 hit(kx-80,G-120,at(t,7.18),.8,'#9fe3ff');note('はじかれた！',kx-150,G-300,at(t,7.2),.8,'#9fe3ff');
 slash(500,G-130,170,-2.2,1.1,at(t,8.4),'#9fe3ff',.5);
 arte('バリアブレイク',at(t,8.3),1.2,'#9fe3ff');
 [9.3,9.55,9.9].forEach((a,i)=>{hit(kx-40,G-130+i*10,at(t,a),1+i*.3);num([96,104,188][i],kx+10,G-220-i*14,at(t,a),i==2?Y:'#fff',i==2?42:34)});
 slash(530,G-120,120,-1.9,.9,at(t,9.27),'#ff8a96');slash(535,G-120,120,1.2,-1.6,at(t,9.52),'#ff8a96');
 cutin(['raiga'],at(t,2.35),1.15);
 inputs([[0.4,'□',1.2],[2.15,'R1',1.0],[2.3,'↑',.85],[3.55,'□',2.6],[7.1,'□',.6],[8.2,'△',.8],[9.2,'□',1]],t);
 hud({hp:t>7.4?.92:1,style:sword?['raiga']:[],ovl:.2+t*.02,t});
 ehp(1-(t>1.45?.01:0)-(t>5.2?.3:t>3.7?.15:0)-(t>6.1?.1:0)-(t>9.9?.35:t>9.3?.15:0),'鎧の兵士');
},
s2(T){const seg=Math.min(3,Math.floor(T/7)),t=T-seg*7;
 const kinds=[['raiga','sword','knight'],['lilica','book','mage'],['bram','shield','boar'],['sierra','gun','treant']][seg],[who,w,ek]=kinds;
 bg(t);const ex=seg==2?700:seg==1?720:640;const inp=[[.1,'R1',.9],[.25,CH[who].dir,.75]];
 if(seg==0){// 剣×バリア + 回避の猶予
  enemy('knight',ex,t,{shake:[1.4,1.65,1.9,5.25].some(a=>t>a&&t<a+.08)});barrier(ex,at(t,3.3),5,5.2-3.3);
  const ks=[[0,360,'ready'],[1.2,500,'up'],[1.4,505,'down'],[1.62,505,'up'],[1.85,510,'thrust'],[2.2,470,'ready'],[2.55,470,'ready'],[2.75,330,'dodge',.15],[3.0,340,'ready'],[4.85,500,'up'],[5.05,520,'down'],[5.6,480,'ready']];
  const r=ren(ks,t,['sword'],['raiga']);
  if(t>2.4&&t<2.95){c.save();c.fillStyle='#ff4458';c.globalAlpha=.6;c.beginPath();c.moveTo(ex-40,G-150);c.lineTo(ex-200,G-40);c.lineTo(ex-170,G-20);c.fill();c.restore()}
  // 回避の猶予バー
  if(t>2.3&&t<3.6){const x=380,y=170;c.save();c.fillStyle='#0d1130cc';c.fillRect(x-150,y-20,300,46);c.fillStyle='#ffffff33';c.fillRect(x-130,y,260,10);c.fillStyle='#5fd3b4';c.fillRect(x-30,y,60,10);c.fillStyle=Y;c.fillRect(x-60,y,120,10);c.fillStyle='#fff';c.fillRect(x-130+260*cl((t-2.3)/.9),y-6,3,22);c.restore();txt('ジャスト回避の猶予',x-130,y-4,15,'#fff','left','"Hiragino Sans",sans-serif',null);txt('ふつう',x,y+40,13,'#5fd3b4','center','"Hiragino Sans",sans-serif',null);txt('剣スタイル',x+90,y+40,13,Y,'center','"Hiragino Sans",sans-serif',null)}
  note('ジャスト！',330,250,at(t,2.8),.7);
  [1.4,1.65,1.9].forEach((a,i)=>{hit(ex-60,G-130,at(t,a));num([82,88,95][i],ex-10,G-210,at(t,a))});
  slash(560,G-120,160,-2.2,1.1,at(t,5.05),'#9fe3ff',.5);arte('虎牙破斬',at(t,1.2),.7);arte('バリアブレイク',at(t,4.9),1,'#9fe3ff');
  inp.push([1.15,'□',.9],[2.7,'×',.5],[4.8,'△',.8]);
  note('パッシブ：物理攻撃↑　回避の猶予が長い',V/2,H-120,at(t,5.7),1.3);
 }
 if(seg==1){// 魔法×特殊詠唱
  enemy('mage',ex,t,{shake:[1.9,2.6,3.3,5.3].some(a=>t>a&&t<a+.08)});chant(ex,at(t,3.4),2.4,5.3-3.4);
  const ks=[[0,240,'idle'],[1.1,240,'cast'],[3.5,240,'idle'],[4.9,240,'cast'],[5.6,240,'idle']];ren(ks,t,['book'],['lilica'],{glow:t>1.1&&t<3.5});
  if(t>1.1&&t<3.4){c.save();c.strokeStyle='#ff4458';c.lineWidth=3;c.setLineDash([8,6]);c.beginPath();c.ellipse(240,G-100,60,115,0,0,7);c.stroke();c.restore();txt('隙',240,G-246,22,'#ff8a96','center')}
  orb(290,G-160,ex-30,G-140,at(t,1.5),.4,'#ff8a3a');orb(290,G-160,ex-30,G-150,at(t,2.2),.4,'#8fd8ff');bolt(ex-10,at(t,3.0),.4);
  [[1.9,'138'],[2.6,'152'],[3.3,'210']].forEach(([a,v],i)=>{hit(ex-30,G-140,at(t,a),1.3,i==1?'#8fd8ff':'#ff8a3a');num(v,ex,G-230,at(t,a),Y,38)});
  arte('ファイアボール',at(t,1.2),.7);arte('アイシクル',at(t,1.95),.7);arte('ライトニング',at(t,2.7),.7);
  // 詠唱封じ: 紫の輪が飛ぶ
  if(t>4.95&&t<5.4){const u=(t-4.95)/.35;c.save();c.strokeStyle='#e0b8ff';c.shadowColor='#b56bff';c.shadowBlur=20;c.lineWidth=8;c.beginPath();c.ellipse(mix(280,ex,u),G-120,30+u*30,70,0,0,7);c.stroke();c.restore()}
  arte('詠唱封じ',at(t,4.9),1.1,'#c78bff');inp.push([1.05,'□',2.2],[4.8,'△',.8]);
  note('パッシブ：魔法攻撃↑　火力は最大',V/2,H-120,at(t,5.7),1.3);
 }
 if(seg==2){// 盾×突進
  const run=t>4.4&&t<4.85,bx=run?mix(ex,470,ease((t-4.4)/.45)):t>=4.85?470+Math.min(30,(t-4.85)*120):t<2.9?530:mix(530,ex,ease(cl((t-2.9)/.4)));
  enemy('boar',bx,t,{run,shake:t>4.85&&t<5.2||[1.6,2.1,2.6].some(a=>t>a&&t<a+.08)});
  if(t<4.4)chargeMark(ex-130,330,at(t,3.3),1.1);
  const ks=[[0,330,'ready'],[1.4,380,'thrust'],[1.7,360,'ready'],[1.95,390,'thrust'],[2.2,360,'ready'],[2.45,400,'thrust'],[2.8,340,'ready'],[4.2,340,'brace'],[5.5,350,'ready']];
  const r=ren(ks,t,['shield'],['bram']);
  
  [1.6,2.1,2.6].forEach((a,i)=>{hit(bx-110,G-90,at(t,a));num([64,70,118][i],bx-120+i*50,G-200-(i%2)*36,at(t,a))});
  hit(420,G-80,at(t,4.85),2.4,'#b9e3a8');if(t>4.85&&t<6.6){c.save();for(let i=0;i<4;i++){const a=t*6+i*1.57;txt('★',bx-80+Math.cos(a)*36,G-150+Math.sin(a)*10,20,Y,'center','sans-serif',null)}c.restore();txt('突進を止めた！',bx-60,G-230,28,Y,'center')}
  arte('シールドバッシュ',at(t,1.35),.7);arte('獅子戦吼',at(t,2.4),.8);arte('盾受け',at(t,4.2),1.2,'#b9e3a8');
  inp.push([1.3,'□',1.5],[4.1,'△',.8]);note('パッシブ：物理防御↑',V/2,H-120,at(t,5.7),1.3);
 }
 if(seg==3){// 銃×リジェネ
  enemy('treant',ex,t,{shake:[1.3,1.5,1.7,1.9,2.4,2.9].some(a=>t>a&&t<a+.06)});regen(ex,at(t,0),5.2);
  const ks=[[0,260,'ready'],[1.15,260,'shoot'],[3.2,260,'ready'],[4.95,260,'shoot'],[5.6,260,'ready']];ren(ks,t,['gun'],['sierra']);
  const shots=[1.25,1.45,1.65,1.85,2.35,2.85];shots.forEach((a,i)=>{bullet(320,ex-40,G-150,at(t,a));hit(ex-40,G-150,at(t,a+.12),.7,'#7ff5e3');num(28+i*3,ex,G-220,at(t,a+.12),'#fff',28);num('+12',260,G-230,at(t,a+.12),'#8dffa8',26)});
  if(t>4.95&&t<5.25){const u=(t-4.95)/.3;c.save();c.strokeStyle='#8dffa8';c.shadowColor='#8dffa8';c.shadowBlur=24;c.lineWidth=10;c.beginPath();c.moveTo(320,G-150);c.lineTo(mix(320,ex,u),G-150);c.stroke();c.restore()}
  if(t>5.25&&t<5.25+.3){c.save();c.globalAlpha=1-(t-5.25)/.3;c.strokeStyle='#8dffa8';c.lineWidth=6;c.beginPath();c.arc(ex,G-110,60+(t-5.25)*400,0,7);c.stroke();c.restore()}
  arte('連射',at(t,1.15),.9);arte('再生封じ',at(t,4.9),1.2,'#8dffa8');
  inp.push([1.1,'□',1.9],[4.85,'△',.8]);note('パッシブ：魔法防御↑',V/2,H-120,at(t,5.7),1.3);
 }
 cutin([who],at(t,.25),.85);inputs(inp,t);
 hud({hp:seg==3?.6+Math.min(.36,cl((t-1.3)/1.8)*.36):1,style:[who],ovl:.3+seg*.1,t});
 ehp(seg==3?(t<5.25?.7+.1*Math.sin(t*1.2):.55):.85-cl((t-1.2)/2)*.3-(t>5.2?.15:0),['鎧の兵士','詠唱する魔導師','突進する大猪','再生する樹'][seg]);
},
s3(t){bg(t);const ex=720;
 const bar0=7.4,brk=9.05;
 enemy('mage',ex,t,{shake:[3.75,4.35,4.95,5.55,6.35].some(a=>t>a&&t<a+.08)||t>brk&&t<brk+.1});
 barrier(ex,at(t,bar0),3,brk-bar0);chant(ex,at(t,bar0),2.6,brk-bar0);
 const dbl=t>2.1;
 const ks=[[0,330,'idle'],[2.1,330,'ready'],[3.35,330,'down'],[3.6,330,'ready'],[3.95,330,'cast'],[4.3,330,'ready'],[4.55,335,'down'],[4.85,335,'ready'],[5.15,335,'cast'],[5.6,335,'ready'],[5.9,560,'up',.18],[6.2,575,'down'],[6.8,420,'ready'],[8.4,420,'cast'],[8.6,420,'down'],[9.4,420,'ready']];
 ren(ks,t,dbl?['sword','book']:[],dbl?['raiga','lilica']:[]);
 crescent(400,ex-40,G-110,at(t,3.4),.35);orb(380,G-180,ex-30,G-150,at(t,3.98),.38,'#ff8a3a');crescent(400,ex-40,G-110,at(t,4.6),.35);bolt(ex-10,at(t,5.2),.4);
 slash(640,G-130,180,-2.3,1.2,at(t,6.2),'#ff8a3a',.55);if(t>6.2&&t<6.8){c.save();c.globalAlpha=1-(t-6.2)/.6;c.fillStyle='#ff8a3a';for(let i=0;i<10;i++){c.beginPath();c.arc(640+Math.cos(i)*80*(t-6.1)*3,G-120+Math.sin(i*1.7)*60*(t-6.1)*3,10,0,7);c.fill()}c.restore()}
 [[3.75,96],[4.35,148],[4.95,102],[5.55,204],[6.35,388]].forEach(([a,v],i)=>{hit(ex-40,G-130,at(t,a),i==4?2.2:1.1,i==1?'#ff8a3a':i==3?'#e0b8ff':Y);num(v,ex,G-230,at(t,a),i==4?Y:'#fff',i==4?48:34)});
 arte('魔神剣',at(t,3.35),.55);arte('ファイアボール',at(t,3.95),.55);arte('魔神剣',at(t,4.55),.55);arte('ライトニング',at(t,5.15),.6);arte('魔王炎撃波',at(t,5.9),.95,'#ff8a3a');
 note('遠くでも空振りしない：斬撃を飛ばす',V/2,170,at(t,3.35),.55);note('遠くでも空振りしない：斬撃を飛ばす',V/2,170,at(t,4.55),.55);
 // 合わせ技のアクション
 crescent(470,ex-40,G-120,at(t,8.6),.45,'#c78bff',1.6);
 arte('封魔断空',at(t,8.45),1.4,'#c78bff');if(t>brk&&t<brk+1.4)banner('まとめて止めた！',at(t,brk),1.4,'#3a2b5e','バリア＋特殊詠唱');
 // R1を押したまま2つ選ぶ図
 if(t<2.2){const x0=300,y0=300;c.save();c.globalAlpha=cl(t/.2)*cl((2.2-t)/.2);c.fillStyle='#0d1130cc';c.fillRect(x0-170,y0-90,420,180);
  btn('R1',x0-110,y0-30);txt('押したまま',x0-110,y0+30,16,Y,'center','"Hiragino Sans",sans-serif',null);
  if(t>.7){btn('↑',x0-10,y0-30);txt('ライガ',x0-10,y0+30,16,CH.raiga.c,'center','"Hiragino Sans",sans-serif',null)}
  if(t>1.2){btn('→',x0+70,y0-30);txt('リリカ',x0+70,y0+30,16,CH.lilica.c,'center','"Hiragino Sans",sans-serif',null)}
  if(t>1.8){c.globalAlpha*=.9;btn('R1',x0+160,y0-30);txt('離す',x0+160,y0+30,16,Y,'center','"Hiragino Sans",sans-serif',null);txt('→ ダブル！',x0+160,y0+62,18,Y,'center','"Hiragino Sans",sans-serif')}c.restore()}
 cutin(['raiga','lilica'],at(t,2.15),1.1);
 inputs([[3.3,'□',2.9],[8.35,'△',.8]],t);
 hud({hp:1,style:dbl?['raiga','lilica']:[],ovl:.5,t});ehp(1-cl((t-3.7)/2.7)*.45-(t>brk?.1:0),'結界の魔導師');
},
s4(t){bg(t);const ex=600;
 const sw=t>.9&&t<1.5;enemy('knight',ex,t,{shake:t>4&&t<4.1||t>4.4&&t<4.5});
 if(t>.5&&t<1.0)txt('!',ex-30,G-230,60,'#ff4458','center');
 if(sw){c.save();c.fillStyle='#ff4458';c.globalAlpha=.7;c.beginPath();c.moveTo(ex-40,G-160);c.lineTo(ex-200,G-60);c.lineTo(ex-190,G-30);c.fill();c.restore()}
 const ks=[[0,420,'ready'],[1.2,420,'ready'],[3.8,460,'up'],[4.0,470,'down'],[4.35,475,'thrust'],[4.8,450,'ready']];
 ren(ks,t,['sword'],t<1.5||t>3.4?['raiga']:[]);
 // 仲間が飛び出して庇う
 if(t>2.45&&t<3.5){const u=ease(cl((t-2.45)/.15));const rx=mix(340,500,u);const r=person('raiga',rx,0,POSE.guard,{t,a:t>3.2?1-(t-3.2)/.3:1});sword(r.hf,r.aF,1,'#d8394a');
  hit(520,G-140,at(t,2.6),2,'#fff');if(t>2.6&&t<3.4){txt('0',560,G-250,64,'#fff','center','Inter,sans-serif');txt('GUARD',560,G-200,22,'#ff8a96','center','Inter,sans-serif')}arte('オートガード',at(t,2.6),1.2,'#ff8a96')}
 if(t>1.5&&t<2.45){c.save();c.fillStyle='#ffffff10';c.fillRect(0,0,V,H);c.restore()}
 cutin([['raiga','させるかよ！']],at(t,1.5),.95);
 [4.0,4.35].forEach((a,i)=>{hit(ex-50,G-130,at(t,a));num([92,140][i],ex,G-220,at(t,a))});arte('虎牙破斬',at(t,3.8),.8);
 note('すかさず反撃',460,200,at(t,3.7),1);
 inputs([[3.7,'□',1]],t);hud({hp:1,style:['raiga'],ovl:.6,t});ehp(.7-(t>4?.05:0)-(t>4.35?.08:0),'鎧の兵士');
},
s5(t){const dark=t>8&&t<14.6;bg(t,dark?'#05061acc':null);const ex=720;
 const myst=t<2.6?-1:Math.min(1,(t-2.6)/5.4);
 const hitTimes=[];for(let a=2.8;a<7.3;a+=.14)hitTimes.push(a);
 enemy('boss',ex,t,{shake:t>2.8&&t<7.6||t>12.7&&t<14,flash:t>12.7&&t<12.9?.6:0});
 let ks=[[0,380,'ready'],[1.2,380,'cheer']];for(let a=2.6,i=0;a<7.2;a+=.07,i++)ks.push([a,560,i%2?'rush':'rush2',.05]);ks.push([7.25,560,'up'],[7.5,580,'thrust'],[8,420,'ready'],[9.2,380,'cheer'],[12.6,380,'thrust'],[14,400,'ready']);
 const ovl=t>1.2;
 if(ovl&&t<8){['raiga','lilica','bram','sierra'].forEach((k,i)=>{const a=t*1.2+i*1.57,gx=470+Math.cos(a)*170,gy=40+Math.sin(a)*24;person(k,gx,gy+20,POSE.cheer,{ghost:1,a:.32,t})})}
 const r=ren(ks,t,[],[],{aura:ovl&&t<8});
 if(t>8&&t<14.5){person('lilica',r.x-150,0,t>12.6?POSE.cast:POSE.idle,{t,a:cl((t-9.2)/.3)});book([r.x-110,G-150],t)}
 hitTimes.forEach((a,i)=>{if(i%2)hit(ex-80+(i*17%40),G-150-(i*29%90),at(t,a),.9+(i%3)*.2,i%4?Y:'#fff');if(i%3==0)num(180+(i*37%120),ex-20+(i*23%60),G-250-(i*13%40),at(t,a),'#fff',30)});
 hit(ex-60,G-150,at(t,7.5),3,'#fff');num(2480,ex,G-280,at(t,7.55),Y,56);
 const sh=[['raiga','ぶちかませ！',3.0],['lilica','いきなさい！',4.1],['bram','もう一押しです！',5.2],['sierra','そこよ、レン君！',6.3]];
 sh.forEach(([k,s,a],i)=>say(s,[250,700,250,700][i],[110,110,170,170][i],at(t,a),1.1));
 arte('烈破掌',at(t,2.6),1.6);arte('獅子戦吼',at(t,7.2),.8);
 // 秘奥義
 if(t>8&&t<8.9)banner('秘奥義',at(t,8.0),.9,'#8a1f2c','秘奥義ゲージMAX');
 cutin([['lilica','いくわよ、レン！'],['ren','ああ、一緒に！']],at(t,8.9),1.2);
 const L=['天光満る所に我等あり','黄泉の門開く所に汝あり','出でよ、神の雷！'];
 L.forEach((s,i)=>{const a=10.2+i*.8;if(t>a&&t<12.6){c.save();c.globalAlpha=cl((t-a)/.25);txt(s,V/2,150+i*52,38,'#fff','center');c.restore()}});
 if(t>10.1&&t<12.7){c.save();c.translate(ex,G-10);c.scale(1,.3);c.rotate(t);c.strokeStyle='#e0b8ff';c.shadowColor='#b56bff';c.shadowBlur=30;c.lineWidth=6;c.beginPath();c.arc(0,0,170,0,7);c.stroke();c.beginPath();c.arc(0,0,130,0,7);c.stroke();c.restore()}
 bolt(ex,at(t,12.7),1.3,3.2);if(t>12.7&&t<13.1){c.save();c.globalAlpha=1-(t-12.7)/.4;c.fillStyle='#f3e8ff';c.fillRect(0,0,V,H);c.restore()}
 if(t>12.8&&t<14.6){c.save();const q=ease(cl((t-12.8)/.2));c.globalAlpha=cl((14.6-t)/.3);c.translate(V/2,H/2+20);c.scale(1.6-.6*q,1.6-.6*q);txt('インディグネイション',0,0,60,'#fff','center',undefined,'#3a1a6a');c.restore();num(9999,ex,G-300,at(t,13),Y,64)}
 inputs([[.25,'L3',.95],[.25,'R3',.95],[2.6,'□',4.6]],t);
 hud({hp:.9,style:ovl?['OVL']:[],ovl:t<1.2?1:Math.max(0,1-(t-1.2)/6.8),myst,t});
 ehp(1-cl((t-2.8)/4.7)*.45-(t>7.5?.1:0)-(t>13?.4:0),'異界の守護者');
 if(t<1.2){txt('OVLゲージMAX',180,H-100,20,Y,'center','"Hiragino Sans",sans-serif')}
 cutin(['raiga','lilica','bram','sierra'],at(t,1.25),1.3);
}};

document.getElementById('ctl').innerHTML=[['□','攻撃','スタイルで技が変わる'],['△','スタイルアクション','敵の厄介な行動を止める'],['×','回避','ジャストで反撃のチャンス'],['R1+↑','仲間の力を借りる','↑ライガ →リリカ ↓ブラム ←シエラ'],['R3','ロックオン','ロックオン中にRスティックを倒すと対象を切り替え'],['L3+R3','OVL','OVLゲージ満タンの時だけ']].map(k=>`<div class="key"><div class="k">${keySvg(k[0])}</div><div><b>${k[1]}</b><span>${k[2]}</span></div></div>`).join('');
/* 再生 */
const PL=[],still=matchMedia('(prefers-reduced-motion:reduce)').matches;
SCENES.forEach(d=>{const s=$('#'+d.id),cv=$('canvas',s),x=cv.getContext('2d'),bt=[...s.querySelectorAll('.steps button')],pl=$('.play',s);
 const o={d,s,cv,x,bt,t:still?d.at[1]+.6:0,run:!still,vis:false,draw(){c=x;c.setTransform(1.5,0,0,1.5,0,0);c.globalAlpha=1;c.clearRect(0,0,V,H);DRAW[d.id](o.t);let i=d.at.length-1;while(i&&d.at[i]>o.t+.001)i--;bt.forEach((b,j)=>{b.classList.toggle('on',j==i);b.setAttribute('aria-pressed',j==i)})}};
 const lab=()=>pl.textContent=o.run?'止める':'動かす';lab();
 pl.onclick=()=>{o.run=!o.run;lab()};bt.forEach((b,i)=>b.onclick=()=>{o.t=d.at[i]+(o.run?0:.6);o.draw()});PL.push(o)});
window.PL=PL;
const io=new IntersectionObserver(es=>es.forEach(e=>PL.find(o=>o.cv==e.target).vis=e.isIntersecting),{threshold:.2});PL.forEach(o=>io.observe(o.cv));
let last=0;function loop(n){const dt=Math.min(.05,(n-last)/1000);last=n;for(const o of PL)if(o.run&&o.vis){o.t=(o.t+dt)%o.d.dur;o.draw()}requestAnimationFrame(loop)}
Promise.all([document.fonts.load('700 40px Shippori','あ').catch(()=>0),...Object.values(FACE).map(i=>i.decode().catch(()=>0)),bgImg.decode().catch(()=>0)]).then(()=>{PL.forEach(o=>o.draw());window.ready=1;requestAnimationFrame(loop)});
