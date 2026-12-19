extends RefCounted
## Active motion belongs to a round. Each arena keeps a single strip of resting artwork.
const GROUND:=402.0
const STRIP_TOP:=320.0
const PARTS=preload("res://art/parts.png")
const LAYERS=preload("res://art/havoc/layers.png")
const Trip=preload("res://scripts/expedition.gd")
const DETAILS=preload("res://art/havoc/aftermath.png")
const AMBER=[Color("#ce8117"),Color("#f1bc2c"),Color("#bd7420"),Color("#fff27b")]
const COMIC_LIMIT=18
var palette:Array=[]
var intensity:=2
var ribbons:Array=[]
const MUD=[Color("#7b411b"),Color("#a9602b"),Color("#472618"),Color("#e6a05a")]
const MAX_DROPS=164
const MAX_MARKS=192
const MAX_RIBBONS=10
const MIN_SPRAY=8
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
const Captains=preload("res://scripts/captains.gd")
# Armory finishers. Each keeps its own launch, fluids and remains: [impulse, spread].
const FINISHERS:={"behead":[Vector2(58,-122),3.2],"crush":[Vector2(36,-66),12.5],
    "shock":[Vector2(96,-238),6.0],"rend":[Vector2(196,-150),7.2],"shatter":[Vector2(128,-206),8.4],
    "skewer":[Vector2(338,-112),2.6],"burn":[Vector2(104,-296),9.4]}
const BONE=[Color("#e9dfc4"),Color("#fff7e3"),Color("#a8987a"),Color("#ffffff")]
const FROST=[Color("#cfefff"),Color("#93d3fa"),Color("#5b97c7"),Color("#ffffff")]
const SCORCH=[Color("#2b1b15"),Color("#45281a"),Color("#120b09"),Color("#ff8a2a")]
const BILE=[Color("#7d9a1e"),Color("#a6c23b"),Color("#52670f"),Color("#e0ef7c")]
const GUTS=[Color("#8e2a3c"),Color("#d36d7f"),Color("#5d1526")]
const CHAR:=Color(.37,.3,.27)
const ICE:=Color(.76,.91,1.0)
const FLASH_TIME:=.24
const SLOW_TIME:=.4
const MAX_FOUNTAINS:=6
const MAX_SMOKE:=48
const MAX_FLASHES:=4
# Four boss finales: geyser, cleave, implode and a headless topple.
const FINALES:=["geyser","cleave","implode","topple"]
var fountains:Array=[]
var smoke:Array=[]
var flashes:Array=[]
var due:Array=[]
var glare:=0.0
var quake:=0.0
var slowmo:=0.0
var finale:=-1

static func is_boss(profile:int) -> bool:
    if profile>=25: return Trip.entry(profile).kind==3
    return profile in Captains.ORDER

static func finale_for(profile:int) -> int:
    return (profile*7+3)%FINALES.size()

static func noise(n:int) -> float:
    return fposmod(sin(n*12.9898)*43758.5453,1.0)

# Transient effects must finish before the floor strip takes the resting artwork.
func settled() -> bool:
    return moving==0 and drops.is_empty() and ribbons.is_empty() and fountains.is_empty() \
        and smoke.is_empty() and flashes.is_empty() and due.is_empty()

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
    # A transition may interrupt a burst. Rest the layers in one pass instead
    # of simulating up to 150 frames inside the transition.
    for part in pieces:
        if not part.rest:
            part.p.y=part.floor
            part.angle=part.target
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
    fountains=[]
    smoke=[]
    flashes=[]
    due=[]
    glare=0.0
    quake=0.0
    slowmo=0.0
    finale=-1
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
        elevation:float,rng:RandomNumberGenerator,variant:int=0,reduced:=false) -> void:
    if intensity==0 or not Trip.valid(profile) or Trip.material(profile)!="adult": return
    var simple:=intensity==1 or reduced
    var finisher:bool=FINISHERS.has(motion)
    var pattern:int=finale_for(profile) if is_boss(profile) else -1
    palette=REDS
    x=clampf(x,38,922)
    var impulse:=Vector2(155,-180)
    var spread:=4.4
    match motion:
        "low": impulse=Vector2(162,-98)
        "lift": impulse=Vector2(72,-345)
        "slam": impulse=Vector2(48,-118); spread=9.1
        "burst": impulse=Vector2(65,-275); spread=10.6
    # Armory finishers keep their own silhouette; the variant only adds a little force.
    if finisher:
        impulse=FINISHERS[motion][0]*(1.0+.05*variant)
        spread=FINISHERS[motion][1]
    elif variant==1: impulse+=Vector2(48,-52)
    elif variant==2: spread+=4.0
    elif variant==3: impulse=Vector2(230,-112) # Tumbling skid
    elif variant==4: impulse=Vector2(34,-317) # Split fountain
    elif variant==5: impulse=Vector2(105,-164) # Delayed rebound
    var busy:=moving>=16 or drops.size()>104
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
        if not finisher:
            if variant==3: vel.y+=i*9
            if variant==4: vel.x+=direction*(125 if i%2 else -125)
            if variant==5 and i in [0,2]: vel.y=48
        match motion:
            "behead":
                # The head and cap leave high and spinning; the body slumps where it stood.
                if i<2: vel=Vector2(direction*rng.randf_range(80,150),rng.randf_range(-560,-470))
                elif i==2: vel=Vector2(direction*34,40)
                elif i in [5,6]: vel=Vector2(direction*18,-26)
            "crush":
                vel=Vector2(vel.x*1.3,minf(vel.y,-30)*.45)
            "skewer":
                if i in [2,3,4]: vel.x+=direction*140
            "rend":
                if i in [3,4]: vel+=Vector2(direction*90,-120)
            "burn":
                vel.y-=60
        match pattern:
            0:
                if i<2: vel=Vector2(direction*rng.randf_range(20,60),-rng.randf_range(500,560))
            1:
                vel=Vector2((1 if i%2 else -1)*rng.randf_range(210,290),rng.randf_range(-300,-220))
            2:
                vel=delta.normalized()*rng.randf_range(330,420)+Vector2(0,-160)
            3:
                vel=Vector2(direction*90,-500) if i<2 else Vector2(direction*rng.randf_range(40,80),-30)
        var spin:=rng.randf_range(4.5,11.0)*(-1 if vel.x>0 else 1)
        if pattern==3 and i>=2: spin=direction*2.6
        var target_angle:float=rng.randf_range(-.22,.22)
        if i in [2,4,5,6,7]: target_angle+=PI*.5
        if rng.randf()>.5: target_angle+=PI
        # Held layers keep the assembled pose for the X-ray beat or a boss finale.
        var hold:=0.0
        if not reduced:
            if motion=="shock" and not simple: hold=FLASH_TIME
            if pattern==2: hold=.28
            elif pattern==3 and i>=2: hold=.7
        if reduced:
            vel=Vector2(vel.x*.32,55)
            spin=0.0
        var floor_y:float=GROUND+7-RADII[i]*size+rng.randf_range(-3.5,4)
        pieces.append({"p":Vector2(x,GROUND-elevation)+delta,"v":vel,"angle":0.0,"spin":spin,
            "slot":i,"floor":floor_y,"rest":false,"target":target_angle,"bounces":0,
            "drips":(2 if busy else 5) if not simple and i in [0,2,5,6] else 0,"next":elapsed+.045+i*.005,
            "source":Rect2(160*i,160*profile,160,160),"size":Vector2(face,1)*size})
        var part:Dictionary=pieces.back()
        part.tones=palette
        part.style=variant
        part.heavy=intensity==2
        part.simple=simple
        part.reduced=reduced
        part.hold=elapsed+hold
        part.tint=CHAR if motion in ["shock","burn"] else (ICE if motion=="shatter" else Color.WHITE)
        part.ribs=i==2 and (pattern>=0 or motion in ["burst","crush","rend","behead","skewer"])
        part.guts=i==2 and (motion=="rend" or pattern==1)
        if reduced: part.angle=target_angle
        if profile>=25:
            var index:=profile-25
            part.source=Rect2((index%4*8+i)*64,(index/4)*64,64,64)
            part.offset=[Vector2(30,16),Vector2(30,8),Vector2(30,33),Vector2(17,32),Vector2(40,34),Vector2(25,52),Vector2(35,52),Vector2(46,28)][i]
            part.p=Vector2(x,GROUND-elevation)+(part.offset-Vector2(32,60))*Vector2(face,1)*1.65*size
        part.p.x=clampf(part.p.x,18,942)
        moving+=1
    var height:float=19.0 if motion=="low" else (74.0 if motion=="behead" else 46.0)
    var origin:=Vector2(x,GROUND-elevation-height)
    # Leave room for each new impact even when landing accents filled the pool.
    if drops.size()>MAX_DROPS-MIN_SPRAY:
        drops=drops.slice(drops.size()-(MAX_DROPS-MIN_SPRAY))
    var requested:=MIN_SPRAY if simple else (14 if busy else (60 if motion=="burst" else 54))
    if not simple and motion=="burn": requested/=2
    elif not simple and motion=="shatter": requested=mini(requested,24)
    var count:=mini(MAX_DROPS-drops.size(),requested)
    var trails:=0 if simple else (1 if busy else 3+variant%3)
    # Lightning and fire cauterize and frost locks the wound; the halberd tears long arcs.
    if motion in ["shock","burn","shatter"]: trails=0
    elif motion=="rend" and trails>0: trails=mini(trails+2,MAX_RIBBONS)
    if motion=="shatter": palette=FROST
    for i in trails:
        var arc:=Vector2(impulse.x*direction,impulse.y).rotated(rng.randf_range(-.87,.87))
        if i==0: arc.x*=-1
        if ribbons.size()>=MAX_RIBBONS: ribbons.pop_front()
        ribbons.append({"p":origin,"v":arc*1.35,"points":PackedVector2Array([origin]),"life":.38,"tones":palette})
    for i in count:
        var vel:=Vector2(rng.randf_range(-222,222)+direction*impulse.x*.81,
            impulse.y*rng.randf_range(.27,1.24)+rng.randf_range(-75,95))
        if i%3==0:
            vel=Vector2(impulse.x*direction,impulse.y).rotated(rng.randf_range(-.42,.44))
            vel*=rng.randf_range(1.08,1.61)
            if motion=="burst" and i%2: vel.x*=-1
        # The lance and bolts leave a narrow exit spray in the direction of travel.
        if motion=="skewer" and i%2==0: vel=Vector2(direction*rng.randf_range(240,430),rng.randf_range(-150,-30))
        if reduced: vel*=.23
        droplet(origin+Vector2(0,rng.randf_range(-17,10)),vel,rng.randf_range(1.3,4.5),i,i%3==0)
    palette=REDS
    pool(x,GROUND+7,29*size*(1.45 if motion=="crush" or pattern>=0 else 1.0),0,direction*22.0,true)
    var body:Array=pieces.slice(pieces.size()-PIVOTS.size())
    if pattern>=0: stage_finale(x,body,direction,size,elevation,pattern,simple,reduced,rng)
    if simple: return
    match motion:
        "behead":
            fountain(body[2],1.0,.085,direction)
        "shock":
            if flashes.size()>=MAX_FLASHES: flashes.pop_front()
            flashes.append({"p":Vector2(x,GROUND-elevation),"life":FLASH_TIME,"size":size,"face":face})
            puff(origin,6,false)
        "burn":
            puff(origin,10,true)
            palette=SCORCH
            pool(x,GROUND+8,22*size,0)
            palette=REDS
        "shatter":
            shards(origin,FROST,10,direction,impulse,rng)
        "crush":
            shards(origin,BONE,8,direction,impulse,rng)
            # Dark-comedy beat: now and then the blow empties the stomach first.
            if variant%3==2: spew(body[0],direction,rng)
    if motion in ["burst","skewer"] and not busy: shards(origin,BONE,5,direction,impulse,rng)

func stage_finale(x:float,body:Array,direction:int,size:float,elevation:float,pattern:int,
        simple:bool,reduced:bool,rng:RandomNumberGenerator) -> void:
    finale=pattern
    if reduced: return
    quake=.28 if simple else .45
    if simple: return
    glare=.16
    slowmo=SLOW_TIME
    var neck:=Vector2(x,GROUND-elevation-80*size)
    match pattern:
        0:
            fountain(body[2],1.1,.05,0)
        1:
            for side in [-1,1]:
                if ribbons.size()>=MAX_RIBBONS: ribbons.pop_front()
                ribbons.append({"p":neck,"v":Vector2(side*70,-560),"points":PackedVector2Array([neck]),"life":.42,"tones":REDS})
            shards(neck,BONE,10,direction,Vector2(0,-200),rng)
        2:
            due.append({"at":elapsed+.28,"p":Vector2(x,GROUND-elevation-50*size),"count":44})
        3:
            fountain(body[2],.9,.07,direction)

func fountain(part:Dictionary,life:float,beat:float,lean:int) -> void:
    if fountains.size()>=MAX_FOUNTAINS: fountains.pop_front()
    fountains.append({"part":part,"life":life,"beat":beat,"clock":0.0,"count":0,"lean":lean*.35})

func shards(origin:Vector2,tones:Array,count:int,direction:int,impulse:Vector2,rng:RandomNumberGenerator) -> void:
    palette=tones
    for i in count:
        if drops.size()>=MAX_DROPS: break
        var vel:=Vector2(direction*impulse.x*.6+rng.randf_range(-190,190),rng.randf_range(-330,-120))
        droplet(origin+Vector2(rng.randf_range(-8,8),rng.randf_range(-12,6)),vel,rng.randf_range(1.6,2.8),i,i%2==0)
    palette=REDS

func spew(head:Dictionary,direction:int,rng:RandomNumberGenerator) -> void:
    palette=BILE
    for i in 8:
        if drops.size()>=MAX_DROPS: break
        droplet(head.p,Vector2(direction*rng.randf_range(110,210),rng.randf_range(-260,-150)),2.0+i%3*.6,i,i%2==0)
    palette=REDS

func puff(origin:Vector2,count:int,embers:bool) -> void:
    for i in count:
        if smoke.size()>=MAX_SMOKE: smoke.pop_front()
        var n:=noise(int(origin.x)*3+i+smoke.size())
        smoke.append({"p":origin+Vector2((n-.5)*34,-(i%3)*8),"v":Vector2((n-.5)*40,-38-22*n),
            "life":.9+.5*n,"max":.9+.5*n,"r":5+4*n,"ember":embers and i%2==0})

func impact(pos:Vector2,profile:int,facing:int,variant:int,rng:RandomNumberGenerator) -> void:
    if intensity<2 or not Trip.valid(profile) or Trip.material(profile)!="adult": return
    palette=REDS
    if drops.size()>96: return
    for i in 6+3*variant:
        var v:=Vector2(facing*(78+variant*45),-96).rotated(rng.randf_range(-.9,.9))
        droplet(pos,v*rng.randf_range(.6,1.32),1.5+i%3,i,i%5==0)

func droplet(pos:Vector2,vel:Vector2,radius:float,index:int,stain:bool) -> void:
    if drops.size()>=MAX_DROPS: return
    drops.append({"p":pos,"v":vel,"radius":radius,"color":palette[index%4],"tones":palette,"stain":stain})

func pool(x:float,y:float,radius:float,tone:int,drag:=0.0,primary:=false) -> void:
    var center:=Vector2(clampf(x,3,957),y)
    if splashes.size()>=MAX_MARKS:
        if primary:
            # Replace a small mark first, then the oldest if only large marks remain.
            var small:=splashes.find_custom(func(mark): return mark.r<12)
            splashes.remove_at(maxi(0,small))
        elif palette==REDS or splashes.size()>=MAX_MARKS+COMIC_LIMIT: return
    splashes.append({"p":center,"r":radius,"color":palette[tone],"tones":palette,"drag":drag,"born":elapsed})

func landing(part:Dictionary) -> void:
    var heavy:bool=part.slot in [0,2]
    var drift:float=clampf(part.v.x*.15,-38,38)
    var pos:=Vector2(part.p.x,GROUND-3)
    pool(pos.x,GROUND+6+part.slot%5,16 if heavy else 8,2,drift)
    if part.simple: return
    # First contact only. A separate, bounded allowance keeps group hits cheap.
    if part.slot==2 and intensity==2:
        for tone in [MUD,AMBER]:
            if tone==MUD and part.style not in [0,3,5]: continue
            if tone==AMBER and part.style not in [1,4,5]: continue
            for side in [-1,1]:
                if drops.size()>=MAX_DROPS+COMIC_LIMIT: break
                var vel:=Vector2(side*67+drift,-135+side*23) if tone==MUD else Vector2(side*35-drift*3,-187+side*24)
                drops.append({"p":pos-Vector2(0,7),"v":vel,"radius":4.5 if tone==MUD else 2.6,
                    "color":tone[1],"tones":tone,"stain":true})
    if drops.size()>=MAX_DROPS: return
    for j in ((5 if heavy else 2) if moving<20 else 1):
        var dx:=(-1.0 if j%2 else 1.0)*(52.0+13*j)
        var vy:=minf(195,part.v.y*.32)*(1.0-.18*(j%4))
        droplet(pos,Vector2(dx+drift*2,-vy),1.8+(j%3)*.65,j,j%3==0)

func tick(dt:float) -> void:
    glare=maxf(0.0,glare-dt)
    if settled(): return
    # A boss finale briefly slows only the remains, never the fight clock.
    if slowmo>0:
        slowmo-=dt
        dt*=.5
    elapsed+=dt
    for arc in ribbons:
        arc.life-=dt
        arc.v.y+=930*dt
        arc.p+=arc.v*dt
        arc.points.append(arc.p)
        if arc.points.size()>10: arc.points.remove_at(0)
    ribbons=ribbons.filter(func(a):return a.life>0 and a.p.y<GROUND)
    pump(dt)
    for s in smoke:
        s.life-=dt
        s.p+=s.v*dt
        s.r+=dt*(3.0 if s.ember else 13.0)
    smoke=smoke.filter(func(s):return s.life>0)
    for f in flashes: f.life-=dt
    flashes=flashes.filter(func(f):return f.life>0)
    for d in due:
        if elapsed>=d.at: ring(d)
    due=due.filter(func(d):return elapsed<d.at)
    for part in pieces:
        if part.rest or part.get("hold",0.0)>elapsed: continue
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
        if not part.reduced and part.bounces<3 and part.v.y>100:
            if part.style==5 and part.bounces==1:
                part.v*=Vector2(.42,-.66)
            elif part.style==3: part.v*=Vector2(.82,-.13)
            else: part.v*=Vector2(.56,-.28)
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
            drops[i]=drops.back()
            drops.pop_back()

# Arterial pulses from a severed neck follow the torso as it falls and lies down.
func pump(dt:float) -> void:
    for f in fountains:
        f.life-=dt
        f.clock+=dt
        var part:Dictionary=f.part
        var neck:Vector2=part.p+(JOINTS[2]*part.size).rotated(part.angle)
        var up:=Vector2.UP.rotated(part.angle+f.lean)
        var carry:Vector2=Vector2.ZERO if part.rest or part.get("hold",0.0)>elapsed else part.v*.4
        while f.clock>=f.beat:
            f.clock-=f.beat
            f.count+=1
            if drops.size()>=MAX_DROPS-MIN_SPRAY: continue
            palette=REDS
            var strength:float=(1.0 if f.count%3==1 else .7)*minf(1.0,maxf(f.life,0.0)*1.6+.35)
            for k in 2:
                var n:=noise(f.count*5+k)
                droplet(neck,up.rotated((n-.5)*.5)*(300.0+170.0*n)*strength+carry,1.6+2.2*n,f.count+k,k==0)
    fountains=fountains.filter(func(f):return f.life>0)

func ring(d:Dictionary) -> void:
    palette=REDS
    for i in d.count:
        if drops.size()>=MAX_DROPS: break
        var n:=noise(i+int(d.p.x))
        droplet(d.p,Vector2.from_angle(TAU*i/d.count)*(250.0+140.0*n)+Vector2(0,-110),1.7+2.2*n,i,i%3==0)
    glare=maxf(glare,.1)

# One cartoon X-ray pulse for the Thunder Hammer: no strobing, a single fade in and out.
static func xray(canvas:Node2D,fl:Dictionary) -> void:
    var a:float=clampf(sin(PI*(1.0-fl.life/FLASH_TIME)),0.0,1.0)
    canvas.draw_set_transform(fl.p,0,Vector2(fl.face,1)*fl.size)
    var shade:=Color(.02,.04,.08,.55*a)
    canvas.draw_circle(Vector2(0,-104),15,shade)
    canvas.draw_rect(Rect2(-18,-92,36,50),shade)
    canvas.draw_rect(Rect2(-14,-42,28,42),shade)
    for pass_index in 2:
        var width:float=6.0 if pass_index==0 else 2.4
        var c:=Color(.45,.9,1,.34*a) if pass_index==0 else Color(.93,1,1,.95*a)
        canvas.draw_line(Vector2(0,-92),Vector2(0,-44),c,width)
        canvas.draw_line(Vector2(-13,-88),Vector2(13,-88),c,width)
        canvas.draw_line(Vector2(-9,-44),Vector2(9,-44),c,width)
        for side in [-1,1]:
            canvas.draw_line(Vector2(13*side,-88),Vector2(24*side,-56),c,width)
            canvas.draw_line(Vector2(7*side,-44),Vector2(10*side,-2),c,width)
        for r in 4:
            canvas.draw_arc(Vector2(0,-86+r*8),11.0-r,PI*.12,PI*.88,8,c,width*.7)
    canvas.draw_circle(Vector2(0,-104),9.5,Color(.93,1,1,.95*a))
    for side in [-1,1]:
        canvas.draw_circle(Vector2(3.5*side,-105),2.4,Color(0,0,0,a))
    canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

static func draw_layer(canvas:Node2D,marks:Array,parts:Array,clock:float=INF) -> void:
    for mark in marks:
        # The retained image uses the final width even if the player leaves early.
        var growth:=clampf(.35+(clock-mark.born)*3.5,.35,1)
        if mark.r<12 and absf(mark.drag)<=6:
            var size:=Vector2(mark.r*2,mark.r*.55)*growth
            canvas.draw_rect(Rect2(mark.p-size*.5,size),mark.color)
            continue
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
        canvas.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    for part in parts:
        canvas.draw_set_transform(part.p,part.angle,part.size)
        var tint:Color=part.get("tint",Color.WHITE)
        if part.has("offset"):
            canvas.draw_texture_rect_region(LAYERS,Rect2(-part.offset*1.65,Vector2.ONE*105.6),part.source,tint)
        else:
            canvas.draw_texture_rect_region(PARTS,Rect2(-40,-40,80,80),part.source,tint)
        var joint:Vector2=JOINTS[part.slot]
        if joint!=Vector2.ZERO:
            canvas.draw_circle(joint,4.4,REDS[2]*tint)
            canvas.draw_circle(joint+Vector2(.5,-1),2.6,REDS[1]*tint)
            # Full effects show the cut bone in the middle of each severed joint.
            if part.heavy: canvas.draw_circle(joint+Vector2(.8,-1.2),1.3,BONE[0]*tint)
        if part.get("guts",false):
            var rope:=PackedVector2Array()
            for k in 7: rope.append(Vector2(-6+sin(k*1.3+part.style)*5,8+k*4.2))
            canvas.draw_polyline(rope,GUTS[2],5.5)
            canvas.draw_polyline(rope,GUTS[0],3.8)
            canvas.draw_polyline(rope,GUTS[1],1.4)
        if part.get("ribs",false) and part.heavy:
            for r in 3:
                canvas.draw_arc(Vector2(3,-9+r*5),6.5-r*.8,PI*.12,PI*.88,6,BONE[r%2]*tint,1.6)
        if part.slot==2:
            if part.heavy:
                canvas.draw_texture_rect_region(DETAILS,Rect2(-12,-15,24,24),Rect2(256,0,32,32))
            # Recoil on the way down and curl back in as the torso settles.
            var active:bool=not part.reduced and not part.rest and is_finite(clock)
            var frame:int=(int(clock*16)+part.style)%6 if active else part.style
            var extent:=clampf(26.0+absf(part.v.y)*.025-3*part.bounces,16,38)
            canvas.draw_texture_rect_region(DETAILS,Rect2(-14,2,28,extent),Rect2(frame*32,0,32,32))
        elif part.slot in [0,3,4,5,6] and (part.heavy or part.slot==5+part.style%2):
            var side:=1 if part.slot==0 else -1
            var tip:int=6+part.slot%2
            canvas.draw_texture_rect_region(DETAILS,Rect2(joint.x-8,joint.y-4*side,16,17*side),Rect2(tip*32,0,32,32))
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
    var crowded:=drops.size()>96
    for d in drops:
        if d.tones==MUD:
            canvas.draw_circle(d.p,5.5,MUD[2])
            canvas.draw_circle(d.p,4.3,MUD[1])
            canvas.draw_circle(d.p-Vector2(1,2),1.8,MUD[3])
            continue
        if d.tones==BONE or d.tones==FROST:
            var axis:Vector2=d.v.normalized()*d.radius*2.2
            canvas.draw_line(d.p-axis,d.p+axis,d.tones[2],d.radius*1.5)
            canvas.draw_line(d.p-axis*.7,d.p+axis*.7,d.tones[1],d.radius*.8)
            continue
        if crowded and d.radius<3.5:
            canvas.draw_rect(Rect2(d.p,Vector2(3,4)),d.color)
            continue
        var tail:Vector2=d.p-d.v.limit_length(440)*.049
        canvas.draw_line(d.p,tail,d.color,d.radius*1.2,true)
        if d.radius>=3.6:
            canvas.draw_circle(tail.lerp(d.p,-.36),d.radius*.52,d.color)
        canvas.draw_circle(d.p,d.radius,d.color)
    for s in smoke:
        var fade:float=clampf(s.life/s.max,0.0,1.0)
        if s.ember: canvas.draw_circle(s.p,1.6+fade,Color(1,.55+.3*fade,.15,fade))
        else: canvas.draw_circle(s.p,s.r,Color(.16,.14,.13,.42*fade))
    for f in flashes: xray(canvas,f)
