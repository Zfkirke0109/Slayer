extends RefCounted
## The Dreidel relic keeps its intact fall from knockdown.gd. This draws the explosion
## around it: one flash, two shock rings, gold and blue sparks, spinning gelt and smoke.
## FX Off draws nothing, FX Low and reduced motion keep a small, still glow.
const GROUND:=402.0
const GOLD:=Color("#ffd36b")
const BLUE:=Color("#6fb8ff")
const WHITE:=Color("#fff8e8")
const DURATION:=1.6
const COIN_TIME:=2.8
const MAX_BURSTS:=3
const MAX_SPARKS:=72
const MAX_COINS:=16
const MAX_PUFFS:=18
var bursts:Array=[]
var sparks:Array=[]
var coins:Array=[]
var puffs:Array=[]

static func noise(n:int) -> float:
    return fposmod(sin(n*78.233)*43758.5453,1.0)

func clear() -> void:
    bursts=[]
    sparks=[]
    coins=[]
    puffs=[]

func active() -> bool:
    return not (bursts.is_empty() and sparks.is_empty() and coins.is_empty() and puffs.is_empty())

func start(p:Vector2,effects:int,reduced:bool) -> void:
    if effects==0: return
    var simple:=effects==1 or reduced
    if bursts.size()>=MAX_BURSTS: bursts.pop_front()
    bursts.append({"p":p,"age":0.0,"simple":simple,"still":reduced})
    var count:=12 if simple else 48
    for i in count:
        if sparks.size()>=MAX_SPARKS: sparks.pop_front()
        var n:=noise(i*13+int(p.x))
        var speed:float=(70.0+50.0*n) if reduced else (250.0+300.0*n)
        var lift:=0.0 if reduced else -120.0
        sparks.append({"p":p,"v":Vector2.from_angle(TAU*i/count+(n-.5)*.4)*speed+Vector2(0,lift),
            "life":.45+.6*n,"max":.45+.6*n,"color":BLUE if i%3==0 else GOLD})
    if simple: return
    for i in 8:
        if coins.size()>=MAX_COINS: coins.pop_front()
        coins.append({"p":p,"v":Vector2((i-3.5)*58.0,-340.0-45.0*(i%3)),"angle":i*.7,
            "spin":(i%2*2-1)*9.0,"rest":false,"bounces":0,"age":0.0})
    for i in 8:
        if puffs.size()>=MAX_PUFFS: puffs.pop_front()
        var n:=noise(i*7+int(p.y))
        puffs.append({"p":p+Vector2((n-.5)*50,(n-.5)*20),"v":Vector2((n-.5)*60,-30-30*n),
            "r":10+8*n,"life":1.1+.5*n,"max":1.1+.5*n})

func tick(dt:float) -> void:
    if not active(): return
    for b in bursts: b.age+=dt
    bursts=bursts.filter(func(b): return b.age<DURATION)
    for s in sparks:
        s.life-=dt
        s.v.y+=420*dt
        s.v*=1.0-1.4*dt
        s.p+=s.v*dt
    sparks=sparks.filter(func(s): return s.life>0)
    for c in coins:
        c.age+=dt
        if c.rest: continue
        c.v.y+=980*dt
        c.p+=c.v*dt
        c.angle+=c.spin*dt
        c.p.x=clampf(c.p.x,12,948)
        if c.p.y>=GROUND+6:
            c.p.y=GROUND+6
            c.bounces+=1
            if c.bounces>=3:
                c.rest=true
                c.v=Vector2.ZERO
            else: c.v*=Vector2(.6,-.42)
    coins=coins.filter(func(c): return c.age<COIN_TIME)
    for p in puffs:
        p.life-=dt
        p.p+=p.v*dt
        p.r+=dt*16
    puffs=puffs.filter(func(p): return p.life>0)

func paint(canvas:Node2D) -> void:
    for p in puffs:
        canvas.draw_circle(p.p,p.r,Color(.22,.2,.26,.36*clampf(p.life/p.max,0.0,1.0)))
    for b in bursts:
        var age:float=b.age
        if b.still:
            # Reduced motion: a soft glow that fades in place, no flash or expansion.
            canvas.draw_circle(b.p,46,Color(GOLD,.32*maxf(0.0,1.0-age/.8)))
            continue
        var flash:=maxf(0.0,1.0-age/.18)
        if flash>0 and not b.simple: canvas.draw_circle(b.p,60+220*age,Color(WHITE,.75*flash))
        for ring in 2:
            var t:float=age-ring*.12
            if t<=0 or t>.7: continue
            var fade:float=1.0-t/.7
            canvas.draw_arc(b.p,30+520*t,0,TAU,48,Color(GOLD if ring==0 else BLUE,.85*fade),6.0-ring*2.5)
        if b.simple: continue
        for ray in 6:
            var fade:float=maxf(0.0,1.0-age/.9)
            if fade<=0: break
            var dir:=Vector2.from_angle(ray*TAU/6+age*.8)
            canvas.draw_line(b.p+dir*24,b.p+dir*(90+260*age),Color(GOLD,.4*fade),5)
    for s in sparks:
        var fade:float=clampf(s.life/s.max,0.0,1.0)
        canvas.draw_line(s.p,s.p-s.v*.03,Color(s.color,fade),2.4)
        canvas.draw_circle(s.p,1.6,Color(WHITE,fade))
    for c in coins:
        var fade:float=clampf((COIN_TIME-c.age)/.5,0.0,1.0)
        var width:float=maxf(1.5,absf(cos(c.angle))*7.0)
        canvas.draw_set_transform(c.p,0,Vector2(width/7.0,1))
        canvas.draw_circle(Vector2.ZERO,7,Color(Color("#9a6a12"),fade))
        canvas.draw_circle(Vector2.ZERO,5.4,Color(GOLD,fade))
        canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
