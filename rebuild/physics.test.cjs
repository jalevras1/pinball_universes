'use strict';
const assert=require('node:assert/strict');
const {Machine,themes}=require('./physics');
for(let i=0;i<themes.length;i++){
  const paddle=new Machine(i);for(let k=0;k<60;k++)paddle.step();
  const rest=paddle.paddles.map(f=>f.tip.y);
  paddle.left=paddle.right=true;for(let k=0;k<30;k++)paddle.step();
  paddle.paddles.forEach((f,j)=>assert(f.tip.y<rest[j]-35,'motor must lift paddle'));
  paddle.left=paddle.right=false;for(let k=0;k<60;k++)paddle.step();
  paddle.paddles.forEach((f,j)=>assert(Math.abs(f.tip.y-rest[j])<5,'motor must return paddle'));
  const weak=new Machine(i);weak.launch(0);
  for(let k=0;k<600&&!weak.ready;k++)weak.step();
  assert(weak.ready&&weak.balls===3&&weak.score===0,'weak shot returns to shooter without a drain');
  let score=0,exits=0,drains=0;
  for(const power of [.72,.86,1]){
    const m=new Machine(i);m.launch(power);let exited=false;
    for(let k=0;k<3600;k++){
      const p=m.position,v=m.velocity;
      assert(Number.isFinite(p.x)&&Number.isFinite(p.y)&&Number.isFinite(v.x)&&Number.isFinite(v.y),'finite state');
      if(p.x<320&&p.y<350)exited=true;
      m.left=m.right=false;
      m.step();if(m.ready||m.ended)break;
    }
    if(exited)exits++;
    score=Math.max(score,m.score);drains+=m.drains;
  }
  assert(exits===3, themes[i].name+' must naturally leave shooter at all qualifying powers; got '+exits);
  assert(score>0,themes[i].name+' must score through genuine contact');
  assert(drains>0,themes[i].name+' must have an actual drain');
  console.log('RIGID_BODY '+themes[i].name+' exits='+exits+'/3 score='+score+' drains='+drains+' motors=pass weakReturn=pass');
}
