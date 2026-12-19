extends RefCounted
## Drawing for the 2.1.5 armory: weapons in hand, projectiles, burning ground,
## lightning, frozen foes and the outfitter icons. The model never draws.
const Arsenal=preload("res://scripts/arsenal.gd")
const ATLAS=preload("res://art/arsenal.png")
const GROUND:=402.0
const PAPER=Color("#f7e8c9")
const AMBER=Color("#ffb56b")
const ICE=Color("#bff3ff")
const STORM=Color("#8fe3ff")
const FIRE=[Color("#ff4a1c"),Color("#ff9a3c"),Color("#ffd25a"),Color("#fff1a0")]
# Visual length of each weapon in layout units, from the grip to the tip.
const SPAN=[111,105,94,112,120,116,118,115,116,116,116,93]
var arcs:Array=[]
var blasts:Array=[]

func clear() -> void:
    arcs.clear()
    blasts.clear()

func paint(h,slot:int,anchor:Vector2,angle:float,zoom:float,face:int=1,length:=1.0) -> void:
    h.draw_set_transform(anchor,angle*face,Vector2(face*length,1)*zoom)
    h.draw_texture_rect_region(ATLAS,Rect2(-16,-34,144,88),Rect2(0,176*Arsenal.row(slot),288,176))
    h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# Outfitter icons are centred at (56,0) in the shared frame.
func icon(h,slot:int,center:Vector2,zoom:float) -> void:
    paint(h,slot,center-Vector2(56,0)*zoom,0,zoom)

func event(h,e:Array) -> void:
    if h.effects==0: return
    match e[0]:
        "arc":
            if arcs.size()>=8: arcs.pop_front()
            var points:=PackedVector2Array()
            var from:=Vector2(e[1],GROUND-e[2])
            var to:=Vector2(e[3],GROUND-e[4])
            for i in 9:
                var p:=from.lerp(to,i/8.0)
                if i>0 and i<8: p+=Vector2(h.rng.randf_range(-6,6),h.rng.randf_range(-16,16))
                points.append(p)
            arcs.append({"points":points,"life":.24})
        "blast":
            if blasts.size()>=6: blasts.pop_front()
            blasts.append({"p":Vector2(e[1],GROUND-e[2]),"r":e[3],"life":.42})
            h.shake=maxf(h.shake,.18)

func tick(dt:float) -> void:
    for a in arcs: a.life-=dt
    for b in blasts: b.life-=dt
    arcs=arcs.filter(func(a): return a.life>0)
    blasts=blasts.filter(func(b): return b.life>0)

func world(h) -> void:
    var m=h.m
    var forge=m.forge
    var t:float=h.local_time
    for f in forge.flames:
        var fade:=clampf(f.life/.5,0,1)
        var tongues:=6 if h.effects==2 else 3
        h.draw_set_transform(Vector2(f.x,GROUND+3),0,Vector2(1,.22))
        h.draw_circle(Vector2.ZERO,f.w,Color(.2,.05,.02,.45*fade))
        h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        for i in tongues:
            var u:=(i+.5)/tongues*2-1
            var x:float=f.x+u*f.w*.8
            var flicker:=0.0 if h.reduced else sin(t*17+i*2.3)*5
            var tall:=(20+10*sin(i*1.7)+flicker)*fade*(1-absf(u)*.5)
            for k in 3:
                var w:=(9-k*3)*(1-absf(u)*.3)
                var tip:=Vector2(x+sin(t*9+i)*2,GROUND-tall*(1-k*.25))
                h.draw_colored_polygon(PackedVector2Array([Vector2(x-w,GROUND+2),tip,Vector2(x+w,GROUND+2)]),Color(FIRE[k],.85*fade))
    for s in forge.shells:
        var p:=Vector2(s.x,GROUND-s.h)
        var back:=Vector2(-signf(s.v),.4).normalized()
        for k in 4:
            h.draw_circle(p+back*k*7,9-k*1.6,Color(FIRE[k],.9-k*.15))
        h.draw_circle(p,4,FIRE[3])
    for q in forge.quarrels:
        if q.delay>0: continue
        var p:=Vector2(q.x,GROUND-q.h)
        var dir:=signf(q.v)
        h.draw_line(p-Vector2(dir*26,0),p,AMBER if q.reflected else Color("#d9c08a"),3)
        h.draw_colored_polygon(PackedVector2Array([p+Vector2(dir*8,0),p+Vector2(-dir*2,-4),p+Vector2(-dir*2,4)]),Color("#e8eef2"))
        if q.reflected: h.draw_circle(p,6,Color(AMBER,.35))
    for e in m.enemies:
        if e.hp<=0 or e.get("frozen",0.0)<=0: continue
        var sz:float=h.Model.SCALE[e.profile] if e.profile<25 else h.Trip.size(e.profile)
        var tall:=118.0*sz
        var box:=Rect2(e.x-34*sz,GROUND-e.h-tall,68*sz,tall)
        h.draw_rect(box,Color(ICE,.32))
        h.draw_rect(box,Color(ICE,.85),false,2)
        h.draw_line(box.position+Vector2(8,10),box.position+Vector2(22,box.size.y*.6),Color(1,1,1,.6),2)
        h.draw_line(box.end-Vector2(10,12),box.end-Vector2(18,box.size.y*.45),Color(1,1,1,.45),2)
    if forge.charge>0 and h.effects>0 and not h.reduced:
        for i in 6:
            var y:float=GROUND-m.height-14-i*12
            var x:float=m.x-m.facing*(40+i*9)
            h.draw_line(Vector2(x,y),Vector2(x-m.facing*(46+i*6),y),Color(PAPER,.55-i*.07),3)
    for a in arcs:
        var alpha:float=clampf(a.life/.24,0,1)
        h.draw_polyline(a.points,Color(STORM,alpha),6,true)
        h.draw_polyline(a.points,Color(1,1,1,alpha),2,true)
    for b in blasts:
        var k:float=1-b.life/.42
        h.draw_circle(b.p,b.r*.55*(1-k),Color(FIRE[3],.75*(1-k)))
        h.draw_arc(b.p,b.r*(.35+.75*k),0,TAU,40,Color(FIRE[1],1-k),5,true)
        if not h.reduced:
            for i in 10:
                var v:=Vector2.from_angle(i*TAU/10+.3)
                h.draw_line(b.p+v*b.r*.5*k,b.p+v*b.r*(.6+.5*k),Color(FIRE[2],1-k),3)

# The knight's grip on each new weapon, with a distinct swing for every one.
func held(h,slot:int,hand:Vector2,active:bool,progress:float) -> void:
    var m=h.m
    var key:String=Arsenal.ITEMS[slot-Arsenal.FIRST].key
    var face:int=m.facing
    var finish:bool=m.combo_step==3
    var angle:=-.76
    var length:=1.0
    var zoom:=1.0
    var arc:=sin(progress*PI) if active else 0.0
    var trail:=Color(.98,.82,.51,.65)
    var sweep_from:=0.0
    var sweep_to:=0.0
    var sweep:=false
    match key:
        "greatsword","cudgel","thunder":
            angle=-1.05
            if active:
                angle=lerpf(-2.15,.72,ease(progress,.45))
                sweep=true
                sweep_from=-2.15
                sweep_to=angle
            if key=="thunder": trail=Color(STORM,.8)
            if key=="greatsword" and finish: trail=Color("#ffd9d0")
        "flail":
            angle=-.55+(.25*sin(h.local_time*3) if not h.reduced else 0.0)
            if active:
                angle=-1.6+progress*TAU*.8
                sweep=true
                sweep_from=angle-1.2
                sweep_to=angle
        "crossbow","cannon":
            angle=-.06
            if active:
                hand.x-=face*7*arc
                angle=-.06-.22*arc
        "halberd","lance":
            angle=-.08
            if active and not (finish and key=="halberd"):
                zoom=.86+.22*arc
            elif active:
                angle=lerpf(-1.75,.5,progress)
                sweep=true
                sweep_from=-1.75
                sweep_to=angle
            if key=="lance" and m.forge.charge>0:
                angle=0
                zoom=1.12
        "frostscythe":
            angle=-.9
            trail=Color(ICE,.85)
            if active:
                angle=lerpf(-1.4,.85,progress)
                sweep=true
                sweep_from=-1.4
                sweep_to=angle
        "whip":
            angle=-.6
            length=.62
            if active:
                angle=lerpf(-1.05,.05,progress)
                length=.62+.85*arc
        "spade":
            angle=-.35
            if active:
                angle=lerpf(.55,-1.25,progress) if finish else lerpf(-1.2,.5,progress)
                sweep=true
                sweep_from=.55 if finish else -1.2
                sweep_to=angle
        "bulwark":
            angle=-.18
            if active:
                hand.x+=face*12*arc
                angle=-.18+.12*arc
    if m.ducking and not active:
        angle=clampf(angle,-.4,.1)
    if sweep and h.effects>0:
        var start:=sweep_from
        var end:=sweep_to
        if face<0:
            start=PI-sweep_from
            end=PI-sweep_to
        var radius:float=Arsenal.ITEMS[slot-Arsenal.FIRST].reach-24
        h.draw_arc(hand,radius,minf(start,end),maxf(start,end),20,trail,3 if not finish else 5,true)
    paint(h,slot,hand,angle,zoom,face,length)
    if key=="thunder" and active and finish and h.effects>0:
        var head:=hand+Vector2(cos(angle)*face,sin(angle))*70*zoom
        for i in 3:
            var p:=PackedVector2Array([head])
            for j in 4:
                p.append(head+Vector2(h.rng.randf_range(-24,24),h.rng.randf_range(-30,10)*(j+1)*.4))
            h.draw_polyline(p,Color(STORM,.85),2,true)
    if key=="whip" and active and progress>.55 and progress<.75 and h.effects>0:
        var tip:=hand+Vector2(cos(angle)*face,sin(angle))*115*length
        h.draw_circle(tip,7,Color(1,1,1,.7))
        h.draw_arc(tip,12,0,TAU,12,Color(AMBER,.8),2)
    if key in ["crossbow","cannon"] and active and progress<.3 and h.effects>0:
        var muzzle:=hand+Vector2(cos(angle)*face,sin(angle))*(118 if key=="cannon" else 104)
        h.draw_circle(muzzle,(12 if key=="cannon" else 5)*(1-progress/.3),Color(FIRE[2] if key=="cannon" else PAPER,.8))

# The gong preview for outfitter pieces: a slow turn under a warm light.
func showcase(h,slot:int,rect:Rect2,glow:float) -> void:
    var center:=rect.get_center()+Vector2(40,4)
    var lift:=0.0 if h.reduced else sin(h.local_time*2)*4
    for i in 3:
        h.draw_circle(center,46-i*10,Color(1,.79,.33,.06+.04*i+glow*.1))
    icon(h,slot,center+Vector2(0,lift),1.15)
