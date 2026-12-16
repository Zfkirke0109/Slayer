extends RefCounted
## Active motion belongs to a round. Each arena keeps a single strip of resting artwork.
const GROUND:=402.0
const STRIP_TOP:=320.0
const PARTS=preload("res://art/parts.png")
const LAYERS=preload("res://art/havoc/layers.png")
const Trip=preload("res://scripts/expedition.gd")
const OIL=[Color("#215069"),Color("#42bbac"),Color("#142837"),Color("#acffd3")]
const SAP=[Color("#885035"),Color("#e89a42"),Color("#522d32"),Color("#ffdf92")]
var palette:Array=[]
var intensity:=2
var ribbons:Array=[]
const REDS=[Color("#9f1327"),Color("#cb2332"),Color("#771022"),Color("#ff4241")]
# Pivots in the patrol rig, in order: head, cap, pack/torso, arms, legs, equipment.
const PIVOTS=[Vector2(95,54),Vector2(94,26),Vector2(105,120),Vector2(54,105),
    Vector2(138,117),Vector2(76,192),Vector2(108,192),Vector2(34,118)]
const RADII=[11,6,13,6,5,6,6,5]
const JOINTS=[Vector2(-1,11),Vector2.ZERO,Vector2(4,-16),Vector2(-8,-8),
    Vector2(5,-10),Vector2(-2,-13),Vector2(-2,-13),Vector2.ZERO]
var pieces:Array=[]
var drops:Array=[]
var splashes:Array=[]
var floors:Dictionary={}
var moving:=0
var elapsed:=0.0

# Draw only the new impressions once as the motion settles. Retaining the color buffer
# means re-entry never needs to replay a history of previous rounds or read GPU pixels.
class Impression extends Node2D:
    var draw_impressions:Callable
    var marks:Array=[]
    var parts:Array=[]
    func _draw() -> void:
        draw_impressions.call(self,marks,parts)
        marks=[]
        parts=[]

func archive(host:Node2D,arena:int) -> void:
    if pieces.is_empty() and splashes.is_empty(): return
    # Fast players can leave the supply chest while a high arc is still in flight.
    for frame in 150:
        if moving==0 and drops.is_empty(): break
        tick(1.0/60)
    if not floors.has(arena):
        var layer:=SubViewport.new()
        layer.size=Vector2i(960,112)
        layer.disable_3d=true
        layer.transparent_bg=true
        layer.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE
        layer.render_target_update_mode=SubViewport.UPDATE_DISABLED
        host.add_child(layer)
        var page:=Impression.new()
        page.draw_impressions=draw_layer
        page.position.y=-STRIP_TOP
        layer.add_child(page)
        floors[arena]=layer
    var surface:SubViewport=floors[arena]
    var painter:Impression=surface.get_child(0)
    painter.marks.append_array(splashes)
    painter.parts.append_array(pieces)
    painter.queue_redraw()
    surface.render_target_update_mode=SubViewport.UPDATE_ONCE
    reset_motion()

func reset_motion() -> void:
    ribbons.clear()
    pieces=[]
    drops=[]
    splashes=[]
    moving=0
    elapsed=0.0

# Expansion stages share the combat renderer with the nine persistent grounds.
# Release only the departing expansion surface, never the other arenas.
func forget(arena:int) -> void:
    reset_motion()
    if floors.has(arena):
        floors[arena].queue_free()
        floors.erase(arena)

func clear() -> void:
    reset_motion()
    for viewport in floors.values():
        viewport.queue_free()
    floors.clear()

func burst(x:float,profile:int,face:int,size:float,direction:int,motion:String,
        elevation:float,rng:RandomNumberGenerator,variant:int=0) -> void:
    if intensity==0 or not Trip.valid(profile): return
    var mat:=Trip.material(profile)
    if mat not in ["scout","metal","wood"]: return
    palette=OIL if mat=="metal" else (SAP if mat=="wood" else REDS)
    x=clampf(x,22,938)
    var impulse:=Vector2(155,-180)
    var spread:=4.4
    match motion:
        "low": impulse=Vector2(162,-98)
        "lift": impulse=Vector2(72,-345)
        "slam": impulse=Vector2(48,-118); spread=9.1
        "burst": impulse=Vector2(65,-275); spread=10.6
    if variant==1: impulse+=Vector2(48,-52)
    elif variant==2: spread+=4.0
    for i in PIVOTS.size():
        if intensity==1 and i not in [1,7]: continue
        var delta:Vector2=(PIVOTS[i]-Vector2(100,230))*Vector2(-face,1)*.414*size
        var vel:=Vector2(direction*impulse.x+delta.x*spread+rng.randf_range(-64,64),
            impulse.y+rng.randf_range(-83,54))
        if i==1: vel.y-=65
        if motion=="low" and i in [5,6]:
            vel.y-=184
            vel.x+=direction*84
        elif motion=="burst" and i in [3,4]: vel.y-=93
        elif motion=="slam" and i==2: vel.y=64
        var spin:=rng.randf_range(4.5,11.0)*(-1 if vel.x>0 else 1)
        var target_angle:float=rng.randf_range(-.22,.22)
        if i in [2,4,5,6,7]: target_angle+=PI*.5
        if rng.randf()>.5: target_angle+=PI
        var floor_y:float=GROUND+7-RADII[i]*size+rng.randf_range(-3.5,4)
        pieces.append({"p":Vector2(x,GROUND-elevation)+delta,"v":vel,"angle":0.0,"spin":spin,
            "slot":i,"floor":floor_y,"rest":false,"target":target_angle,"bounces":0,
            "drips":5 if i in [0,2,5,6] else 0,"next":elapsed+.045+i*.005,
            "source":Rect2(160*i,160*profile,160,160),"size":Vector2(face,1)*size})
        var part:Dictionary=pieces.back()
        part.tones=palette
        if profile>=25:
            var index:=profile-25
            part.source=Rect2((index%4*8+i)*64,(index/4)*64,64,64)
            part.offset=[Vector2(30,16),Vector2(30,8),Vector2(30,33),Vector2(17,32),Vector2(40,34),Vector2(25,52),Vector2(35,52),Vector2(46,28)][i]
            part.p=Vector2(x,GROUND-elevation)+(part.offset-Vector2(32,60))*Vector2(face,1)*1.65*size
        moving+=1
    var height:float=19.0 if motion=="low" else 46.0
    var origin:=Vector2(x,GROUND-elevation-height)
    # A tight directional fan over a wider scatter. Finishers scatter on both sides.
    if intensity==1: return
    var count:=104 if motion=="burst" else 62
    for i in 3+variant:
        var arc:=Vector2(impulse.x*direction,impulse.y).rotated(rng.randf_range(-.87,.87))
        if i==0: arc.x*=-1
        if ribbons.size()<32:
            ribbons.append({"p":origin,"v":arc*1.35,"points":PackedVector2Array([origin]),"life":.38,"tones":palette})
    for i in count:
        var vel:=Vector2(rng.randf_range(-222,222)+direction*impulse.x*.81,
            impulse.y*rng.randf_range(.27,1.24)+rng.randf_range(-75,95))
        if i%3==0:
            vel=Vector2(impulse.x*direction,impulse.y).rotated(rng.randf_range(-.42,.44))
            vel*=rng.randf_range(1.08,1.61)
            if motion=="burst" and i%2: vel.x*=-1
        droplet(origin+Vector2(0,rng.randf_range(-17,10)),vel,rng.randf_range(1.3,4.5),i,i%3==0)
    pool(x,GROUND+7,29*size,0,direction*22.0)

func impact(pos:Vector2,profile:int,facing:int,variant:int,rng:RandomNumberGenerator) -> void:
    if intensity<2 or not Trip.valid(profile) or Trip.material(profile)!="scout": return
    palette=REDS
    for i in 7+4*variant:
        var v:=Vector2(facing*(78+variant*45),-96).rotated(rng.randf_range(-.9,.9))
        droplet(pos,v*rng.randf_range(.6,1.32),1.5+i%3,i,i%5==0)

func droplet(pos:Vector2,vel:Vector2,radius:float,index:int,stain:bool) -> void:
    if drops.size()>=520: return
    drops.append({"p":pos,"v":vel,"radius":radius,"color":palette[index%4],"tones":palette,"stain":stain})

func pool(x:float,y:float,radius:float,tone:int,drag:=0.0) -> void:
    var center:=Vector2(clampf(x,3,957),y)
    if splashes.size()>=720: return
    splashes.append({"p":center,"r":radius,"color":palette[tone],"tones":palette,"drag":drag,"born":elapsed})

func landing(part:Dictionary) -> void:
    var heavy:bool=part.slot in [0,2]
    var drift:float=clampf(part.v.x*.15,-38,38)
    var pos:=Vector2(part.p.x,GROUND-3)
    pool(pos.x,GROUND+6+part.slot%5,16 if heavy else 8,2,drift)
    # A smaller second splash on impact. These drops never spawn further particles.
    for j in (8 if heavy else 4):
        var dx:=(-1.0 if j%2 else 1.0)*(52.0+13*j)
        var vy:=minf(195,part.v.y*.32)*(1.0-.18*(j%4))
        droplet(pos,Vector2(dx+drift*2,-vy),1.8+(j%3)*.65,j,j%3==0)

func tick(dt:float) -> void:
    if moving==0 and drops.is_empty(): return
    elapsed+=dt
    for arc in ribbons:
        arc.life-=dt
        arc.v.y+=930*dt
        arc.p+=arc.v*dt
        arc.points.append(arc.p)
        if arc.points.size()>10: arc.points.remove_at(0)
    ribbons=ribbons.filter(func(a):return a.life>0 and a.p.y<GROUND)
    for part in pieces:
        if part.rest: continue
        palette=part.tones
        part.v.y+=977.0*dt
        part.p+=part.v*dt
        if part.bounces==0:
            part.angle+=part.spin*dt
            if part.drips>0 and elapsed>=part.next and part.p.y<GROUND-14:
                var trail:Vector2=part.v*.36+Vector2(part.spin*3,40)
                droplet(part.p,trail,1.6+part.drips*.43,part.drips,part.drips%2==0)
                part.drips-=1
                part.next+=.062
        else:
            part.angle=lerp_angle(part.angle,part.target,minf(1,dt*22))
        if part.p.x<18 or part.p.x>942:
            part.p.x=clampf(part.p.x,18,942)
            part.v.x*=-.48
        if part.p.y<part.floor: continue
        part.p.y=part.floor
        part.bounces+=1
        if part.bounces==1 and part.slot in [0,2,3,4,5,6]:
            landing(part)
        if part.bounces<3 and part.v.y>100:
            part.v*=Vector2(.56,-.28)
            part.spin*=.55
        else:
            part.v=Vector2.ZERO
            part.spin=0
            part.angle=part.target
            part.rest=true
            moving-=1
    for i in range(drops.size()-1,-1,-1):
        var d:Dictionary=drops[i]
        d.v.y+=940*dt
        d.p+=d.v*dt
        if d.p.y>=GROUND:
            palette=d.tones
            if d.stain and d.p.x>0 and d.p.x<960:
                pool(d.p.x,GROUND+fposmod(d.p.x,14),d.radius*2.5,1 if d.v.x<0 else 0)
            drops.remove_at(i)

static func draw_layer(canvas:Node2D,marks:Array,parts:Array,clock:float=INF) -> void:
    for mark in marks:
        # The retained image uses the final width even if the player leaves early.
        var growth:=clampf(.35+(clock-mark.born)*3.5,.35,1)
        canvas.draw_set_transform(mark.p,0,Vector2(growth,.34*growth))
        if absf(mark.drag)>6:
            var tip:=Vector2(mark.drag*1.8,5)
            canvas.draw_line(Vector2.ZERO,tip,mark.tones[2],10)
            canvas.draw_line(Vector2.ZERO,tip*.84,mark.tones[1],5)
            canvas.draw_circle(tip*1.15,3.4,mark.tones[0])
        canvas.draw_circle(Vector2.ZERO,mark.r,mark.color)
        if mark.r>=13:
            canvas.draw_circle(Vector2(mark.r*.84,4),mark.r*.44,mark.tones[2])
            canvas.draw_circle(Vector2(-mark.r*.86,-2),mark.r*.55,mark.tones[1])
            canvas.draw_line(Vector2(-mark.r*.65,-5),Vector2(mark.r*.16,-5),mark.tones[3],2.8)
    for part in parts:
        canvas.draw_set_transform(part.p,part.angle,part.size)
        if part.has("offset"):
            canvas.draw_texture_rect_region(LAYERS,Rect2(-part.offset*1.65,Vector2.ONE*105.6),part.source)
            continue
        canvas.draw_texture_rect_region(PARTS,Rect2(-40,-40,80,80),part.source)
        var joint:Vector2=JOINTS[part.slot]
        if joint!=Vector2.ZERO:
            canvas.draw_circle(joint,4.4,REDS[2])
            canvas.draw_circle(joint+Vector2(.5,-1),2.6,REDS[1])
    canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func paint(canvas:Node2D,arena:int) -> void:
    if floors.has(arena):
        canvas.draw_texture(floors[arena].get_texture(),Vector2(0,STRIP_TOP))
    draw_layer(canvas,splashes,pieces,elapsed)
    for arc in ribbons:
        for i in range(1,arc.points.size()):
            canvas.draw_line(arc.points[i-1],arc.points[i],arc.tones[2],i*.74)
            canvas.draw_line(arc.points[i-1],arc.points[i],arc.tones[1],i*.47)
        canvas.draw_circle(arc.p,4,arc.tones[3])
    for d in drops:
        var tail:Vector2=d.p-d.v.limit_length(440)*.049
        canvas.draw_line(d.p,tail,d.color,d.radius*1.2,true)
        if d.radius>=3.6:
            canvas.draw_circle(tail.lerp(d.p,-.36),d.radius*.52,d.color)
        canvas.draw_circle(d.p,d.radius,d.color)
