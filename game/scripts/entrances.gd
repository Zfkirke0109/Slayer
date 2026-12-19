extends RefCounted


const F=preload("res://scripts/faceoff.gd")
const Crest=preload("res://scripts/boss_art_view.gd")
const StoryView=preload("res://scripts/story_view.gd")
const INK=Color("#091824")
const TIMBER=Color("#422636")
const BRASS=Color("#cf8653")
const GOLD=Color("#ffcc71")
const W=Color("#fff2da")
const WATER=Color("#369cca")
const FOAM=Color("#94f8f4")
const LINES={
    52: ["Light spills through the pavilion floor.","Two faces turn. Eight lamps answer."],
    127: ["A chain rattles high above the gate.","I kept your gate. Now I keep you out."],
    132: ["The king rises from an empty throne.","If the crown fits, whose castle is it?"],
    170: ["A corner of the Chip starts to unfold.","I sold the shade. You can keep the stumps."],
    201: ["One soft note. A hundred tiny lights.","Watch the lights. They know the tune."],
    202: ["A cable sings between the towers.","You followed my flags all the way here."],
    203: ["The last ferry crosses without a sound.","The fare is one dry pair of boots."],
    204: ["A whistle cuts through the surf.","Pier’s closed. The tide just changed."],
    205: ["The great wheels turn against the current.","You got the trees. The water stays with me."],
    246: ["The first lantern vanishes into the ferns.","Catch me before the last firefly blinks!"],
    247: ["A birch paddle cuts the water in two.","I’ll give you a head start. Can that armour float?"],
    248: ["A yellow light threads through the climbing beans.","Mind the squash. I just planted those."],
    249: ["A tiny star slips loose from the sky.","You took the long way. I took a shortcut."],
    250: ["Five lights meet at the cedar doors.","Last leg, knight. First one to the hall wins!"]
}

static func gate(h,center: float,reveal: float,king: bool) -> void:
    var metal:=GOLD if king else BRASS
    h.draw_rect(Rect2(center-145,96,290,310),INK)
    for side in[-1,1]:
        var x: float=center+side*157
        h.box(Rect2(x-17,90,34,317),TIMBER,metal)
        for y in[112,171,230,289,348]:
            h.draw_rect(Rect2(x-18,y,36,4),metal)
        h.draw_circle(Vector2(x,202),13,metal)
        h.draw_circle(Vector2(x,202),8,W)
    if king:
        for side in[-1,1]:
            var width:=144*(1-reveal)
            if width<1: continue
            var x: float=center-144 if side<0 else center+144-width
            h.box(Rect2(x,98,width,309),TIMBER,metal)
            for i in 4:
                h.draw_rect(Rect2(x+width*(i+0.5)/4,109,2,279),BRASS)
            h.draw_circle(Vector2(x+width*(0.5-side*0.34),255),minf(9,width*0.07),metal)
    else:
        var y:=385-reveal*300
        for i in 9:
            var x:=center-128+i*32
            if y>95:
                h.draw_rect(Rect2(x-5,95,10,y-95),BRASS)
                h.draw_rect(Rect2(x-2,95,2,y-95),GOLD)
                h.draw_colored_polygon(PackedVector2Array([Vector2(x-8,y),Vector2(x,y+18),Vector2(x+8,y)]),BRASS)
        for j in 5:
            if y-18-j*62>96: h.draw_rect(Rect2(center-145,y-18-j*62,290,10),metal)

static func river(h,id: int,pos: Vector2,t: float,u: float) -> void:
    if id==203:
        var hull:=PackedVector2Array([pos+Vector2(-169,-9),pos+Vector2(-117,26),pos+Vector2(120,26),pos+Vector2(157,-9)])
        h.draw_colored_polygon(hull,TIMBER)
        h.draw_line(hull[0],hull[3],BRASS,7)
        for i in[-1,1]:
            var p:=pos+Vector2(i*114,-8)
            h.draw_line(p,p-Vector2(0,116),TIMBER,8)
            h.box(Rect2(p.x-12,p.y-131,24,37),GOLD,INK)
            h.draw_line(p-Vector2(0,122),p-Vector2(0,103),W,6)
    if id==247:
        var bow:=pos+Vector2(-187,-44)
        var stern:=pos+Vector2(170,-41)
        var lip:=PackedVector2Array([bow,pos+Vector2(-111,-11),pos+Vector2(93,-11),stern])
        var body:=lip.duplicate()
        body.append_array(PackedVector2Array([pos+Vector2(120,20),pos+Vector2(84,29),pos+Vector2(-95,29),pos+Vector2(-135,21)]))
        h.draw_colored_polygon(body,BRASS)
        body.append(bow)
        h.draw_polyline(body,INK,5)
        h.draw_polyline(lip,GOLD,5)
        for j in range(-5,6):
            var a:=pos+Vector2(j*24,-5)
            h.draw_line(a,a+Vector2(-j*1.4,21),TIMBER,3)
        h.draw_line(pos+Vector2(-106,22),pos+Vector2(95,22),GOLD,3)
    if id==204:
        for i in 6:
            var at:=Vector2(pos.x+70+i*47,pos.y+25-15*i)
            h.draw_circle(at,59,WATER)
            h.draw_arc(at,58,PI,TAU,32,FOAM,6)
        h.draw_line(pos+Vector2(-102,-2),pos+Vector2(109,-2),GOLD,12)
        h.draw_line(pos+Vector2(-102,-2),pos+Vector2(-124,-14),GOLD,10)
    if id==205:
        for i in range(-2,3):
            var top:=159-40*(2-absi(i))
            var x:=635+i*114
            var width:=65*(1.0-.63*u)
            h.draw_rect(Rect2(x-width,top,width*2,407-top),Color(WATER,0.76))
            for j in 6:
                var y:=top+fposmod(j*61+t*149,405-top)
                h.draw_rect(Rect2(x+width*sin(j*5.18),y,3,21),FOAM)
    for j in 30:
        var x:=fposmod(j*103-t*91,1030)
        var y:=398+sin(j+t*3)*4
        h.draw_line(Vector2(x,y),Vector2(x+22,y),FOAM if j%3 else WATER,3)

static func draw(h,w,id: int,time: float) -> void:
    var t:=2.9 if h.reduced else time
    var push:=smoothstep(0.0,1.85,t)
    var reveal:=smoothstep(0.33,1.45,t)
    var arrive:=smoothstep(0.8,2.25,t)
    var tone:=Color(h.m.Arts.ARTS[id][1])
    var pos:=Vector2(662,392)
    var scale:=2.26
    var frame:=int(t*9)%8 if arrive<1 else 8+mini(7,int((t-2.25)*10))
    if h.reduced: frame=0
    var zoom:=1.0+0.12*push
    var left:=-625*(zoom-1)
    if id==250:

        zoom+=0.45
        left=681-480*zoom
    w.landscape(h,h.m.trip.map_index,Rect2(left,-252*(zoom-1),960*zoom,540*zoom))
    h.draw_rect(Rect2(0,0,960,540),Color(INK,0.33))
    if id>=246:
        var enter:=smoothstep(0.25,1.82,t)
        pos.x=1037-386*enter
        scale=h.m.Trip.size(id)*1.64
        if id==247:
            pos.y=363-7*sin(4*t)
            river(h,id,pos,t,enter)
        elif id==249:
            pos.y=385-136*sin(enter*PI)
            for j in 10:
                var starpos:=Vector2(473+46*j,182-51*sin(j*0.57+t*0.69))
                if j*0.13<t: Crest.stamp(h,id,starpos,9,tone)
        elif id==250:
            gate(h,681,reveal,true)
            pos.x=681-43*arrive
            scale*=0.64+0.36*arrive
        elif id==248:
            for j in 18:
                var at:=Vector2(401+j*31,388-(48+60*absf(cos(j*1.8)))*reveal)
                h.draw_line(at,Vector2(at.x,404),Color("#458050"),4)
                h.draw_line(at,at+Vector2(15*sin(j+1),-11),Color("#b4db76"),6)
                h.draw_circle(at,4,tone)

        var lamp:=Vector2(460+81*cos(t*2),191+42*sin(t*2)).lerp(pos+Vector2(-128,-126),arrive)
        for j in 15:
            var mote:=lamp+Vector2.from_angle(t+j*TAU/15)*(32+13*sin(j*3+t))
            h.draw_circle(mote,2.6,tone)
        h.draw_circle(lamp,32,Color(tone,0.22))
        h.box(Rect2(lamp.x-12,lamp.y-19,24,38),tone,INK)
        h.draw_rect(Rect2(lamp.x-15,lamp.y-20,30,6),BRASS)
        h.draw_rect(Rect2(lamp.x-15,lamp.y+14,30,6),BRASS)
        Crest.stamp(h,id,lamp,11,INK)
    elif id in[127,132]:
        gate(h,684,reveal,id==132)
        pos.x=684-67*arrive
        scale=1.12+1.34*arrive
    elif id==52:
        pos=Vector2(625,401-22*reveal)
        scale=1.4+1.34*reveal
        frame=roundi(10*smoothstep(1.13,1.67,t)+10*smoothstep(2.93,3.74,t))
        if h.reduced: frame=0 if time<1.7 else 10
        for r in range(6,0,-1):
            h.draw_circle(Vector2(pos.x,252),r*30,Color(tone,0.05*reveal))
        for i in 8:
            var at:=Vector2(380+i*70,384)
            h.draw_line(at,at-Vector2(0,35),BRASS,8)
            if t>i*0.24:
                h.draw_circle(at-Vector2(0,38),13,Color(GOLD,0.32))
                h.draw_circle(at-Vector2(0,38),6,W)
        h.box(Rect2(508,381,234,24),TIMBER,GOLD)
    elif id==170:
        var center:=Vector2(643,239)
        if arrive<1:
            StoryView.chip(h,center.lerp(Vector2(556,288),arrive),3.7-2.8*arrive,0.08+arrive*0.28)
        for j in 14:
            var angle:=TAU*j/14+t*0.76
            var leaf:=center+Vector2.from_angle(angle)*(76+155*arrive)
            h.draw_line(leaf,leaf+Vector2.from_angle(angle-.95)*22,tone,6)
        scale*=arrive
    elif id==201:
        pos.x+=268*(1-push)
        for j in 32:
            var source:=Vector2(j*31,160+103*sin(2.1*j+t))
            var end:=pos+Vector2.from_angle(t+j*TAU/32)*(129+14*sin(t*4+j))-Vector2(0,112)
            var pt:=source.lerp(end,arrive)
            h.draw_circle(pt,8,Color(tone,0.22))
            h.draw_circle(pt,3,W)
    elif id==202:
        var anchor:=Vector2(987,92).lerp(Vector2(660,146),push)
        h.draw_line(Vector2(996,90),Vector2(390,191),INK,6)
        h.draw_circle(anchor,14,GOLD)
        h.draw_circle(anchor,7,INK)
        pos=anchor+Vector2(-12,206+39*smoothstep(1.83,2.26,t))
        if t<1.9: h.draw_line(anchor,pos-Vector2(0,163),GOLD,5)
    else:
        if id==205:
            pos.y-=70*(1-arrive)
            scale=1.15+1.24*arrive
        else:
            pos.x=1050-419*push
            pos.y=366-9*sin(4*t)
        river(h,id,pos,t,push)
    var visible: float=reveal
    if id in[127,132,250]: visible=smoothstep(1.05,1.53,t)
    if id==170: visible=arrive
    if visible>0: w.actor(h,id,frame,pos,-1,scale,Color(1,1,1,visible))
    var knight:=66+138*push
    h.actor(0,int(t*10)%8 if push<1 else 0,knight,1,1,1.85)
    h.paint_gear(0,Vector2(knight+48,309),-.44-.4*arrive,1.6)

    h.draw_rect(Rect2(0,0,960,87),INK)
    h.draw_rect(Rect2(0,409,960,131),INK)
    h.draw_rect(Rect2(0,86,960,2),Color(tone,0.66))
    h.draw_rect(Rect2(0,409,960,2),Color(tone,0.66))
    var a: Dictionary=h.m.Trip.entry(id)
    Crest.stamp(h,id,Vector2(56,42),25,tone)
    F.center(h,480,55,792,a.name.to_upper(),29,GOLD)
    F.center(h,480,455,900,LINES[id][1 if time>1.44 else 0],24,W)
    var tag: String=a.role if id!=52 else ("ABRAHAM" if frame<=2 or frame>=18 else ("MOSES" if frame>=8 and frame<=12 else "GILDED ORBIT"))
    F.center(h,480,490,832,tag,16,tone)
    h.words(24,522,h.m.location_name().to_upper(),15,GOLD,true)
    h.words(755,522,"TAP TO SKIP   ›",15,GOLD,true)
