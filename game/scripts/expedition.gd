extends RefCounted
## Optional chapters. Simulation owns all timers, the renderer only reads them.
const D=preload("res://scripts/havoc_data.gd")
const Endless=preload("res://scripts/endless.gd")
const Story=preload("res://scripts/story.gd")
const ROUTES=["Endless watch","Christmas","Hanukkah","New Year","Holiday Mix","Slayer’s Keep","Blackthorn patrol","Main campaign"]
const MILESTONES=[6,12,21,30]
const RIVER_ROUNDS=[4,10,16,22,28]
const RELAY_ROUNDS=[6,12,18,24,27]
const CHERUB=66
const FIRST=Endless.FIRST_HOLIDAY
const KEEP=Endless.FIRST_KEEP
const SCOUTS=Endless.FIRST_BLACKTHORN
var route:=0
var offset:=0
var map_index:=-1
var lineup:Array=[]
var zones:Array=[]
var feathers:Array=[]
var seals:Array=[]
var slow:=0.0
var dark:=0.0
var clock:=-1.0
var seal:=0
var departure:=0.0
var arrival:=0.0
var elapsed:=0.0
var raid_done:=false
var puzzle_x:=480.0
var dropped:=0
var atlas_keys:=0

static func entry(id:int) -> Dictionary:
    return D.ACTORS[id-FIRST]

static func valid(id:int) -> bool:
    return id>=0 and id<FIRST+D.ACTORS.size() and id!=CHERUB

static func material(id:int) -> String:
    if id<FIRST: return "adult" if id in [15,16,17,18,19] else "scout"
    return entry(id).material

static func intact(id: int) -> bool:
    return valid(id) and material(id) in ["relic","scout"]

static func ranged(id:int) -> bool:
    return id>=Endless.FIRST_RANGER and id<Endless.VESPER

static func length(r:int) -> int:
    return Story.COUNT if r==Story.ROUTE else 30

static func size(id:int) -> float:
    if id==52: return 1.68
    if id>=Endless.CHIEFS: return[1.18,1.34,1.49,1.35,1.54][id-Endless.CHIEFS]
    if id>=Endless.FESTIVE: return 0.84 if id%2==0 else 1.01
    if id>=Endless.CREWS and id<Endless.MASTERS:
        return[0.84,1.01,1.0,1.24,1.04][(id-Endless.CREWS)/6]
    if ranged(id): return [.84,1.0,1.15][(id-Endless.FIRST_RANGER)/5]
    if id in range(133,137): return .83
    if entry(id).kind==3: return 1.45
    if id>=141: return 1.13
    return 1.02 if entry(id).kind==1 else .97

static func maps(r:int) -> Array:
    if r==4: return range(15)
    if r==5: return range(15,45)
    if r in [1,2,3]: return range((r-1)*4,r*4)
    return []

static func location(r:int,number:int,start:int) -> int:
    if r==6 and number in RELAY_ROUNDS: return Endless.RELAY+RELAY_ROUNDS.find(number)
    if r==6 and number in RIVER_ROUNDS: return Endless.RIVER+RIVER_ROUNDS.find(number)
    if r==Story.ROUTE: return Story.map_index(number)
    if r==0: return Endless.expansion(Endless.position(number,start))
    var list:=maps(r)
    if list.is_empty(): return -1
    if r==5: return 15+number%30
    return list[posmod(start+number*(7 if r==4 else 1),list.size())]

func title(number:int) -> String:
    return D.LEVELS[location(route,number,offset)].name

func ledges() -> Array:
    return [] if map_index<0 else D.LEVELS[map_index].ledges

func reset(m) -> void:
    zones.clear()
    feathers.clear()
    seals.clear()
    slow=0
    dark=0
    clock=-1
    departure=0
    elapsed=0
    seal=0
    dropped=0
    atlas_keys=0
    raid_done=false
    var n:int=m.stage
    map_index=location(route,n,offset)
    # River and relay rounds use expansion maps, so their marks must not land on a classic arena strip.
    if route==6 and map_index>=0: m.arena=Endless.CLASSIC_COUNT+map_index
    arrival=3.2 if route==5 and n%5==0 else 0.0
    if route==Story.ROUTE:
        arrival=4.4 if n in Story.STARTS else 3.4
        Story.prepare(m)
        return
    if route==0:
        Endless.prepare(m)
        return
    m.boss_profile=-1
    lineup.clear()
    var count:=6+mini(8,n/3)
    if route==5:
        var first:=KEEP+n*2
        lineup=[first,first+1,15+n%2]
        for i in count-3:
            lineup.append(first-(i*3+n)%(mini(9,n*2)+1) if i%4 else first+1)
        if n>=5: lineup[3]=KEEP+(n*7)%(n/5*10)
        if n%5==4: m.boss_profile=Endless.FIRST_WING_BOSS+n/5
    elif route==6:
        for i in count+2: lineup.append(SCOUTS+(i*5+n*3)%16)
        lineup.append(Endless.FIRST_OFFICER+n%(Endless.SCRIBE-Endless.FIRST_OFFICER))
        lineup.insert(2,Endless.FIRST_RANGER+n%15)
        lineup.insert(7,Endless.FIRST_RANGER+(n+7)%15)
        if n in RELAY_ROUNDS:
            m.boss_profile=Endless.CHIEFS+RELAY_ROUNDS.find(n)
            lineup=Endless.trail_crew(map_index)+lineup.slice(0,5)
        elif n in RIVER_ROUNDS:
            m.boss_profile=Endless.MASTERS+RIVER_ROUNDS.find(n)
            lineup=Endless.crew(map_index)+lineup.slice(0,5)
        else:
            lineup.insert(1,Endless.CREWS+n)
            lineup.insert(5,Endless.CREWS+(n+13)%30)
        if n in [9,19,29]: m.boss_profile=[20,21,Endless.SCRIBE][n/10]
    else:
        for i in count:
            var season:int=(n+i)%3 if route==4 else route-1
            lineup.append(FIRST+season*14+(i*3+n*7)%10)
        var slot:=MILESTONES.find(n+1)
        if slot>=0:
            var season:int=[0,1,2,2][slot] if route==4 else route-1
            m.boss_profile=FIRST+14*season+10+slot
    if route in[1,2,3,4,5]:


        var pair:=Endless.local_pair(map_index,0)
        if route<=4:
            var group: int=n%3 if route==4 else route-1
            var variant: int=(n/3 if route==4 else n)%3
            var lead:=Endless.FESTIVE+6*group+variant*2
            pair=[lead,lead+1]
        lineup=pair+lineup
    if m.boss_profile>=0: lineup.append(m.boss_profile)
    m.wave=[]
    for id in lineup:
        m.wave.append(3 if id==m.boss_profile else (id-15 if id<FIRST else entry(id).kind))

func start_clock(m) -> void:
    clock=32
    puzzle_x=480
    seal=0
    seals=[160,776,305,850,110,565]
    m.x=480
    m.emit_cue("chime",480)

func clock_tick(m,dt:float) -> void:
    if clock<0: return
    clock-=dt
    puzzle_x=480+330*sin((32-clock)*1.25)
    if clock<=0:
        m.mode=m.Mode.LOST
        m.emit_cue("fall",m.x)
        return
    if elapsed>=dropped*2.15:
        dropped+=1
        feathers.append(Vector2(110+(dropped*277)%740,45+35*(dropped%2)))
        if dropped%2:
            mark(m.x,54,1.16,"judgment")
        else:
            mark(m.x,105,1.0,"flight")
        m.emit_cue("warning",m.x)
    for i in range(feathers.size()-1,-1,-1):
        if absf(feathers[i].x-m.x)<35 and absf(feathers[i].y-m.height-40)<54:
            clock+=1.5
            feathers.remove_at(i)
            m.emit_cue("chime",m.x)
    if absf(m.x-seals[seal])<34 and m.height<27:
        seal+=1
        m.emit_cue("chime",m.x)
        if seal==3:
            # The second half of the timed interlude sends a sweep of falling halos.
            for i in 5: mark(840-175*i,46,1.4+i*.35,"halo")
        if seal==seals.size():
            clock=-1
            raid_done=true
            departure=1.52
            zones.clear()
            m.bag.coins+=100
            m.round_coins+=100
            m.earned+=100
            m.score+=400
            m.emit_cue("resolved",m.x)

func mark(px:float,radius:float,delay:float,style:String) -> void:
    if zones.size()<20:
        zones.append({"x":clampf(px,40,920),"radius":radius,"t":delay,"span":delay,"style":style})

func tick(m,dt:float) -> void:
    elapsed+=dt
    slow=maxf(0,slow-dt)
    dark=maxf(0,dark-dt)
    clock_tick(m,dt)
    if m.mode!=m.Mode.PLAY: return
    for z in zones:
        z.t-=dt
        if z.style=="star" and absf(z.x-m.x)<z.radius:
            atlas_keys+=1
            z.t=-1
            m.emit_cue("chime",z.x)
        if z.t>0: continue
        if absf(z.x-m.x)<z.radius and m.height<43 and m.dash<=0:
            if z.style in ["ice","foam"]: slow=1.3
            elif z.style in ["flight","judgment","halo"]: clock=maxf(.01,clock-2.5)
            elif z.style!="star": m.damage(2 if m.in_court else 1,z.x)
        if z.style!="star": m.emit_cue("pulse",z.x,5)
    zones=zones.filter(func(z):return z.t>0)

static func phase(e:Dictionary) -> int:
    return 2 if e.hp*3<=e.max_hp else (1 if e.hp*3<=e.max_hp*2 else 0)

static func hint(e:Dictionary) -> String:
    var move:String=entry(e.profile).move
    if move in ["pair","fan","echo","ray","cone","glint","ricochet","spark","beam","eight","gust","spiral","dark","flash"]: return "DUCK"
    if ranged(e.profile): return "JUMP" if move in ["pebble","cross"] else "DUCK"
    if move=="vesper": return ["MOVE","JUMP","DUCK"][e.beat%3]
    if move=="ledger": return "DUCK" if e.beat%2 else "MOVE"
    if move=="turn": return "DUCK" if e.beat%2==0 else "JUMP"
    if move in ["scatter","sky","timer","mark","bloom","rain","midnight","constellation","lock","frost","toast","forge"]: return "MOVE"
    return "JUMP / DASH"

func volley(m,e,n:int,delay:=.17) -> void:
    for i in n:
        m.launch(e.x,62+i%3*6,(205+e.profile%7*13-i*8)*e.face,0,delay*i)

func wave(m,e,n:int,speed:=190.0) -> void:
    for side in [-1,1]:
        for i in n: m.launch(e.x,9,speed*side,1,i*.34)

func summon(m,e,profile:int) -> void:
    if m.enemies.size()>=5 or e.beat%3!=0: return
    var ally=m.spawn(entry(profile).kind,-e.face,profile)
    ally.minion=true
    ally.hp=2
    ally.max_hp=2

# The five silhouettes correspond to five arcade paths. Every follow-up
# stays in the announced lane, including the delayed Eagle volleys.
func patrol_volley(m,e,style:String) -> void:
    var rank:int=(e.profile-Endless.FIRST_RANGER)/5
    var count:int={"pebble":1,"bow":1,"cross":2,"sparkline":1,"thunder":3}[style]
    if rank==2: count+=1
    var low:=style in ["pebble","cross"]
    for i in count:
        var speed:float={"pebble":212,"bow":240,"cross":276,"sparkline":395,"thunder":246}[style]+rank*19
        var wait:=i*.23
        var distance:=13 if low else 64
        if style=="thunder":
            distance=57+i*6
            speed+=i*24
            wait=i*.04
        m.launch(e.x,distance,e.face*speed,1 if low else 0,wait)
        m.shots.back().style=style

func release(m,e) -> void:
    var a:=entry(e.profile)
    var p:=phase(e) if e.kind==3 else 0
    var dist:float=absf(m.x-e.x)
    var alternate:bool=e.beat%2==1
    e.h=0
    match a.move:
        "pebble","bow","cross","sparkline","thunder":
            patrol_volley(m,e,a.move)
        "tag":
            if alternate:
                mark(m.x,51,0.82,"lamp")
                e.x=clampf(e.x-e.face*82,54,906)
                wave(m,e,1+p,184)
            else: volley(m,e,2+p,0.25)
        "wake":
            wave(m,e,1+p,204)
            if alternate: mark(m.x+e.face*93,75,1.1,"foam")
            else: e.x=clampf(e.x+e.face*134,42,918)
        "sprout":
            for j in 2+p:
                var lane:=clampf(m.x,207,753)+(j*2-1-p)*61
                mark(lane,48,0.8+0.21*j,"bloom")
            if alternate: volley(m,e,1+p)
        "north":
            if alternate: wave(m,e,2+p,193)
            else:
                e.decoy=1.36
                volley(m,e,2+p,0.23)
                mark(960-e.x,68,1.21,"sky")
        "relay":
            match e.beat%3:
                0:
                    e.ward=1
                    wave(m,e,1+p,205)
                1:
                    for i in 3+p: mark(90+i*186,51,1.24+0.17*i,"lamp")
                2:
                    volley(m,e,3+p,0.21)
                    mark(m.x,68,1.16,"roots")
        "piper":
            if alternate: wave(m,e,1+p,204)
            else: volley(m,e,3+p,0.26)
            if p and not alternate: mark(m.x,56,1.1,"toll")
        "beacon":
            mark(m.x,62,0.89,"bolt")
            e.x=clampf(960-e.x,90,870)
            e.face=1 if m.x>e.x else -1
            if alternate: wave(m,e,1+p,194)
            else: volley(m,e,2+p,0.21)
        "eddy":
            for side in[-1,1]: mark(m.x+side*134,56,1.0,"tide")
            if alternate: e.ward=1
            wave(m,e,1+p,208)
        "breaker":
            if alternate:
                e.x=clampf(m.x+e.face*109,60,900)
                e.face=1 if m.x>e.x else -1
                volley(m,e,2+p)
            else:
                mark(m.x,83,1.05,"foam")
                wave(m,e,2,187+26*p)
        "weir":
            for j in 4+p:
                var flank:=1 if alternate else -1
                mark(480+flank*(j*142-342),54,0.68+j*0.29,"tide")
            if alternate: volley(m,e,2+p,0.24)
            elif p: wave(m,e,p,184)
        "vesper":
            m.emit_cue("chime",e.x)
            match e.beat%3:
                0:
                    for i in 2+p:
                        var side:int=1 if i%2 else -1
                        mark(m.x+side*((i+1)/2)*147,51,1.15+i*0.18,"roots")
                1: wave(m,e,1+p,186+p*24)
                2: volley(m,e,3+p,.22)
        "ledger":
            if alternate:
                volley(m,e,2+p,.19)
            else:
                # Ink marks resolve in writing order, leaving a gap between lines.
                var start:float=clampf(m.x,160,800)
                for j in range(-1,2):
                    mark(start+145*j,49,1.05+.19*j*e.face,"ink")
                if p>0: summon(m,e,153)
                if p==2: e.ward=1
        "ricochet":
            volley(m,e,1)
            m.shots.back().bounce=2
        "pair","echo","fan","cone","ray","spark","gust","glint","beam","spiral","flash":
            volley(m,e,{"pair":2,"echo":2,"ray":1,"beam":1,"glint":1,"spark":2,"spiral":4}.get(a.move,3),.12+e.profile%5*.04)
            if a.move=="flash":
                for ally in m.enemies: ally.haste=2.2
        "arc","cork":
            m.launch(e.x,72,150*e.face,0)
            m.shots.back().arc=true
            mark(m.x,56,.96,"foam" if a.move=="cork" else "fire")
        "rally":
            for ally in m.enemies: ally.haste=3.0
            if e.profile==61 and e.beat==0: summon(m,e,53)
            wave(m,e,1,147)
        "magnet":
            if m.height<36 and m.dash<=0: m.x=move_toward(m.x,e.x,57)
            wave(m,e,1)
        "blink","fold","ghost","mirror":
            mark(e.x,50,.7,"echo")
            e.x=clampf(m.x+e.face*(110 if a.move=="fold" else 85),50,910)
            e.face*=-1
            if a.move=="mirror": volley(m,e,2)
            else: wave(m,e,1)
        "mark","timer","bloom","rain","scatter","sky","lock","constellation":
            for i in 1+e.profile%3:
                mark(m.x+((i+1)/2)*135*(1 if i%2 else -1),42+e.profile%11,.76+.17*i,a.move)
        "barrier","guard","brace","parry":
            e.ward=1
            wave(m,e,1,160+e.profile%6*14)
        "slow","still","chain","field","orbit","eclipse","ring","puff","drift":
            if a.move in ["still","eclipse"]: dark=1.85
            if a.move in ["slow","chain","still"] and dist<205 and m.height<40: slow=1.1
            if a.move=="drift": e.x=clampf(e.x-e.face*83,70,890)
            wave(m,e,1+p,162+e.profile%7*13)
        "frost","midnight","toast","forge":
            for i in range(-1,2+p):
                mark(m.x+133*i,47,.97+abs(i)*.21,"foam" if a.move=="toast" and i==1 else a.move)
            if a.move=="forge" and p: wave(m,e,1)
            if a.move=="toast": e.decoy=1.45
            if a.move=="midnight": m.emit_cue("chime",e.x)
        "santa","throne":
            wave(m,e,1+p,170+35*p)
            if p>0 or a.move=="throne":
                summon(m,e,33 if a.move=="santa" else 83)
                mark(m.x,57,1.18,"gift" if a.move=="santa" else "chair")
        "eight","dark","turn":
            if a.move=="dark":
                dark=1.8
                summon(m,e,48)
            if a.move=="turn" and alternate: wave(m,e,1+p,235)
            else: volley(m,e,8 if a.move=="eight" else 2+p,.24)
            if a.move=="turn" and p==2:
                for i in 6:
                    if i!=e.beat%6: mark(80+160*i,62,1.3,"ring")
        "gate","eclipseboss","crown","atlas":
            if a.move=="atlas":
                if atlas_keys:
                    e.stun=1.5
                    atlas_keys=0
                mark(210 if alternate else 750,42,3.3,"star")
            if a.move=="gate" and alternate: e.ward=1
            if a.move=="crown": e.decoy=2.1
            if a.move=="eclipseboss" and alternate: dark=1.7
            if alternate: volley(m,e,2+p)
            else: wave(m,e,1+p,187)
        _:
            var span:float=105 if e.kind==3 else 30+e.profile%7*8
            if a.move in ["speed","roll","lunge","slide","dash"]: span+=27
            e.x=clampf(e.x+e.face*span,18,942)
            if absf(m.x-e.x)<69 and m.height<55: m.damage(2 if e.kind==3 else 1,e.x)
            if a.move in ["leap","slide"]: mark(e.x,64,.38,"ice")
            if a.move in ["bell","slam","smash","sweep","bounce","wave","spin","dive"]: wave(m,e,1+p)
            if a.move in ["combo","triple","bash"]: volley(m,e,2 if a.move=="triple" else 1)
            if a.move in ["combo","dodge","flutter"]: e.x=clampf(e.x-e.face*83,18,942)
            if a.move=="dive": mark(m.x,65,.8,"sky")
    e.beat+=1
    e.state="recover"
    e.timer=(1.46-.09*p if e.kind==3 else .72+e.profile%5*.1)/(1+.31*m.tempo)
    m.emit_cue("pulse",e.x,43)
