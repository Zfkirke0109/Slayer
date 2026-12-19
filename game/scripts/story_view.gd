extends RefCounted
const S=preload("res://scripts/story.gd")
const F=preload("res://scripts/faceoff.gd")
const GOLD=Color("#ffbc67")
const TEAL=Color("#8edbd1")
const PAPER=Color("#fff0da")
const INK=Color("#0c2028")
const MUTED=Color("#a1b1b6")
const PATH=Color("#42626a")
const CHAPTER_PREV=Rect2(345,97,58,50)
const CHAPTER_NEXT=Rect2(858,97,58,50)


static func chip(h,where: Vector2,zoom: float,angle:=0.0) -> void:
    h.draw_set_transform(where,angle,Vector2.ONE*zoom)
    h.draw_rect(Rect2(-33,-20,70,48),Color("#061417"))
    h.draw_rect(Rect2(-35,-24,70,48),GOLD)
    h.draw_rect(Rect2(-32,-21,64,42),Color("#165248"))
    h.draw_rect(Rect2(-28,-17,56,34),Color("#49967a"),false,1)
    for side in[-1,1]:
        for corner in[-1,1]:
            h.draw_rect(Rect2(27*side-2,16*corner-2,5,5),PAPER)
        h.draw_line(Vector2(side*15,0),Vector2(side*24,0),GOLD,2)
    h.draw_rect(Rect2(-2,5,5,10),GOLD)
    for y in[-15,-8,-2]:
        var width: float=14+y*0.35
        h.draw_colored_polygon(PackedVector2Array([Vector2(0,y),Vector2(width,y+11),Vector2(-width,y+11)]),PAPER if y==-15 else Color("#b3edab"))
    h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func backdrop(h,n:int,rect:Rect2) -> void:
    if n<9: h.draw_texture_rect(h.GROUNDS[S.ground(n)],rect,false)
    else: h.winter.landscape(h,S.map_index(n),rect)

static func chapter_limit(ch:int) -> int:
    return S.COUNT if ch==S.STARTS.size()-1 else S.STARTS[ch+1]

static func point(n:int) -> Vector2:
    var ch:=S.chapter(n)
    var width:float=446.0/(chapter_limit(ch)-S.STARTS[ch]-1)
    return Vector2(407+(n-S.STARTS[ch])*width,396)

static func tap(h,p:Vector2) -> void:
    var w=h.winter
    var ch:=S.chapter(w.replay)
    if CHAPTER_PREV.has_point(p) or CHAPTER_NEXT.has_point(p):
        var shift:=1 if CHAPTER_NEXT.has_point(p) else -1
        w.replay=S.STARTS[posmod(ch+shift,S.CHAPTERS.size())]
        w.ending=false
        h.cue("dash")
        return
    for i in range(S.STARTS[ch],chapter_limit(ch)):
        if point(i).distance_to(p)<40:
            w.replay=i
            w.ending=false
            h.cue("dash")
            return

static func route(h,n:int,cleared:int,ending:bool) -> void:
    var ch:=S.chapter(n)
    var prior: Array=h.inventory.ahead.get(str(S.ROUTE),[])
    var t:float=0 if h.reduced else h.local_time
    var panel:=Rect2(345,97,570,259)
    backdrop(h,0 if ending else n,panel)
    h.draw_rect(panel,Color(INK,.18))
    h.draw_rect(Rect2(345,97,570,50),Color(INK,.90))
    h.draw_rect(Rect2(345,276,570,80),Color(INK,.94))
    h.draw_rect(panel,PATH,false,2)
    h.button(CHAPTER_PREV,"‹")
    h.button(CHAPTER_NEXT,"›")
    F.center(h,630,129,450,"%02d    /    %s"%[ch+1,S.CHAPTERS[ch].to_upper()],19,GOLD)
    var id:=S.boss(n)
    var label:=S.title(n,h.Model.NAMES)
    var note:="Patrol" if id<0 else S.E.boss_name(id)
    if ending:
        label="The forest is home"
        note="Relay won. The lantern is lit. The "+S.CHIP+" is safe."
        chip(h,Vector2(811,213+3*sin(t*2)),1.58,0.12)
    else: note="Stage %02d   ·   "%(n+1)+note
    h.actor(0,int(7*t)%8,426,129,1,1.14)
    if not ending and id>=0:
        h.patrol_actor(id,int(7*t)%(20 if id==52 else 8),Vector2(830,274),-1,1.19)
    elif not ending:
        var id2:int=S.E.FIRST_RANGER+posmod(n-1,15) if n else 133
        h.patrol_actor(id2,int(7*t)%8,Vector2(835,274),-1,1.06)
    F.center(h,630,308,558,label,24,PAPER)
    F.center(h,630,337,558,note,16,TEAL)
    var start:int=S.STARTS[ch]
    var stop:=chapter_limit(ch)
    h.draw_line(point(start),point(stop-1),PATH,4)
    h.draw_line(point(start),point(clampi(cleared,start,stop-1)),TEAL,4)
    for i in range(start,stop):
        var p:=point(i)
        var hue:=GOLD if i==n else (TEAL if i<cleared or i+1 in prior else MUTED)
        h.draw_circle(p,24,INK)
        h.draw_arc(p,23,0,TAU,32,hue,3 if i==n else 1,true)
        if i==n: h.draw_circle(p,19,GOLD)
        if S.boss(i)>=0:
            var tip:=p-Vector2(0,26)
            h.draw_colored_polygon(PackedVector2Array([tip,tip+Vector2(-6,-7),tip+Vector2(6,-7)]),hue)
        F.center(h,p.x,p.y+6,43,"%02d"%(i+1),17,INK if i==n else hue)
    h.button(h.Winter.PREV,"‹")
    h.button(h.Winter.NEXT,"›")
    F.center(h,471,474,106,"%02d / %02d"%[n+1,S.COUNT],17,PAPER)
    F.center(h,471,497,106,"%02d CLEAR"%(cleared+prior.size()),13,TEAL)
    var action:="Start campaign" if n==0 else "Continue at stage %d"%(n+1)
    if n>cleared: action="Play stage %d"%(n+1)
    if n<cleared or n+1 in prior: action="Replay stage %d"%(n+1)
    h.button(h.Winter.START,action)

static func arrival(h) -> void:
    var m=h.m
    var n:int=m.stage
    var ch:=S.chapter(n)
    var t:float=(4.4 if n in S.STARTS else 3.4)-m.trip.arrival
    var u:=1.0 if h.reduced else smoothstep(0,1.5,t)
    backdrop(h,n,Rect2(-50+50*u,-14,1010,568))
    h.draw_rect(Rect2(0,0,960,540),Color(INK,.24))
    h.draw_rect(Rect2(0,0,960,103),Color(INK,.94))
    h.draw_rect(Rect2(0,410,960,130),Color(INK,.97))
    var frame:=int(t*10)%8 if u<1 else 0
    h.actor(0,frame,60+171*u,0,1,1.67)
    h.paint_gear(h.inventory.equipped,Vector2(92+171*u,327),-.43,1.32)
    for i in [1,0,2]:
        var id:int=m.trip.lineup[i]
        var size:float=h.Model.SCALE[id] if id<25 else h.Trip.size(id)
        var loc:=Vector2(849-i*106+175*(1-u),398-i%2*14)
        h.patrol_actor(id,frame,loc,-1,1.43*size)
    F.center(h,480,37,900,S.TITLE.to_upper()+"     /     %02d     %s"%[ch+1,S.CHAPTERS[ch].to_upper()],18,TEAL)
    F.center(h,480,81,920,"STAGE %02d     ·     "%(n+1)+S.title(n,h.Model.NAMES).to_upper(),29,GOLD)
    F.center(h,480,464,932,S.LINES[n],21,PAPER)
    h.words(36,512,"BLACK KNIGHT",15,TEAL,true)
    if n in[0,53,58,S.COUNT-1]:
        chip(h,Vector2(62,51),1.12,-.08)
    h.words(782,512,"TAP TO SKIP   ›",15,GOLD,true)
