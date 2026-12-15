extends RefCounted
## Bounded, short-lived arcade effects derived from the adult patrol's illustrated atlas.
const GROUND=402.0
const CAST=preload("res://art/cast.png")
const CUTS=[
    Rect2(36,26,55,34),Rect2(50,60,28,29),Rect2(32,60,18,29),
    Rect2(78,60,22,29),Rect2(43,89,21,34),Rect2(64,89,23,34)
]
const REDS=[Color("#9f1327"),Color("#cb2332"),Color("#771022"),Color("#ff4241")]
var pieces:Array=[]
var drops:Array=[]
var splashes:Array=[]

func clear() -> void:
    pieces.clear()
    drops.clear()
    splashes.clear()

func burst(x:float,kind:int,face:int,rng:RandomNumberGenerator) -> void:
    var size:float=[.93,1.02,.98,1.17][kind]
    for rect in CUTS:
        var delta:Vector2=rect.get_center()-Vector2(64,122)
        var pos=Vector2(x+delta.x*face*size,GROUND+delta.y*size)
        var velocity=Vector2(delta.x*face*5+rng.randf_range(-80,80),rng.randf_range(-280,-132))
        var region=Rect2(rect.position*2+Vector2(0,(2+kind)*256),rect.size*2)
        pieces.append({"p":pos,"v":velocity,"rotation":0.0,"spin":rng.randf_range(-9,9),
            "source":region,"size":Vector2(face,1)*size,"life":1.38})
    for i in 38:
        var velocity=Vector2(rng.randf_range(-190,190),rng.randf_range(-280,42))
        drops.append({"p":Vector2(x,GROUND-rng.randf_range(25,78)),"v":velocity,
            "radius":rng.randf_range(1.3,4.1),"color":REDS[i%4]})
    while pieces.size()>36: pieces.pop_front()
    while drops.size()>228: drops.pop_front()

func tick(dt:float) -> void:
    for part in pieces:
        part.life-=dt
        part.v.y+=810*dt
        part.p+=part.v*dt
        part.rotation+=part.spin*dt
        if part.p.y>GROUND-6:
            part.p.y=GROUND-6
            part.v*=Vector2(.64,-.29)
            part.spin*=.58
    pieces=pieces.filter(func(p):return p.life>0)
    for d in drops:
        d.v.y+=765*dt
        d.p+=d.v*dt
        if d.p.y>=GROUND:
            splashes.append({"p":Vector2(d.p.x,GROUND+fposmod(d.p.x,8)),
                "radius":d.radius*2.4,"color":d.color,"life":5.0})
    drops=drops.filter(func(d):return d.p.y<GROUND)
    for mark in splashes: mark.life-=dt
    splashes=splashes.filter(func(mark):return mark.life>0)
    while splashes.size()>180: splashes.pop_front()

func paint(canvas:Node2D) -> void:
    for mark in splashes:
        canvas.draw_set_transform(mark.p,0,Vector2(1,.31))
        canvas.draw_circle(Vector2.ZERO,mark.radius,Color(mark.color,minf(.83,mark.life)))
    for part in pieces:
        canvas.draw_set_transform(part.p,part.rotation,part.size)
        var dims:Vector2=part.source.size/2
        var alpha:=clampf(part.life*3.2,0,1)
        canvas.draw_texture_rect_region(CAST,Rect2(-dims/2,dims),part.source,Color(1,1,1,alpha))
        canvas.draw_circle(Vector2(0,-dims.y*.29),3.3,Color(REDS[0],alpha))
    canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    for d in drops:
        canvas.draw_line(d.p,d.p-d.v*.033,d.color,d.radius,true)
        canvas.draw_circle(d.p,d.radius,d.color)
