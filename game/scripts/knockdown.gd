extends RefCounted
## One continuous fall for the classic, holiday, castle, river and camp patrols.
## Pivot around the centre of the sprite, not the point between its boots.
const GROUND:=402.0
const LAND_TIME:=0.36
const SETTLE_TIME:=0.54
const DURATION:=1.14
const GOLD=Color("#ffd05e")
const INK=Color("#20222c")
var profile:int
var facing:int
var direction:int
var size:float
var origin:Vector2
var landing:Vector2
var pivot:float
var arc:float
var age:=0.0
var still:bool
var center:Vector2
var rotation:float

func _init(event:Array,scale_factor:float,reduced:bool) -> void:
    profile=event[4]
    facing=event[5]
    direction=event[6]
    size=scale_factor
    still=reduced
    pivot=(48.0 if profile<25 else 46.0)*size
    var margin:=ceilf(66.0*size)
    var x:float=event[1]
    origin=Vector2(clampf(x,margin,960-margin),GROUND-maxf(0.0,event[8])-pivot)
    var drift:=0.0 if reduced else (10.0 if event[7]=="slam" else 32.0)
    landing=Vector2(clampf(x+direction*drift,margin,960-margin),GROUND-(37.0 if size>=1.18 else 29.0)*size)
    arc=42 if event[7]=="lift" else (8 if event[7]=="slam" else 22)
    advance(0.0,reduced)

func advance(dt:float,reduced:bool) -> void:
    # Switching on reduced motion finishes the fall and cannot rewind it.
    still=still or reduced
    age=DURATION if still else minf(age+dt,DURATION)
    var progress:=minf(1.0,age/LAND_TIME)
    center=origin.lerp(landing,progress)
    center.y-=4.0*arc*progress*(1.0-progress)
    rotation=direction*PI*0.5*smoothstep(0.0,1.0,progress)
    if age>LAND_TIME and age<SETTLE_TIME:
        var bounce:=(age-LAND_TIME)/(SETTLE_TIME-LAND_TIME)
        center.y-=5.0*sin(PI*bounce)
        rotation-=direction*0.10*sin(PI*bounce)

func paint(h) -> void:
    var base:=center+Vector2(0,pivot).rotated(rotation)
    var rest:=smoothstep(SETTLE_TIME,DURATION,age)
    h.shadow_at(center.x,lerpf(20.0,43.0,absf(sin(rotation)))*size)
    h.patrol_actor(profile,0,base,facing,size,0,Color.WHITE.lerp(Color("#a7bcc1"),rest),rotation)
    if age<LAND_TIME or age>=DURATION or still or h.reduced: return
    var t:=(age-LAND_TIME)/(DURATION-LAND_TIME)
    var top:=center-Vector2(0,41*size)
    # Small gold stars separate a knockout from an active or retreating unit.
    for i in (3 if h.effects==2 else 1):
        var a:=i*TAU/3+t*4.0
        var p:=top+Vector2(26*cos(a),7*sin(a)-8*t)
        var radius:=(5+sin(a))*(1-smoothstep(.62,1,t))
        if radius<.6: continue
        var points:=PackedVector2Array()
        for k in 8:
            points.append(p+Vector2.from_angle(k*PI/4+a*.23)*radius*(1 if k%2==0 else .38))
        h.draw_colored_polygon(points,GOLD)
        points.append(points[0])
        h.draw_polyline(points,INK,1.1,true)
