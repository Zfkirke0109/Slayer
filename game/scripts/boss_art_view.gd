extends RefCounted
const A=preload("res://scripts/boss_arts.gd")
const SIGILS=preload("res://art/havoc/sigils.png")

static func stamp(h,id:int,p:Vector2,radius:float,col:Color) -> void:
    var square:=Vector2.ONE*radius
    var src:=Rect2(A.ARTS[id][A.SEAL]*32,0,32,32)
    h.draw_texture_rect_region(SIGILS,Rect2(p-square,square*2),src,col)

static func paint(h,e:Dictionary,sz:float) -> void:
    var spec:Array=A.ARTS[e.profile]
    var u:=clampf(e.art_age/e.art_span,0,1)
    var release:=clampf((e.art_age-e.art_span)/.48,0,1)
    var arc:=smoothstep(.33,1,u)
    var col:=Color(spec[A.TONE])
    var center:=Vector2(e.x,402-e.h)
    var pivot:=center-Vector2(0,48*sz)
    var active:=Color(col,1-release)
    var count:int=3+spec[A.SEAL]%5
    # Landings and paths describe the move without showing the answer.
    if spec[A.FORM]=="rush":
        h.draw_line(Vector2(e.art_from,395),Vector2(e.art_to,395),Color(active,.55*(1-u)),5)
    elif spec[A.FORM]=="leap":
        var foot:=Vector2(e.art_to,401)
        h.draw_set_transform(foot,0,Vector2(1,.22))
        h.draw_circle(Vector2.ZERO,66,Color(col,.23*(1-release)))
        h.draw_arc(Vector2.ZERO,66,0,TAU,36,active,4)
        h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    if not h.reduced:
        var radius:=78-28*arc+release*131
        for j in count:
            var ray:=Vector2.UP.rotated(TAU*j/count+e.face*u*(1.6+spec[A.SEAL]%4))
            var tip:=pivot+ray*radius
            var tail:=pivot+ray.rotated(-e.face*.68)*(radius+21)
            h.draw_line(tail,tip,Color(col,.5*(1-release)),3)
            h.draw_circle(tip,4,active)
        if spec[A.FORM] in ["cross","rush"] and u>.34 and u<1:
            for j in [2,1]:
                var p:=center.lerp(Vector2(e.art_from,402),.14*j)
                h.patrol_actor(e.profile,10+j,p,e.face,sz,0,Color(col,.38/j))
    if release>0:
        h.draw_arc(center,38+release*144,PI,TAU,40,active,6-4*release)
    var ring:=Vector2(clampf(e.art_to,57,903),215.0)
    if spec[A.FORM] in ["rise","back"]: ring=Vector2(clampf(e.art_from-e.face*89,57,903),231)
    var rad:=28+12*u+release*21
    h.draw_circle(ring,rad,Color("#0d1d29",.84*(1-release)))
    h.draw_arc(ring,rad,-PI*.5,TAU*maxf(.025,u)-PI*.5,38,active,3)
    stamp(h,e.profile,ring,rad*.81,active)
    var angle:float=0 if h.reduced else (spec[A.SPIN]*TAU*arc-.22*sin(PI*u))*e.face
    var base:=pivot+Vector2(0,48*sz).rotated(angle)
    var frame:=8+clampi(int(u*6),0,5) if u<1 else (14 if release<.56 else 15)
    h.patrol_actor(e.profile,frame,base,e.face,sz,e.flash,Color.WHITE,angle)
