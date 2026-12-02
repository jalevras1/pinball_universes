/* Original Pinball Universes rigid-body prototype. Planck.js (MIT) supplies
   Box2D contact solving, continuous collision and motorized revolute joints.
   No scripted ball paths, coordinate capture, or automatic aim. */
(function(root,factory){
  if(typeof module==='object'&&module.exports) module.exports=factory(require('planck'));
  else root.PinballMachine=factory(root.planck);
})(typeof globalThis!=='undefined'?globalThis:this,function(P){
  'use strict';
  const S=40, DT=1/120, V=(x,y)=>P.Vec2(x/S,y/S), px=v=>({x:v.x*S,y:v.y*S});
  const themes=[
    {id:'celestial',name:'Astral Orrery',accent:'#b998ff',metal:'#dbbd80',
     bumpers:[[111,235,24],[208,184,26],[267,285,24]],
     banks:[[80,355],[112,337],[144,320]],
     islands:[[[44,145],[70,109],[105,92]],[[270,130],[291,148],[305,185]]],
     rollover:[[145,95],[194,95],[243,95]]},
    {id:'neon',name:'Circuit Velocity',accent:'#39f7df',metal:'#a4c4db',
     bumpers:[[104,182,23],[243,218,25],[152,322,26],[275,357,19]],
     banks:[[252,116],[280,129],[302,148]],
     islands:[[[46,278],[72,248],[89,245]],[[264,424],[289,398],[308,385]]],
     rollover:[[115,90],[167,90],[219,90]]},
    {id:'clockwork',name:'Grand Mechanism',accent:'#ffaf57',metal:'#c9a36e',
     bumpers:[[107,255,29],[254,255,29],[181,156,25]],
     banks:[[81,390],[108,374],[135,358],[162,342]],
     islands:[[[44,149],[73,124],[104,119]],[[258,388],[288,415],[308,451]]],
     rollover:[[126,90],[184,90],[242,90]]}
  ];
  const outer=[[23,708],[23,149],[30,107],[47,76],[78,51],[114,38],[292,38],[328,48],[354,69],[373,100],[381,138],[381,710]];
  const divider=[[335,704],[335,192],[337,165]];
  const inlaneL=[[66,683],[66,577],[82,554],[104,579],[118,617]];
  const inlaneR=[[306,683],[306,577],[294,554],[290,579],[282,617]];
  const slings=[[[93,558],[110,476],[156,556]],[[244,556],[290,476],[307,558]]];
  class Machine{
    constructor(index=0){
      this.theme=themes[index]; this.world=new P.World({gravity:P.Vec2(0,14)});
      this.ground=this.world.createBody(); this.rails=[];this.polygons=[];this.bumpers=[];
      this.targets=[];this.rollovers=[];this.flippers=[];this.pending=[];this.score=0;
      this.balls=3;this.ready=true;this.ended=false;this.time=0;this.hits=0;this.drains=0;
      this.bank=new Set();this.lanes=new Set();this.events=[];this.left=false;this.right=false;
      this.rail(outer);this.rail(divider);this.rail([[335,698],[381,698]]);
      this.rail(inlaneL);this.rail(inlaneR);
      for(const line of this.theme.islands)this.rail(line);
      for(const pts of slings)this.polygon(pts,'sling');
      for(const [x,y,r] of this.theme.bumpers)this.bumper(x,y,r);
      for(const [x,y] of this.theme.banks)this.target(x,y);
      for(const [x,y] of this.theme.rollover)this.rollover(x,y);
      this.flipper(118,626,1);this.flipper(282,626,-1);
      this.ball=this.world.createDynamicBody({position:V(358,675),bullet:true,
        linearDamping:.045,angularDamping:.18,allowSleep:false});
      this.ball.createFixture(P.Circle(7/S),{density:2.5,friction:.12,restitution:.48,userData:{kind:'ball'}});
      this.ball.setActive(false);
      this.world.on('begin-contact',c=>{
        const a=c.getFixtureA(),b=c.getFixtureB();
        const ad=a.getUserData(),bd=b.getUserData();
        const d=ad?.kind==='ball'?bd:bd?.kind==='ball'?ad:null;
        if(d&&['bumper','sling','target','rollover','flipper'].includes(d.kind))this.pending.push(d);
      });
    }
    rail(pts){
      this.rails.push(pts);
      this.ground.createFixture(P.Chain(pts.map(([x,y])=>V(x,y)),false),{friction:.11,restitution:.76});
    }
    polygon(pts,kind){
      const center={x:pts.reduce((a,p)=>a+p[0],0)/pts.length,y:pts.reduce((a,p)=>a+p[1],0)/pts.length};
      const d={kind,center,pts,last:-99};this.polygons.push(d);
      this.ground.createFixture(P.Polygon(pts.map(([x,y])=>V(x,y))),{friction:.15,restitution:.6,userData:d});
    }
    bumper(x,y,r){
      const d={kind:'bumper',center:{x,y},r,last:-99,value:500+this.bumpers.length*150};this.bumpers.push(d);
      this.ground.createFixture(P.Circle(V(x,y),r/S),{friction:.12,restitution:.84,userData:d});
    }
    target(x,y){
      const d={kind:'target',center:{x,y},index:this.targets.length,last:-99};this.targets.push(d);
      this.ground.createFixture(P.Box(10/S,5/S,V(x,y),-.42),{restitution:.58,userData:d});
    }
    rollover(x,y){
      const d={kind:'rollover',center:{x,y},index:this.rollovers.length,last:-99};this.rollovers.push(d);
      this.ground.createFixture(P.Circle(V(x,y),10/S),{isSensor:true,userData:d});
    }
    flipper(x,y,sign){
      const rest=sign*.40,len=67,rad=8;
      const b=this.world.createDynamicBody({position:V(x,y),angle:rest,angularDamping:.4});
      const d={kind:'flipper',sign,last:-99};
      const fix={density:2.5,friction:.65,restitution:.3,userData:d};
      b.createFixture(P.Box(len/2/S,rad/S,V(sign*len/2,0),0),fix);
      b.createFixture(P.Circle(V(0,0),rad/S),fix);
      b.createFixture(P.Circle(V(sign*len,0),rad/S),fix);
      const j=this.world.createJoint(P.RevoluteJoint({enableMotor:true,maxMotorTorque:1200,
        enableLimit:true,lowerAngle:sign===1?-.95:0,upperAngle:sign===1?0:.95,
        motorSpeed:0},this.ground,b,b.getPosition()));
      this.flippers.push({body:b,joint:j,sign,len,rad});
    }
    event(kind){this.events.push(kind);if(this.events.length>100)this.events.shift();}
    launch(power){
      if(!this.ready||this.ended)return false;
      this.ready=false;this.ball.setActive(true);
      this.ball.setLinearVelocity(P.Vec2(0,-(10+24*Math.max(0,Math.min(1,power)))));
      this.ball.setAwake(true);this.event('launch');return true;
    }
    serve(){
      this.ball.setActive(false);this.ball.setTransform(V(358,675),0);
      this.ball.setLinearVelocity(P.Vec2(0,0));this.ball.setAngularVelocity(0);
      this.ready=true;
    }
    step(){
      if(this.ended)return;
      this.time+=DT;
      for(const f of this.flippers){
        const pressed=f.sign===1?this.left:this.right;
        f.joint.setMotorSpeed(f.sign*(pressed?-24:15));
      }
      this.world.step(DT,10,5);
      if(this.ready){this.pending.length=0;return;}
      for(const d of this.pending){
        if(this.time-d.last<.13)continue;d.last=this.time;
        const p=px(this.ball.getPosition());
        if(d.kind==='bumper'||d.kind==='sling'){
          let dx=p.x-d.center.x,dy=p.y-d.center.y;
          const l=Math.hypot(dx,dy)||1;
          const speed=d.kind==='bumper'?8:5.5;
          this.ball.applyLinearImpulse(P.Vec2(dx/l*speed*this.ball.getMass(),dy/l*speed*this.ball.getMass()),this.ball.getWorldCenter(),true);
          this.score+=d.value||100;this.hits++;this.event(d.kind);
        }else if(d.kind==='target'){
          this.bank.add(d.index);this.score+=250;this.hits++;this.event('target');
          if(this.bank.size===this.targets.length){this.score+=2000;this.bank.clear();this.event('bank');}
        }else if(d.kind==='rollover'){
          this.lanes.add(d.index);this.score+=100;this.event('rollover');
          if(this.lanes.size===this.rollovers.length){this.score+=1500;this.lanes.clear();this.event('lanes');}
        }else this.event('flipper');
      }
      this.pending.length=0;
      const p=px(this.ball.getPosition()),v=this.ball.getLinearVelocity();
      if(p.x>342&&p.y>681&&v.y>0){this.serve();this.event('weak-return');return;}
      if(p.y>744||p.x<-15||p.x>415){
        this.drains++;this.balls--;this.event('drain');
        if(this.balls<=0){this.ended=true;this.ball.setActive(false);}else this.serve();
      }
    }
    get position(){return px(this.ball.getPosition());}
    get velocity(){return px(this.ball.getLinearVelocity());}
    get paddles(){return this.flippers.map(f=>({p:px(f.body.getPosition()),tip:px(f.body.getWorldPoint(V(f.sign*f.len,0))),r:f.rad}));}
  }
  return {Machine,themes,DT};
});