extends RefCounted
## Fixed-step combat. Heights measure distance above the walkable ground.
enum Mode { PLAY, PAUSE, SUPPLY, LOST, WON }
const NAMES = ["Lantern Clearing", "Blackwater Jetty", "Hollow Bell Tower"]
const FOES = ["Wickrunner", "Snapjaw", "Chime moth", "The Hollow Bell"]
const WAVES = [[0,0,1,0,1,0,1],[1,2,0,2,1,0,1,2],[0,1,2,0,3]]
const SPEED = [69.0, 91.0, 57.0, 48.0]
const HEALTH = [2, 3, 2, 19]
const GROUND = 402.0
var mode = Mode.PLAY
var stage := 0
var x := 480.0
var height := 0.0
var vy := 0.0
var facing := 1
var hp := 7
var max_hp := 7
var power := 1
var dash_delay := 1.05
var score := 0
var kills := 0
var stage_kills := 0
var combo := 0
var combo_time := 0.0
var slash := 0.0
var slash_cd := 0.0
var combo_step := 0
var chain_time := 0.0
var dash := 0.0
var dash_cd := 0.0
var invuln := 0.0
var alive_time := 0.0
var stage_time := 0.0
var walk_phase := 0.0
var walk_input := 0.0
var queue_index := 0
var spawn_in := 1.0
var enemies: Array = []
var shots: Array = []
var events: Array = []
var hit_ids: Dictionary = {}
var next_id := 1

func start_stage(number: int) -> void:
    stage = number
    mode = Mode.PLAY
    x = 480.0
    height = 0.0
    vy = 0.0
    facing = 1
    stage_time = 0.0
    stage_kills = 0
    queue_index = 0
    spawn_in = 1.55
    invuln = 0.6
    slash = 0.0
    slash_cd = 0.0
    combo_step = 0
    chain_time = 0.0
    dash = 0.0
    dash_cd = 0.0
    walk_input = 0.0
    combo = 0
    combo_time = 0.0
    enemies.clear()
    shots.clear()
    hit_ids.clear()

func emit_cue(kind: String, px: float, elevation: float=42.0) -> void:
    events.append([kind, px, elevation])

func spawn(kind: int, side: int) -> Dictionary:
    var foe = {"id":next_id, "kind":kind, "x":-32.0 if side==1 else 992.0,
        "h":48.0 if kind==2 else 0.0, "hp":HEALTH[kind], "face":side,
        "phase":float(next_id)*1.7, "state":"chase", "timer":0.0, "flash":0.0, "stun":0.0}
    next_id += 1
    enemies.append(foe)
    return foe

func jump() -> void:
    if mode==Mode.PLAY and height<=0.01:
        vy = 534.0
        height = 0.1
        emit_cue("jump",x,3)

func evade() -> void:
    if mode!=Mode.PLAY or dash_cd>0.0: return
    dash = 0.19
    dash_cd = dash_delay
    invuln = maxf(invuln,0.28)
    emit_cue("dash",x,14)

func attack() -> void:
    if mode!=Mode.PLAY or slash_cd>0.0: return
    if absf(walk_input)<0.15:
        var closest := 121.0
        for foe in enemies:
            var distance: float=absf(foe.x-x)
            if foe.hp>0 and distance<closest:
                facing=1 if foe.x>=x else -1
                closest=distance
    combo_step=(combo_step%3)+1 if chain_time>0.0 else 1
    chain_time=0.82
    slash=0.32 if combo_step==3 else 0.25
    slash_cd=0.39 if combo_step==3 else 0.27
    hit_ids.clear()
    emit_cue("cut",x+35*facing,height+39)

func strike() -> void:
    var reach := 122.0 if combo_step==3 else 96.0
    for foe in enemies:
        var along: float=(foe.x-x)*facing
        if foe.hp<=0 or hit_ids.has(foe.id) or along< -17 or along>reach: continue
        if absf(height+35.0-(foe.h+(56.0 if foe.kind==3 else 29.0)))>66.0: continue
        hit_ids[foe.id]=true
        foe.hp-=power+(1 if combo_step==3 else 0)
        foe.flash=0.13
        if foe.kind!=3:
            foe.x=clampf(foe.x+facing*(30.0 if combo_step==3 else 15.0),-22,982)
            foe.stun=0.19
            if foe.state=="tell": foe.state="chase"
        combo=combo+1 if combo_time>0 else 1
        combo_time=1.65
        score+=10*mini(combo,8)
        emit_cue("hit",foe.x,foe.h+33)
        if foe.hp<=0:
            kills+=1
            stage_kills+=1
            score += [90,125,140,800][foe.kind]
            emit_cue("down",foe.x,foe.h+28)

func damage(amount: int, origin: float) -> void:
    if invuln>0.0 or mode!=Mode.PLAY: return
    hp=maxi(0,hp-amount)
    invuln=1.12
    combo=0
    combo_time=0.0
    x=clampf(x+(-22 if origin>x else 22),32,928)
    emit_cue("hurt",x,height+39)
    if hp==0:
        mode=Mode.LOST
        emit_cue("fall",x)

func launch(px:float, h:float, speed:float, kind:int) -> void:
    shots.append({"x":px,"h":h,"v":speed,"kind":kind,"age":0.0})

func release_attack(e:Dictionary) -> void:
    match int(e.kind):
        2:
            launch(e.x+e.face*12,44.0,198*e.face,0)
        3:
            launch(e.x,8,-235,1)
            launch(e.x,8,235,1)
            if absf(x-e.x)<65 and height<48: damage(2,e.x)
            emit_cue("slam",e.x,2)
        _:
            e.x=clampf(e.x+e.face*(27 if e.kind==1 else 11),0,960)
            if absf(x-e.x)<66 and height<57: damage(1,e.x)
    e.state="recover"
    e.timer=1.3 if e.kind==3 else (1.15 if e.kind==2 else 0.68)

func advance_foe(e:Dictionary, dt:float) -> void:
    e.flash=maxf(0,e.flash-dt)
    e.phase+=dt*(6.9 if e.kind==1 else 4.8)
    if e.kind==2: e.h=57.0+sin(e.phase*.58)*15
    if e.stun>0:
        e.stun-=dt
        return
    if e.state!="chase":
        e.timer-=dt
        if e.timer<=0:
            if e.state=="tell": release_attack(e)
            else: e.state="chase"
        return
    var gap:float=x-e.x
    e.face=1 if gap>=0 else -1
    var target:float=[42.0,57.0,212.0,155.0][e.kind]
    if absf(gap)>target or e.x<8 or e.x>952:
        e.x+=e.face*SPEED[e.kind]*dt
    else:
        e.state="tell"
        e.timer=[0.54,0.72,0.85,0.92][e.kind]
        if e.kind==3: emit_cue("warning",e.x,54)

func take_upgrade(choice:int) -> void:
    if mode!=Mode.SUPPLY or choice<0 or choice>2: return
    hp=mini(max_hp,hp+2)
    match choice:
        0: power+=1
        1:
            max_hp+=2
            hp=max_hp
        2: dash_delay=maxf(0.43,dash_delay*0.66)
    emit_cue("upgrade",x)
    start_stage(stage+1)

func step(dt:float, move:float) -> void:
    if mode!=Mode.PLAY: return
    alive_time+=dt
    stage_time+=dt
    invuln=maxf(0,invuln-dt)
    slash_cd=maxf(0,slash_cd-dt)
    dash_cd=maxf(0,dash_cd-dt)
    chain_time=maxf(0,chain_time-dt)
    combo_time=maxf(0,combo_time-dt)
    if combo_time<=0: combo=0
    walk_input=clampf(move,-1,1)
    if dash>0:
        x+=facing*625*dt
        dash=maxf(0,dash-dt)
    else:
        if absf(walk_input)>0.15:
            if slash<=0: facing=1 if walk_input>0 else -1
            walk_phase+=dt*11*absf(walk_input)
        x+=walk_input*(127 if slash>0 else 212)*dt
    x=clampf(x,32,928)
    if height>0 or vy>0:
        vy-=1290.0*dt
        height=maxf(0,height+vy*dt)
        if height==0.0: vy=0.0
    if slash>0:
        slash=maxf(0,slash-dt)
        if slash>0.045 and slash<(0.28 if combo_step==3 else 0.22): strike()
    spawn_in-=dt
    if queue_index<WAVES[stage].size() and spawn_in<=0 and enemies.size()<3:
        var kind:int=WAVES[stage][queue_index]
        if kind!=3 or enemies.is_empty():
            spawn(kind,1 if queue_index%2==(stage%2) else -1)
            queue_index+=1
            spawn_in=2.35 if stage==0 else 1.88
    for e in enemies:
        if e.hp>0: advance_foe(e,dt)
        if mode==Mode.LOST: return
    enemies=enemies.filter(func(e):return e.hp>0)
    for shot in shots:
        shot.x+=shot.v*dt
        shot.age+=dt
        var touches_height:bool=height<32.0 if shot.kind==1 else (height<=shot.h+5 and height+78>=shot.h)
        if absf(shot.x-x)<24 and touches_height and invuln<=0:
            damage(2 if shot.kind==1 else 1,shot.x)
            shot.age=8.0
    shots=shots.filter(func(s):return s.age<6.0 and s.x> -35 and s.x<995)
    if mode!=Mode.PLAY: return
    if queue_index==WAVES[stage].size() and enemies.is_empty():
        shots.clear()
        score+=200+hp*25
        mode=Mode.WON if stage==2 else Mode.SUPPLY
        emit_cue("chime",x)
