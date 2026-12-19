extends RefCounted
const T=preload("res://scripts/expedition.gd")
const Endless=T.Endless
const Entrances=preload("res://scripts/entrances.gd")
const StoryView=preload("res://scripts/story_view.gd")
const RAIL=[7,0,1,2,3,4,5,6]
var from_camp:=false
var ending:=false
const D=T.D
const F=preload("res://scripts/faceoff.gd")
const ITEMS=preload("res://art/havoc/gear.png")
const GOLD=Color("#ffbc67")
const TEAL=Color("#8edbd1")
const W=Color("#fff0da")
const BG=Color("#0c2028")
const EDGE=Color("#42626a")
const CARD=Color("#16343e")
const VIOLET=Color("#d49dfd")
const CHAPTER=Rect2(735,429,200,61)
const FX=Rect2(26,429,190,61)
const MOTION=Rect2(25,27,205,49)
const ARCHIVE=Rect2(502,23,211,49)
const CLOSE=Rect2(733,23,192,49)
const START=Rect2(613,446,301,63)
const PREV=Rect2(354,446,63,63)
const NEXT=Rect2(525,446,63,63)
var sheets:Dictionary={}
var last_drawn: Dictionary={}
var last_combat_frame:=-1
var previous_combat_frame:=-1
var previews:Dictionary={}
var terrain:Texture2D
var terrain_idx:=-1
var route:=1
var pick:=0
var replay:=0
const Knockdown=preload("res://scripts/knockdown.gd")
var knockdowns:Array[Knockdown]=[]
var reactions:Array=[]
var palette:=[GOLD,TEAL,Color("#ff8764"),VIOLET,Color("#aff984"),Color("#88cfff")]
var beat:=-1
var biome:=-1

func clear() -> void:
    sheets.clear()
    last_drawn.clear()
    last_combat_frame=-1
    previous_combat_frame=-1
    previews.clear()
    clear_reactions()
    terrain=null
    terrain_idx=-1
    beat=-1

func clear_reactions() -> void:
    reactions.clear()
    knockdowns.clear()

func tick(h,dt:float) -> void:
    for fall in knockdowns:
        if fall.age<Knockdown.DURATION: fall.advance(dt,h.reduced)
    for r in reactions: r.age+=dt
    reactions=reactions.filter(func(r): return r.age<r.life)
    var m=h.m
    var area:int=m.trip.map_index
    if area<0 or m.mode!=m.Mode.PLAY or h.music_muted or not h.audio_output: return
    var pulse:=int(m.stage_time*2)
    if pulse!=beat or area!=biome:
        beat=pulse
        biome=area
        var scale=[0,7,12,7,3,10,7,5,0,12,10,7,3,5,7,12]
        var base: int=[0,3,5,-2,-4,-5,-7,2,-3,4,7][area/5]
        h.bells.pitch_scale=pow(2.0,(base+scale[(pulse+area)%16])/12.0)
        h.bells.play()

# Protect the last combat draw, even if menus or skipped frames intervened.
func sheet(index:int,frame:int=Engine.get_process_frames()) -> Texture2D:
    if frame!=last_combat_frame:
        previous_combat_frame=last_combat_frame
        last_combat_frame=frame
        previews.clear()
    last_drawn[index]=frame
    if not sheets.has(index) or sheets.size()>6:
        var limit:=6 if sheets.has(index) else 5
        while sheets.size()>limit:
            var oldest:=previous_combat_frame
            var victim:=-1
            for key in sheets:
                if last_drawn[key]<oldest:
                    oldest=last_drawn[key]
                    victim=key
            if victim<0: break
            sheets.erase(victim)
            last_drawn.erase(victim)
        if not sheets.has(index):
            sheets[index]=load("res://art/havoc/cast%d.png"%index)
    return sheets[index]

# The guide can show six cards. Do not age the paused encounter while browsing.
func preview_sheet(index:int) -> Texture2D:
    if sheets.has(index): return sheets[index]
    if not previews.has(index):
        if previews.size()>=6: previews.erase(previews.keys()[0])
        previews[index]=load("res://art/havoc/cast%d.png"%index)
    return previews[index]

func actor(h,id:int,frame:int,base:Vector2,face:int,sz:float,tint:=Color.WHITE,angle:=0.0) -> void:
    var i:=id-25
    var menu:bool=h.m.mode in [h.Model.Mode.GUIDE,h.Model.Mode.ROUTES]
    var atlas:=preview_sheet(i/14) if menu else sheet(i/14)
    h.draw_set_transform(base,angle,Vector2(face,1)*sz)
    h.draw_texture_rect_region(atlas,Rect2(-53,-99,106,106),Rect2(128*(frame%20),128*(i%14),128,128),tint)
    h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func landscape(h,index:int,r:Rect2) -> void:
    if index/5!=terrain_idx:
        terrain_idx=index/5
        terrain=load("res://art/havoc/land%d.png"%terrain_idx)
    h.draw_texture_rect_region(terrain,r,Rect2(0,270*(index%5),480,270))

func relay_lights(h,area: int,t: float) -> void:
    match area:
        50:
            for i in 22:
                var light:=Vector2(47+i*41+sin(t+i)*24,209+57*cos(i*1.4+t*0.79))
                var glow:=0.56+0.38*sin(2.2*i+t*2)
                h.draw_circle(light,6,Color(GOLD,0.27*glow))
                h.draw_circle(light,2,Color(W,glow))
            for i in 8:
                var rise:=fposmod(t*0.51+0.173*i,1.0)
                var spark:=Vector2(480+sin(6*rise+i)*17,335-rise*75)
                h.draw_rect(Rect2(spark,Vector2(3,5)),Color(GOLD,1-rise))
        51:
            for i in 14:
                var p:=Vector2(148+i*51+cos(t+i)*14,266+(i*17)%43)
                h.draw_line(p,p+Vector2(16+sin(2*t+i)*10,0),Color(W,0.46),2)
        52:
            for i in 7:
                var p:=Vector2(124+110*i+sin(t+i)*39,205+cos(t*1.4+i)*38)
                var wing:=absf(sin(t*6+i))*4+1
                h.draw_circle(p-Vector2(wing,0),3,Color(W,0.84))
                h.draw_circle(p+Vector2(wing,0),3,Color(GOLD,0.84))
        53:
            var u:=fposmod(t,6.0)
            if u<1.4:
                var star:=Vector2(585-260*u,89+62*u)
                h.draw_line(star,star+Vector2(48,-11),Color(W,0.58*sin(PI*u/1.4)),2)
                h.draw_circle(star,3,Color(W,sin(PI*u/1.4)))
        54:
            for i in range(-2,3):
                var pos:=Vector2(480+i*32,162+absi(i)*8)
                h.draw_circle(pos,22+sin(t*2-i)*5,Color(GOLD,0.15+0.06*sin(t*3-i)))

func world(h) -> void:
    var m=h.m
    var trip=m.trip
    var id:int=trip.map_index
    var t:float=0.0 if h.reduced else m.stage_time
    landscape(h,id,Rect2(0,0,960,540))
    var hue:Color=palette[id%6]
    if id in [0,2,3,7,8,12,13]: hue=W
    if id in [3,4,7,11,14,15,16,18,19,35,36,38]:
        for j in 4:
            var x:=fposmod(277*j+t*(5+j),1120)-80
            h.draw_set_transform(Vector2(x,183+j*29),0,Vector2(1,.15))
            h.draw_circle(Vector2.ZERO,76,Color(W,.056))
        h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    if id in [1,5,9,26,28,29,30,31,32,33,34,35,36,37,38,39,40]:
        var origin:=Vector2(480,208)
        for j in 8:
            var p:=origin+Vector2(cos(t*.49+j*PI/4)*126,sin(t*.49+j*PI/4)*44)
            h.draw_circle(p,4+j%3,Color(hue,.7))
        if id==9: h.draw_line(Vector2(480,214),Vector2(480,214)+Vector2.UP.rotated(t*.48)*41,GOLD,3)
    if id in [10,11,14] and not h.reduced and h.effects>0:
        for j in 3:
            var a:=fposmod(t*.6+j*.37,1)
            var source:=Vector2(178+j*279,145+j%2*39)
            for k in 15:
                var v:=Vector2.RIGHT.rotated(k*TAU/15)
                h.draw_line(source+v*45*a,source+v*54*a,Color(palette[j],.75*(1-a)),3)
    if id==11: F.center(h,480,198,150,str(Time.get_date_dict_from_system().year+1),30,GOLD)
    if id in [4,7]:
        for j in 8:
            h.draw_circle(Vector2(122+102*j,238),12,Color(GOLD,.13+.12*cos(t*2-j*.8)))
    if id in [19,20,21,22,23,24,25,27,41,42,43,44]:
        for j in 4:
            var x:=118+j*241
            var shift:=sin(t*1.6+j)*9
            h.draw_colored_polygon(PackedVector2Array([Vector2(x-20,86),Vector2(x+20,86),Vector2(x+20+shift,172),Vector2(x+shift,154),Vector2(x-20+shift,172)]),Color("#852f48"))
            h.draw_arc(Vector2(x,120),9,0,TAU,6,GOLD,2)
    if id==49 and h.effects>0:
        for j in 24:
            var px: float=[216,354,482,610,748][j%5]+sin(j*4)*35
            var py:=362-fposmod(t*83+j*41,222-absf(482-px)*0.33)
            h.draw_rect(Rect2(px,py,3,12),Color(TEAL,0.59))
    if id>=Endless.RELAY and h.effects>0 and not h.reduced:
        relay_lights(h,id,t)
    for j in (18*h.effects if id<Endless.RELAY else 0):
        var x:=fposmod(j*119+t*16,960)
        var y:=fposmod(j*87+t*34,395)
        h.draw_rect(Rect2(x,395-y if id in[23,30,31,32,33,34,45,49] else y,4,3),Color(hue,0.65))
    h.draw_rect(Rect2(0,222,960,180),Color(BG,.29))
func encounter_overlays(h) -> void:
    var m=h.m
    var trip=m.trip
    var t:float=0.0 if h.reduced else m.stage_time
    if trip.dark>0: h.draw_rect(Rect2(0,0,960,400),Color(BG,.47*minf(1,trip.dark*3)))
    for p in trip.ledges():
        var y:float=402-p[2]
        h.box(Rect2(p[0],y,p[1],15),BG,EDGE)
        for j in range(0,p[1]-8,18): h.draw_line(Vector2(p[0]+j,y+12),Vector2(p[0]+j+7,y+4),EDGE,3)
        h.draw_line(Vector2(p[0],y),Vector2(p[0]+p[1],y),GOLD,3)
    if trip.slow>0: h.words(33,167,"SLOWED",14,TEAL,true)
    for z in trip.zones:
        var p:=Vector2(z.x,396)
        var f:float=clampf(z.t/z.span,0,1)
        var c:Color=TEAL if z.style=="star" else (VIOLET if z.style in ["flight","judgment"] else Color("#ff7654"))
        h.draw_rect(Rect2(p.x-z.radius,346,z.radius*2,54),Color(c,.16))
        h.draw_line(p-Vector2(z.radius,0),p+Vector2(z.radius,0),c,4)
        h.draw_line(p-Vector2(z.radius*f,7),p+Vector2(z.radius*f,-7),W,3)
        F.center(h,p.x,341,120,{"gift":"GIFT","star":"STAR +","flight":"FLIGHT","ice":"ICE","foam":"FOAM"}.get(z.style,"!"),15,c)
        if m.in_court and m.boss_profile>=Endless.CHIEFS and z.style in["lamp","sky","bloom","foam"]:
            var point:=Vector2(p.x,370)
            var mark_tone:=Color(m.Arts.ARTS[m.boss_profile][m.Arts.TONE])
            h.draw_circle(point,16,Color(BG,0.86))
            Entrances.Crest.stamp(h,m.boss_profile,point,13,mark_tone)
            h.draw_arc(point,17,-PI*0.5,TAU*maxf(0.02,1-f)-PI*0.5,32,mark_tone,2)
        if z.style=="roots":
            for side in [-1,1]:
                var root:=Vector2(z.x+side*24,396)
                var tip:=root+Vector2(side*11,-14-37*(1-f))
                h.draw_line(root,tip,Color("#92d182"),4)
                h.draw_line(tip,tip+Vector2(-side*14,-10),Color("#cbe79b"),3)
                h.draw_line(tip+Vector2(0,9),tip+Vector2(side*12,-3),Color("#92d182"),3)
        if z.style=="halo":
            h.draw_arc(Vector2(z.x,364-142*f),24,0,TAU,22,GOLD,4)
        if z.style=="gift":
            h.box(Rect2(z.x-17,310-65*f,34,28),Color("#b73e37"),GOLD)
            h.draw_line(Vector2(z.x,310-65*f),Vector2(z.x,338-65*f),GOLD,5)
    if trip.clock>=0 or trip.departure>0:
        var done:bool=trip.departure>0
        var c:Color=VIOLET if trip.seal>=3 else GOLD
        var u:float=1-trip.departure/1.52 if done else 0
        var pos:=Vector2(trip.puzzle_x,268-190*u)
        actor(h,T.CHERUB,16+int(t*8)%4 if trip.seal>=3 else int(t*8)%8,pos,-1,1.18,Color(W,1-u))
        if done:
            for j in 18: h.draw_circle(pos+Vector2.UP.rotated(j*2.4)*u*145,4,Color(GOLD,1-u))
            return
        for feather in trip.feathers:
            var q:=Vector2(feather.x,402-feather.y)
            h.draw_line(q-Vector2(5,-8),q+Vector2(5,-8),W,6)
            h.draw_line(q,q+Vector2(7,0),GOLD,2)
        var goal:=Vector2(trip.seals[trip.seal],375)
        h.draw_arc(goal,23,0,TAU,24,c,4)
        h.draw_line(goal,goal+Vector2.UP.rotated(t*2)*18,c,3)
        h.box(Rect2(245,93,470,58),BG,c)
        F.center(h,480,117,455,"MIDNIGHT   %02ds     /     SEALS   %d OF 6"%[ceili(trip.clock),trip.seal],19,c)
        F.center(h,480,139,455,"Reach all six seals. Feathers add time.",15,W)

func intro(h) -> void:
    var m=h.m
    if m.trip.arrival>0 and m.trip.route==T.Story.ROUTE:
        StoryView.arrival(h)
        return
    var id:int=m.boss_profile
    var keep:bool=m.trip.arrival>0
    var time:float=3.2-m.trip.arrival if keep else 3.9-m.intro_left
    if not keep and Entrances.LINES.has(id):
        Entrances.draw(h,self,id,time)
        return
    var u:=1.0 if h.reduced else smoothstep(0,1.65,time)
    landscape(h,m.trip.map_index,Rect2(-50+50*u,0,1010,540))
    h.draw_rect(Rect2(0,0,960,540),Color(BG,.42))
    h.draw_rect(Rect2(0,0,960,88),BG)
    h.draw_rect(Rect2(0,409,960,131),BG)
    h.actor(0,int(time*10)%8,74+140*u,1,1,1.85)
    h.paint_gear(0,Vector2(122+140*u,309),-.62,1.6)
    if keep:
        F.center(h,480,57,860,"THE SLAYER’S KEEP     /     "+D.LEVELS[m.trip.map_index].wing.to_upper(),27,GOLD)
        F.center(h,480,453,900,"I left this place empty. Who opened the gates?",26,W)
    else:
        var a:=T.entry(id)
        var px:=980-332*u
        var py:=397.0
        if id==T.CHERUB:
            py=306*u
            for j in 8:h.draw_circle(Vector2(px-94+j*27,py+10*sin(j)),30,Color(GOLD,.22))
        if a.move=="santa":
            var sled:=px+160*smoothstep(1.12,2.05,time)
            h.box(Rect2(sled-98,327,192,48),Color("#8a273a"),GOLD)
            h.draw_line(Vector2(sled-120,382),Vector2(sled+108,382),GOLD,6)
            py-=51*(1-smoothstep(1.08,1.75,time))
        var frame:=int(time*9)%8 if time<1.5 else 8+mini(7,int((time-1.5)*7))
        actor(h,id,frame,Vector2(px,py),-1,2.44)
        F.center(h,480,56,925,("SCRIBE   /   " if id==Endless.SCRIBE else "")+a.name.to_upper(),29,GOLD)
        if m.in_court: h.words(25,520,m.location_name().to_upper(),16,GOLD,true)
        F.center(h,480,448,898,a.role,25,W)
        if id==66 or (time>=1.25 and time<2.55):
            F.center(h,480,482,898,"Run to the six seals before midnight" if id==66 else a.weapon,18,TEAL)
    h.words(755,520,"TAP TO SKIP   ›",16,GOLD,true)

func gear(h,slot:int,anchor:Vector2,angle:float,zoom:float,face:int,frame:int) -> void:
    var row:=0 if slot==6 else slot-19
    h.draw_set_transform(anchor,angle*face,Vector2(face,1)*zoom)
    h.draw_texture_rect_region(ITEMS,Rect2(-16,-34,144,88),Rect2((frame%6)*72,44*row,72,44))
    h.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func special(h,slot:int,hand:Vector2,face:int,zoom:float,t:float,active:bool,preview:=false) -> void:
    var m=h.m
    var motor:=slot in [6,20]
    var arc:=sin(t*PI) if active else 0.0
    var spin:float=h.local_time if not h.reduced else 0.0
    var lift:float=0 if preview or active else maxf(0,m.switch_time)/.28
    var speed:float=1 if active else (0 if preview else m.motor/.26)
    var frame:=1+int(spin*32)%5 if speed>0 else 0
    var angle:=0.0
    if motor:
        if slot==6:
            hand+=Vector2(face*(arc*7-6),-lift*13+sin(spin*83)*speed)*zoom
            angle=-.2*lift
        else:
            angle=-.35+arc*.56-.4*lift
            hand.y+=speed*sin(spin*65)*2
        if h.effects>0 and speed>0:
            for i in 6:
                var start:=hand+Vector2(face*(40+i*9),43 if slot==6 else 17*sin(i+spin*8))*zoom
                h.draw_line(start,start+Vector2(9*face,-4),GOLD,2)
    else:
        var style:int=slot-21
        var ready: float=[-.78,-.56,-.19,-.49,-.89,-.31,0,-.12,-.46,-.31,-.84,-.61,-.86,-.49,-.12,-1.24][style]
        var sweep: float=[1.38,1.62,-.46,0.68,0.81,0.56,2.1,0.27,0.67,1.11,1.35,0.96,1.52,0.57,0.21,1.74][style]
        angle=ready+arc*sweep-1.1*lift
        hand.x+=face*arc*(6+style%4*5)*zoom
        if active:
            frame=int(t*6)%6
            var c:Color=palette[style%6]
            if slot in[24,26,30,31,33]:
                for j in range(1,4):
                    var v:=Vector2(cos(t*TAU+j*2.1),sin(t*TAU+j*2.1))
                    h.draw_circle(hand+v*arc*77*zoom,5,c)
            if h.effects>0: h.draw_arc(hand,65*zoom,angle-.65 if face==1 else PI-angle,angle if face==1 else PI-angle+.65,15,c,3)
    gear(h,slot,hand,angle,zoom,face,frame)
    if motor:
        var helper:=hand+Vector2(17*face,-3).rotated(angle*face)*zoom
        h.draw_line(hand-Vector2(12*face,7)*zoom,helper,Color("#172334"),7*zoom)
        h.draw_circle(helper,6*zoom,BG)
        h.draw_line(helper-Vector2(3,3),helper+Vector2(3,-3),GOLD,2)

func enemy_gear(h,e) -> void:
    if e.gear<0: return
    var p:=Vector2(e.x,350-e.h)
    var active:bool=e.state=="tell" and e.gear_turn
    var angle:float=-.45 if active else -.94
    if e.state=="recover" and not e.gear_turn: angle=.16
    h.paint_gear(e.gear,p+Vector2(16*e.face,6),angle,.61,e.face)
    if e.haste>0: h.draw_arc(p,36,0,TAU,20,TEAL,2)

func tracer(h,shot:Dictionary,p:Vector2) -> void:
    var tail:=Vector2(-signf(shot.v),0)
    match shot.style:
        "pebble":
            h.draw_circle(p,7,BG)
            h.draw_circle(p,5,GOLD)
            h.draw_circle(p+Vector2(1,-2),2,W)
        "cross","bow":
            var tone:=GOLD if shot.kind==1 else TEAL
            h.draw_line(p+tail*32,p,tone,4)
            for side in [-1,1]:
                h.draw_line(p,p+tail*9+Vector2(0,side*5),W,2)
                h.draw_line(p+tail*21,p+tail*28+Vector2(0,side*5),tone,3)
        "sparkline":
            h.draw_line(p+tail*56,p,VIOLET,7)
            h.draw_line(p+tail*35,p,W,3)
        "thunder":
            h.draw_line(p+tail*16,p,Color("#ff7548"),5)
            h.draw_circle(p,4,W)

func react(h,e:Array,variant:int,audible:=true) -> void:
    var id:int=e[4]
    if h.effects==0 or not T.valid(id): return
    var px:float=e[1]
    var sz:float=h.Model.SCALE[id] if id<25 else T.size(id)
    if id==52:
        reactions.append({"id":id,"x":px,"face":e[5],"age":0.0,"life":1.16})
        if audible: h.cue("chime")
        return
    if T.intact(id):
        var fall:=Knockdown.new(e,sz,h.reduced)
        # Retain settled poses for the encounter. Replace the older one if
        # successive groups land in the same spot instead of stacking forever.
        for old in knockdowns:
            if old.age>=Knockdown.SETTLE_TIME and absf(old.landing.x-fall.landing.x)<64:
                knockdowns.erase(old)
                break
        if knockdowns.size()>=16: knockdowns.pop_front()
        knockdowns.append(fall)
        if audible: h.cue("smash")
        return
    if h.effects==1:
        reactions.append({"id":id,"x":px,"face":e[5],"dir":e[6],"age":0.0,"life":1.26,"style":variant%3})
    h.knockout.burst(px,id,e[5],sz,e[6],e[7],e[8],h.rng,variant)
    if audible: h.cue("splat" if h.effects==2 else "smash")

func paint_reactions(h) -> void:
    for fall in knockdowns: fall.paint(h)
    for r in reactions:
        var u:float=r.age/r.life
        var id:int=r.id
        var fade:=Color(1,1,1,1-smoothstep(.4,1,u))
        var p:=Vector2(r.x,402)
        var frame:=int(r.age*10)%8
        var angle:=0.0
        if id==52:
            if not h.reduced: p.y-=135*u
            h.draw_arc(p-Vector2(0,76),64+58*u,0,TAU,44,Color(GOLD,fade.a),4)
            actor(h,id,0 if h.reduced else int(u*40),p,r.face,T.size(id)*(1-u*0.65),fade)
            continue
        if not h.reduced:
            p.x+=r.dir*u*(115 if r.style==0 else 31)
            if r.style==1: angle=r.dir*u*1.45
            if r.style==2: frame=13
        if id>=25: actor(h,id,frame,p,r.face,T.size(id),fade,angle)
        else: h.patrol_actor(id,frame,p,r.face,h.Model.SCALE[id],0,fade,angle)


func open(h,r:int=-1,standalone:=false,finished:=false) -> void:
    from_camp=standalone or finished
    h.release_inputs()
    h.m.mode=h.Model.Mode.ROUTES
    choose(h,h.m.trip.route if r<0 else r)
    ending=finished and route==T.Story.ROUTE
    h.sync_music(0)

func choose(h,r:int) -> void:
    ending=false
    route=posmod(r,T.ROUTES.size())
    pick=h.m.trip.offset if route==0 and h.m.trip.route==0 and not from_camp else 0
    replay=0
    var options:=T.maps(route)
    var saved:String=h.inventory.last_maps.get(str(route),"")
    for i in options.size():
        if D.LEVELS[options[i]].id==saved: pick=i
    if route!=0: replay=clampi(int(h.inventory.records.get(str(route),0)),0,T.length(route)-1)

func row(i:int) -> Rect2:
    return Rect2(28,94+RAIL.find(i)*54,278,48)

func change(h,dir:int) -> void:
    if route==T.Story.ROUTE:
        replay=posmod(replay+dir,T.Story.COUNT)
        ending=false
    elif route==0:
        pick=posmod(pick+dir,Endless.ORDER.size())
    elif route in[5,6]:
        replay=posmod(replay+dir,T.length(route))
    elif route>0: pick=posmod(pick+dir,T.maps(route).size())
    h.cue("dash")

func start(h) -> void:
    if route in [1,2,3,4]:
        h.inventory.last_maps[str(route)]=D.LEVELS[T.maps(route)[pick]].id
    h.reset_watch(route,replay,pick)
    h.save_settings()

func tap(h,p:Vector2) -> void:
    if CLOSE.has_point(p):
        if from_camp:
            h.return_to_camp()
            return
        h.m.mode=h.Model.Mode.PAUSE
        h.overlay_choice=0
    elif ARCHIVE.has_point(p): h.guide.open(h)
    elif START.has_point(p): start(h)
    elif PREV.has_point(p): change(h,-1)
    elif NEXT.has_point(p): change(h,1)
    elif route==0 and Rect2(345,97,570,235).has_point(p):
        change(h,1)
    elif route in [1,2,3,4] and Rect2(347,357,570,69).has_point(p):
        replay=posmod(replay+1,T.length(route))
    else:
        for i in RAIL:
            if row(i).has_point(p):
                choose(h,i)
                return
        if route==T.Story.ROUTE: StoryView.tap(h,p)

func key(h,k:int) -> void:
    match k:
        KEY_ESCAPE,KEY_P,KEY_BACKSPACE: tap(h,CLOSE.get_center())
        KEY_G,KEY_TAB: h.guide.open(h)
        KEY_UP,KEY_DOWN: choose(h,RAIL[posmod(RAIL.find(route)+(1 if k==KEY_DOWN else -1),RAIL.size())])
        KEY_LEFT,KEY_Q: change(h,-1)
        KEY_RIGHT,KEY_E: change(h,1)
        KEY_ENTER,KEY_SPACE: start(h)
        KEY_R: tap(h,Vector2(512,387))

func menu(h) -> void:
    h.draw_rect(Rect2(0,0,960,540),BG)
    if route==T.Story.ROUTE:
        StoryView.chip(h,Vector2(62,49),0.98,-.08)
        h.words(111,59,T.Story.TITLE,32,W,true)
    else: h.words(29,56,"Choose a campaign",32,W,true)
    h.button(ARCHIVE,"Field guide")
    h.button(CLOSE,"‹   Camp" if from_camp else "‹   Back")
    for i in RAIL: h.button(row(i),T.ROUTES[i],i==route)
    if route==T.Story.ROUTE:
        StoryView.route(h,replay,clampi(int(h.inventory.records.get(str(route),0)),0,T.Story.COUNT),ending)
        return
    var options:=T.maps(route)
    var idx:=T.location(route,replay,pick)
    var ground:int=Endless.arena(pick) if route==0 else replay%9
    var clip:=Rect2(345,97,570,235)
    if idx>=0: landscape(h,idx,clip)
    else:
        h.draw_texture_rect(h.GROUNDS[ground],clip,false)
    h.draw_rect(Rect2(345,258,570,74),Color("#0c2028ed"))
    var title: String=D.LEVELS[idx].name if idx>=0 else h.Model.NAMES[ground]
    if route==0: title=Endless.title(pick,h.Model.NAMES)
    h.words(362,287,title,22,W,true)
    h.words(362,315,T.ROUTES[route].to_upper()+"    /    "+("ALL MAPS    /    UNLIMITED ROUNDS" if route==0 else "ROUND %02d OF 30"%(replay+1)),15,TEAL,true)
    var note:="New run   ·   Keeps your coins and equipment"
    if route==0:
        var opponent:=Endless.boss(pick)
        note="Choose any starting map   ·   %d maps in rotation"%Endless.ORDER.size()
        if opponent>=0: note="First encounter   ·   "+Endless.boss_name(opponent)
    elif route==5: note=D.LEVELS[idx].wing+"   /   Cleared %d of 30"%int(h.inventory.records.get("5",0))
    elif route==6:
        note="River patrols   ·   Mic-o-ayye relay   ·   Blackthorn officers"
        if replay in T.RELAY_ROUNDS: note="Mic-o-ayye   /   "+Endless.boss_name(Endless.CHIEFS+T.RELAY_ROUNDS.find(replay))
        if replay in T.RIVER_ROUNDS: note="River patrol   /   "+Endless.boss_name(Endless.MASTERS+T.RIVER_ROUNDS.find(replay))
    elif route>0: note="Tap to change round   ·   %02d    /    Bosses 6, 12, 21, 30"%(replay+1)
    h.box(Rect2(345,350,570,64),CARD,EDGE)
    F.center(h,630,389,557,note,18,TEAL)
    h.button(PREV,"‹")
    h.button(NEXT,"›")
    var count:=Endless.ORDER.size() if route==0 else options.size()
    F.center(h,471,484,101,("%02d / %02d"%[pick+1,count] if route<=4 else "R %02d"%(replay+1)),17,W)
    var action:="Start new run" if replay==0 else "Start round %d"%(replay+1)
    if route==0: action="Begin watch"
    h.button(START,action)
