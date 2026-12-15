extends RefCounted
## Fixed-step combat. Heights measure distance above the walkable ground.
enum Mode { PLAY, PAUSE, SUPPLY, LOST, SHOP }
const Armory = preload("res://scripts/armory.gd")
const WINDUP = [.54, .72, .85, .92]
var bag = Armory.new()
var round_coins := 0
var earned := 0
var swing_time := .25
var shop_return := Mode.SUPPLY

func shop() -> void:
    if mode in [Mode.SUPPLY,Mode.LOST]:
        shop_return = mode
        mode = Mode.SHOP

func leave_shop() -> void:
    if mode == Mode.SHOP: mode = shop_return

func buy(index:int) -> bool:
    if mode != Mode.SHOP or not bag.purchase(index): return false
    emit_cue("upgrade", x)
    return true

const NAMES = ["Lantern Clearing", "Blackwater Jetty", "Hollow Bell Tower",
    "Cinder Gorge", "Frostfall Pass", "Sunken Abbey",
    "Copper Canyon", "Starfall Basin", "Thornwick Mill"]
const BUFFS = [
    ["Tempered edge", "+1 damage per hit"],
    ["Field dressing", "Full heal · +2 max vitality"],
    ["Quickstep", "Shorter dash cooldown"],
    ["Fleetfoot", "+12% movement speed"],
    ["Aegis", "Block one extra hit per round"],
    ["Frenzy", "8% faster attacks"],
    ["Second wind", "One automatic revival"],
    ["Blood pact", "Heal every fifth knockout"],
    ["Winter touch", "Chill foes on finishers"],
    ["Ember core", "+2 finisher damage"]
]
const DRAFTS = [[0,1,2],[3,4,5],[6,7,8],[0,4,3],[5,1,8],[7,2,6],[9,4,1]]
var wave:Array=WAVES[0].duplicate()
var arena:=0
var finish_delay:=-1.0
var speed_factor:=1.0
var interval_factor:=1.0
var shield_capacity:=0
var shield:=0
var revives:=0
var lifesteal:=false
var icy:=false
var finisher_bonus:=1
var eggs:Array=[]
var egg_launched:=false
var dash_hits:Dictionary={}

func upgrade_choices() -> Array:
    var choices:Array=DRAFTS[stage%DRAFTS.size()].duplicate()
    var capped:=[false,false,dash_delay<=.43,speed_factor>=1.6,shield_capacity>=4,
        interval_factor<=.6,revives>=2,lifesteal,icy,false]
    for i in choices.size():
        if capped[choices[i]]:
            for alternative in [0,1,9]:
                if not capped[alternative] and not choices.has(alternative):
                    choices[i]=alternative
                    break
    return choices

func make_wave(number:int) -> Array:
    if number<WAVES.size(): return WAVES[number].duplicate()
    var rng:=RandomNumberGenerator.new()
    rng.seed=number*7919+17
    var lineup:Array=[]
    var count:=mini(20,7+int(number/2.0))+rng.randi_range(0,2)
    for i in count:
        var kind:=rng.randi_range(0,2)
        if i>0 and kind==2 and lineup.back()==2: kind=rng.randi_range(0,1)
        lineup.append(kind)
    if number%3==2: lineup.append(3)
    return lineup

const FOES = ["Trail Runner", "Quartermaster", "Signal Scout", "Patrol Captain"]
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
    round_coins = 0
    stage = number
    arena = stage%NAMES.size()
    wave = make_wave(stage)
    finish_delay = -1.0
    shield = shield_capacity
    eggs.clear()
    dash_hits.clear()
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
    var toughness:int=HEALTH[kind]+int(stage/4.0)*(3 if kind==3 else 1)
    var foe = {"id":next_id, "kind":kind, "x":-32.0 if side==1 else 992.0,
        "h":0.0, "hp":toughness, "max_hp":toughness, "chill":0.0, "face":side,
        "phase":float(next_id)*1.7, "state":"chase", "timer":0.0, "flash":0.0, "stun":0.0}
    next_id += 1
    enemies.append(foe)
    return foe

func jump() -> void:
    if mode==Mode.PLAY and finish_delay<0 and height<=0.01:
        vy = 534.0
        height = 0.1
        emit_cue("jump",x,3)

func evade() -> void:
    if mode!=Mode.PLAY or finish_delay>=0 or dash_cd>0.0: return
    dash_hits.clear()
    dash = 0.19
    dash_cd = dash_delay
    invuln = maxf(invuln,0.28)
    emit_cue("dash",x,14)

func attack() -> void:
    if mode!=Mode.PLAY or finish_delay>=0 or slash_cd>0.0: return
    if absf(walk_input)<0.15:
        var closest:float = bag.item().reach + 26.0
        for foe in enemies:
            var distance: float=absf(foe.x-x)
            if foe.hp>0 and distance<closest:
                facing=1 if foe.x>=x else -1
                closest=distance
    combo_step=(combo_step%3)+1 if chain_time>0.0 else 1
    chain_time=0.82
    egg_launched=false
    slash_cd=bag.item().delay*interval_factor*(1.44 if combo_step==3 and bag.item().key!="mower" else 1.0)
    swing_time=minf(slash_cd*.92,.41)
    slash=swing_time
    hit_ids.clear()
    emit_cue("cut",x+35*facing,height+39)

func stretch() -> float:
    return sin(PI*clampf(1.0-slash/swing_time,0,1))

func strike() -> void:
    var gear:Dictionary=bag.item()
    var finish:=combo_step==3
    var reach:float=gear.reach+(26 if finish else 0)
    var rear:float=reach if gear.key in ["scythe","sun"] or (gear.key=="hammer" and finish) else 17.0
    if gear.key=="storm" and finish: reach=265.0
    if gear.key=="glorp":
        reach=68.0+(gear.reach-68.0)*stretch()
        if finish and stretch()>.94 and not egg_launched:
            egg_launched=true
            eggs.append({"x":clampf(x+facing*reach,18,942),"h":height+52.0,
                "vy":120.0,"v":facing*88.0})
    if gear.key in ["saber","parasol"]:
        for shot in shots:
            var distance:float=(shot.x-x)*facing
            var can_block:bool=shot.kind==0 or gear.key=="parasol"
            if can_block and distance>=-12 and distance<=reach and absf(shot.h-height-40)<55:
                shot.age=8.0
                emit_cue("parry",shot.x,shot.h)
        shots=shots.filter(func(shot): return shot.age<6.0)
    for foe in enemies:
        var along: float=(foe.x-x)*facing
        if foe.hp<=0 or hit_ids.has(foe.id) or along< -rear or along>reach: continue
        if absf(height+35.0-(foe.h+(56.0 if foe.kind==3 else 29.0)))>66.0: continue
        hit_ids[foe.id]=true
        var amount:int=power+gear.bonus+(finisher_bonus if finish else 0)
        if gear.key=="star" and finish: amount*=2
        if gear.key=="frost" or (icy and finish): foe.chill=2.0
        if foe.kind!=3:
            var shove:=30.0 if finish else 15.0
            match gear.key:
                "axe": shove+=26.0
                "mower": shove=3.0
                "hook": shove=-minf(65.0,maxf(0,absf(along)-32.0))
            foe.x=clampf(foe.x+signf(foe.x-x)*shove,-22,982)
            foe.stun=.62 if gear.key=="silicone" else .19
            if foe.state=="tell": foe.state="chase"
        deal_hit(foe,amount)
        if gear.key=="fang" and finish and foe.hp<=0: hp=mini(max_hp,hp+1)

func deal_hit(foe:Dictionary,amount:int) -> void:
    if foe.hp<=0: return
    foe.hp-=amount
    foe.flash=.13
    combo=combo+1 if combo_time>0 else 1
    combo_time=1.65
    score+=5*mini(combo,8)
    emit_cue("hit",foe.x,foe.h+33)
    if foe.hp>0: return
    kills+=1
    stage_kills+=1
    if lifesteal and kills%5==0: hp=mini(max_hp,hp+1)
    score+=[45,62,70,400][foe.kind]
    var reward:int=Armory.BOUNTY[foe.kind]
    bag.coins+=reward
    round_coins+=reward
    earned+=reward
    events.append(["down",foe.x,foe.h+58,reward,foe.kind,foe.face])

func advance_specials(dt:float) -> void:
    if dash>0 and bag.item().key=="ram":
        for foe in enemies:
            if absf(foe.x-x)<49 and height<75 and not dash_hits.has(foe.id):
                dash_hits[foe.id]=true
                deal_hit(foe,power+3)
    for egg in eggs:
        egg.x=clampf(egg.x+egg.v*dt,18,942)
        egg.vy-=710*dt
        egg.h+=egg.vy*dt
        if egg.h>0: continue
        emit_cue("hatch",egg.x,14)
        for foe in enemies:
            if absf(foe.x-egg.x)<108: deal_hit(foe,power+2)
    eggs=eggs.filter(func(egg): return egg.h>0)

func damage(amount: int, origin: float) -> void:
    if invuln>0.0 or mode!=Mode.PLAY: return
    if shield>0:
        shield-=1
        invuln=.85
        emit_cue("parry",x,45)
        return
    hp=maxi(0,hp-amount)
    invuln=1.12
    combo=0
    combo_time=0.0
    x=clampf(x+(-22 if origin>x else 22),32,928)
    emit_cue("hurt",x,height+39)
    if hp==0 and revives>0:
        revives-=1
        hp=mini(5,max_hp)
        invuln=2.0
        emit_cue("upgrade",x)
    elif hp==0:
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
    if e.chill>0:
        e.chill=maxf(0,e.chill-dt)
        dt*=.48
    e.phase+=dt*(6.9 if e.kind==1 else 4.8)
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
        e.x+=e.face*SPEED[e.kind]*dt*(1.0+minf(.62,stage*.018))
    else:
        e.state="tell"
        e.timer=WINDUP[e.kind]
        if e.kind==3: emit_cue("warning",e.x,54)

func take_upgrade(choice:int) -> void:
    if mode!=Mode.SUPPLY or choice<0 or choice>2: return
    hp=mini(max_hp,hp+2)
    match upgrade_choices()[choice]:
        0: power+=1
        1:
            max_hp+=2
            hp=max_hp
        2: dash_delay=maxf(0.43,dash_delay*0.66)
        3: speed_factor=minf(1.6,speed_factor+.12)
        4: shield_capacity+=1
        5: interval_factor=maxf(.6,interval_factor-.08)
        6: revives+=1
        7: lifesteal=true
        8: icy=true
        9: finisher_bonus+=2
    emit_cue("upgrade",x)
    start_stage(stage+1)

func step(dt:float, move:float) -> void:
    if mode!=Mode.PLAY: return
    if finish_delay>=0:
        finish_delay-=dt
        if finish_delay<=0:
            mode=Mode.SUPPLY
            shop()
            emit_cue("chime",x)
        return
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
        x+=walk_input*speed_factor*(127 if slash>0 and bag.item().key!="mower" else 212)*dt
    x=clampf(x,32,928)
    if height>0 or vy>0:
        vy-=1290.0*dt
        height=maxf(0,height+vy*dt)
        if height==0.0: vy=0.0
    if slash>0:
        slash=maxf(0,slash-dt)
        if slash>swing_time*.13 and slash<swing_time*.88: strike()
    advance_specials(dt)
    spawn_in-=dt
    if queue_index<wave.size() and spawn_in<=0 and enemies.size()<mini(6,3+int(stage/6.0)):
        var kind:int=wave[queue_index]
        if kind!=3 or enemies.is_empty():
            spawn(kind,1 if queue_index%2==(stage%2) else -1)
            queue_index+=1
            spawn_in=2.35 if stage==0 else maxf(.79,1.88-maxi(0,stage-2)*.053)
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
    if queue_index==wave.size() and enemies.is_empty():
        shots.clear()
        score+=100+hp*12
        finish_delay=.76
        slash=0
        dash=0
        eggs.clear()
