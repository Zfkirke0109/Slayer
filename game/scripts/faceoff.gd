extends RefCounted
## Cinematic staging uses the live character poses and the current map.
const Boss=preload("res://scripts/captains.gd")
const INK=Color("#081219")
const BONE=Color("#ffecc5")
const GOLD=Color("#ffb755")

static func center(host,x:float,y:float,w:float,line:String,size:int,color:Color) -> void:
    host.words(x-w*.5,y,line,size,color,true,w,HORIZONTAL_ALIGNMENT_CENTER)

# A brief counter-motion previews each captain's first pattern.
static func flourish(host,id:int,origin:Vector2,time:float,hue:Color) -> void:
    var u:=clampf((time-.86)/1.06,0,1)
    if u==0 or u==1: return
    var tint:=Color(hue,.8*sin(u*PI))
    var move:String=Boss.CARDS[id][Boss.PATTERN][0]
    if move in ["rush","surge"]:
        for i in 7:
            var streak:=origin+Vector2(42+i%3*23,-52-i*24)
            host.draw_line(streak,streak+Vector2(94*sin(PI*u)+i*3,-8),tint,2.4,true)
    elif move in ["roll","twin","tide"]:
        for i in range(3 if move=="roll" else 2):
            var ripple:=fposmod(u+i*.32,1.0)
            host.draw_arc(origin+Vector2(-65,-123),20+79*ripple,-4.2,-2.1,32,Color(tint,1-ripple),4,true)
    else:
        for i in 3:
            host.draw_set_transform(origin-Vector2(0,3),0,Vector2(1,.16))
            host.draw_arc(Vector2.ZERO,45+112*fposmod(u+i*.3,1),PI,TAU,52,tint,4,true)
        host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        if move=="frost":
            for i in 13:
                var flake:=origin+Vector2(-105+17*i,-45-210*fposmod(i*.37+u*.4,1))
                host.draw_circle(flake,2.5,tint)

static func paint(host) -> void:
    var m=host.m
    var id:int=m.boss_profile
    var card:Array=Boss.CARDS[id]
    var hue:Color=Color(card[Boss.COLOR])
    var time:float=Boss.INTRO_TIME-m.intro_left
    var arrival:=smoothstep(.03,.81,time)
    var clash:=smoothstep(1.66,1.94,time)
    var release:=smoothstep(1.97,2.41,time)
    var closing:=smoothstep(3.55,3.9,time)
    var jolt:=maxf(0,1-absf(time-1.94)*7)
    var offset:=sin(time*103)*jolt*5
    var lift:=absf(sin(time*12))*(1-arrival)*8
    var backdrop:=Rect2(-40-time*6,-20,1080,608)
    if m.trip.map_index>=0:
        host.winter.landscape(host,m.trip.map_index,backdrop)
        host.draw_rect(Rect2(0,0,960,540),Color(.03,.06,.12,.36))
    else:
        host.draw_texture_rect(host.GROUNDS[m.arena],backdrop,false,Color(.61,.62,.71))
    host.draw_rect(Rect2(0,0,960,540),Color(.04,.065,.12,.39))
    # Two moving shafts of light meet at the line of the duel.
    for side in [-1,1]:
        var tint:=GOLD if side<0 else hue
        var edge:float=480+side*(230-158*arrival+41*release)
        var lane:=PackedVector2Array([Vector2(edge-91,0),Vector2(edge+71,0),
            Vector2(edge-55,438),Vector2(edge-278,438)])
        host.draw_colored_polygon(lane,Color(tint,.085))
        for i in 12:
            host.draw_arc(Vector2(480+side*241,285),128+i*5,-PI,TAU,60,Color(tint,.026),5)
    for i in 43:
        var particle:=Vector2(fposmod(i*157.0+time*(20+i%11),976)-8,
            420-fposmod(i*59.0+time*(21+2*(i%22)),325))
        host.draw_line(particle,particle+Vector2(-3,5),Color(hue if i%2 else GOLD,.62),1.8,true)
    var floor_y:=403.0+offset
    host.draw_rect(Rect2(0,floor_y,960,150),Color("#10191f"))
    host.draw_line(Vector2(0,floor_y),Vector2(960,floor_y),Color(hue,.72),2)
    var knight_x:=lerpf(-98,244,arrival)+95*clash-93*release+offset
    var rival_x:=lerpf(1060,714,arrival)-100*clash+91*release+offset
    for px in [knight_x,rival_x]:
        host.draw_set_transform(Vector2(px,floor_y),0,Vector2(1,.115))
        host.draw_circle(Vector2.ZERO,114,Color(0,0,0,.56))
        host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    flourish(host,id,Vector2(rival_x,floor_y),time,hue)
    var stride:=int(time*12)%8
    var knight_size:=2.49+.12*time/3.9
    var running:=arrival<1
    var attack:=time>1.65 and time<2.17
    var hero_y:float=floor_y-lift-absf(sin(time*3))*2
    host.actor(1 if attack else 0,stride if running else 0,knight_x,host.Model.GROUND-hero_y,1,knight_size,jolt-.71)
    var hand:=Vector2(knight_x+knight_size*(37 if attack else 27),hero_y-knight_size*(42 if attack else 50))
    var angle:float=-.38-1.13*smoothstep(1.1,1.7,time)+1.49*clash-.85*release
    host.paint_gear(0,hand,angle,1.97)
    var frame:=stride if running else 8+clampi(int((time-.84)*6),0,5)
    if time>1.85: frame=14 if time<2.24 else 15
    var zoom:float=2.24*host.Model.SCALE[id]+.07*time/3.9
    if id in [20,22]:
        lift+=sin(PI*clampf((time-1.18)/.72,0,1))*39
    host.patrol_actor(id,frame,Vector2(rival_x,floor_y-lift+sin(3*time)*2),-1,zoom,jolt-.78)
    if time>1.86 and time<2.42:
        var u:float=(time-1.86)/.56
        var point:=Vector2(509,277)
        for i in 26:
            var ray:=Vector2.RIGHT.rotated(i*2.392)
            var reach:=ray*(65+17*(i%9))
            host.draw_line(point+reach*u*u,point+reach*u,Color(BONE if i%3 else hue,1-u),3.5,true)
        host.draw_circle(point,38*jolt,Color(BONE,.78*jolt))
        host.draw_line(point+Vector2(-89,120)*jolt,point+Vector2(99,-144)*jolt,Color(BONE,jolt),6,true)
    # Name strips and dialogue are outside the animated combat silhouettes.
    host.draw_rect(Rect2(0,0,960,96),INK)
    host.draw_line(Vector2(0,95),Vector2(480,95),GOLD,3)
    host.draw_line(Vector2(480,95),Vector2(960,95),hue,3)
    center(host,234,31,415,"THE BLACK KNIGHT",15,GOLD)
    center(host,234,76,415,"SLAYER",36,BONE)
    center(host,720,31,435,card[Boss.RANK].to_upper(),15,hue)
    center(host,720,76,453,card[Boss.NAME].to_upper(),31,BONE)
    center(host,480,61,85,"VS",25,GOLD)
    var reply:=time>1.95
    center(host,480,437,922,"SLAYER" if reply else card[Boss.NAME].to_upper(),15,GOLD if reply else hue)
    center(host,480,474,920,card[Boss.REPLY] if reply else card[Boss.TAUNT],27,BONE)
    var place:String=m.location_name().to_upper()
    if time>=1.25 and time<2.55: place+="     ·     "+card[Boss.MOVE].to_upper()
    host.words(24,520,place,15,hue,true)
    host.words(606,520,"TAP TO SKIP   ›",15,BONE,true,329,HORIZONTAL_ALIGNMENT_RIGHT)
    host.draw_rect(Rect2(0,536,960*time/Boss.INTRO_TIME,4),hue)
    if closing>0: host.draw_rect(Rect2(0,0,960,540),Color(INK,closing))
