extends RefCounted
## Active motion belongs to a round. Each arena keeps a single strip of resting artwork.
const GROUND:=402.0
const STRIP_TOP:=320.0
const PARTS=preload("res://art/parts.png")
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
    pieces=[]
    drops=[]
    splashes=[]
    moving=0

func clear() -> void:
    reset_motion()
    for viewport in floors.values():
        viewport.queue_free()
    floors.clear()

func burst(x:float,profile:int,face:int,size:float,direction:int,motion:String,
        elevation:float,rng:RandomNumberGenerator) -> void:
    x=clampf(x,22,938)
    var impulse:=Vector2(155,-180)
    var spread:=4.4
    match motion:
        "low": impulse=Vector2(162,-98)
        "lift": impulse=Vector2(72,-345)
        "slam": impulse=Vector2(48,-118); spread=9.1
        "burst": impulse=Vector2(65,-275); spread=10.6
    for i in PIVOTS.size():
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
            "source":Rect2(160*i,160*profile,160,160),"size":Vector2(face,1)*size})
        moving+=1
    var height:float=19.0 if motion=="low" else 46.0
    for i in (56 if motion=="burst" else 38):
        var vel:=Vector2(rng.randf_range(-211,211)+direction*impulse.x*.8,
            impulse.y*rng.randf_range(.27,1.24)+rng.randf_range(-75,95))
        drops.append({"p":Vector2(x,GROUND-elevation-height+rng.randf_range(-18,9)),
            "v":vel,"radius":rng.randf_range(1.2,3.8),"color":REDS[i%4],"stain":i%4==0})
    pool(x,GROUND+7,22*size,0)

func pool(x:float,y:float,radius:float,tone:int) -> void:
    var center:=Vector2(clampf(x,3,957),y)
    splashes.append({"p":center,"r":radius,"color":REDS[tone]})

func tick(dt:float) -> void:
    if moving==0 and drops.is_empty(): return
    for part in pieces:
        if part.rest: continue
        part.v.y+=977.0*dt
        part.p+=part.v*dt
        if part.bounces==0:
            part.angle+=part.spin*dt
        else:
            part.angle=lerp_angle(part.angle,part.target,minf(1,dt*22))
        if part.p.x<18 or part.p.x>942:
            part.p.x=clampf(part.p.x,18,942)
            part.v.x*=-.48
        if part.p.y<part.floor: continue
        part.p.y=part.floor
        part.bounces+=1
        if part.bounces==1 and part.slot in [0,2,3,4,5,6]:
            pool(part.p.x,part.floor+RADII[part.slot]*.75,13 if part.slot==2 else 6.8,2)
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
            if d.stain: pool(d.p.x,GROUND+fposmod(d.p.x,12),d.radius*2.7,1)
            drops.remove_at(i)

static func draw_layer(canvas:Node2D,marks:Array,parts:Array) -> void:
    for mark in marks:
        canvas.draw_set_transform(mark.p,0,Vector2(1,.32))
        canvas.draw_circle(Vector2.ZERO,mark.r,mark.color)
        if mark.r>=13:
            canvas.draw_circle(Vector2(mark.r*.84,4),mark.r*.44,REDS[2])
            canvas.draw_circle(Vector2(-mark.r*.86,-2),mark.r*.55,REDS[1])
            canvas.draw_line(Vector2(-mark.r*.65,-5),Vector2(mark.r*.16,-5),REDS[3],2.8)
    for part in parts:
        canvas.draw_set_transform(part.p,part.angle,part.size)
        canvas.draw_texture_rect_region(PARTS,Rect2(-40,-40,80,80),part.source)
        var joint:Vector2=JOINTS[part.slot]
        if joint!=Vector2.ZERO:
            canvas.draw_circle(joint,3.6,REDS[2])
            canvas.draw_circle(joint+Vector2(.5,-1),2.6,REDS[1])
    canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func paint(canvas:Node2D,arena:int) -> void:
    if floors.has(arena):
        canvas.draw_texture(floors[arena].get_texture(),Vector2(0,STRIP_TOP))
    draw_layer(canvas,splashes,pieces)
    for d in drops:
        canvas.draw_line(d.p,d.p-d.v*.034,d.color,d.radius,true)
        canvas.draw_circle(d.p,d.radius,d.color)
