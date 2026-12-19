extends RefCounted
## Fixed-step combat. Heights measure distance above the walkable ground.
enum Mode { PLAY, PAUSE, SUPPLY, LOST, SHOP, GUIDE, ROUTES }
const Armory = preload("res://scripts/armory.gd")
const Arts=preload("res://scripts/boss_arts.gd")
const Captains=preload("res://scripts/captains.gd")
const Trip=preload("res://scripts/expedition.gd")
const Endless=Trip.Endless
const Gear=preload("res://scripts/foe_gear.gd")
const Arsenal=preload("res://scripts/arsenal.gd")
const FINISH_HOLD:=1.52
var trip=Trip.new()
var bolts:Array=[]
var footing:=0.0
var switch_time:=0.0
var old_item:=-1
var motor:=0.0
var swing_age:=1.0
var forge=Arsenal.Forge.new()
var outfit_worn:=false

func stage_title(number:int) -> String:
    if trip.route==0:
        return Endless.title(Endless.position(number,trip.offset),NAMES)
    if trip.route==Trip.Story.ROUTE: return Trip.Story.title(number,NAMES)
    if trip.route==6 and number not in Trip.RIVER_ROUNDS and number not in Trip.RELAY_ROUNDS: return NAMES[number%NAMES.size()]
    return trip.title(number)

func blocked() -> bool:
    return intro_left>0 or trip.arrival>0 or finish_delay>=0

func grounded() -> bool:
    return height<=footing+.1 and vy<=0

func to_chapter(route:int,number:int,first_map:int=0) -> bool:
    if route<0 or route>=Trip.ROUTES.size() or number<0 or number>=Trip.length(route): return false
    if route==0 and number>0: return false
    trip.route=route
    trip.offset=posmod(first_map,Endless.ORDER.size()) if route==0 else first_map
    if route==5 or number>0:
        max_hp=mini(21,9+number/4)
        hp=max_hp
        power=mini(8,1+number/5)
        shield_capacity=mini(3,number/10)
    start_stage(number)
    return true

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

# Round numbers here are one-based. Keep the shop even when no supply is due.
static func chest_at(round_number:int) -> bool:
    if round_number<=6: return true
    if round_number<20: return round_number%2==0
    if round_number<40: return (round_number-20)%3==0
    return round_number%5==0

func campaign_complete() -> bool:
    return trip.route>0 and stage+1>=Trip.length(trip.route)

func skip_chest() -> bool:
    return shop_return==Mode.SUPPLY and not campaign_complete() and not chest_at(stage+1)

func leave_shop() -> void:
    if mode!=Mode.SHOP: return
    if skip_chest(): start_stage(stage+1)
    else: mode=shop_return

func buy(index:int) -> bool:
    if mode != Mode.SHOP or not bag.purchase(index): return false
    if Arsenal.is_outfit(index): Arsenal.wear(self,Arsenal.piece(index).key)
    emit_cue("upgrade",x)
    return true

# Apply permanent outfitter pieces once, when a run starts.
func wear_outfit() -> void:
    if outfit_worn: return
    outfit_worn=true
    for key in bag.outfit: Arsenal.wear(self,key)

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
    ["Ember core", "+2 finisher damage"],
    ["First aid", "Recover 6 vitality"],
    ["Reserve shield", "+2 shields next round"],
    ["Head start", "Safe for the first 6 seconds"]
]
const DRAFTS = [[0,1,2],[3,4,5],[6,7,8],[0,4,3],[5,1,8],[7,2,6],[9,4,1]]
var wave:Array=WAVES[0].duplicate()
var arena:=0
var command_post:=false
var intro_left:=0.0
var boss_profile:=-1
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
    var capped:=[power>=8,max_hp>=21,dash_delay<=.43,speed_factor>=1.6,shield_capacity>=3,
        interval_factor<=.6,revives>=2,lifesteal,icy,finisher_bonus>=7,false,false,false]
    for i in choices.size():
        if capped[choices[i]]:
            for alternative in [0,1,9,2,3,4,5,6,7,8,10,11,12]:
                if not capped[alternative] and not choices.has(alternative):
                    choices[i]=alternative
                    break
    return choices

# A role sets health and attack type. Each profile has its own uniform, gait and movement.
const RANK_NAMES = ["Wolf Cub", "Bear Cub", "Webelos Cub", "Tenderfoot", "Second Class",
    "First Class", "Star Scout", "Life Scout", "Eagle Scout", "Eagle Scout",
    "Trail Courier", "Alpine Scout", "River Scout", "Night Lookout", "Beekeeper",
    "Trailmaster", "Camp Warden", "Marshal Flint", "Keeper Briar", "Commodore Gale",
    "Quickfox", "Copperbeat", "Stormcrest", "Winterwing", "Sunspire"]
const TRAITS = ["Quick rush", "Pack charge", "High flare", "Staff rush", "Long charge",
    "Fast flare", "Leaping rush", "Heavy charge", "Red Ridge", "Blue Peak",
    "Sprint", "High vault", "Paddle charge", "Swift flare", "Twin flares", "Trail rush", "Heavy charge"]
const SCALE = [.77,.82,.84,.93,1.0,.98,1.02,1.05,1.17,1.17,.92,1.01,1.04,.96,1.03,
    1.16,1.2,1.32,1.28,1.31,1.05,1.11,1.16,1.17,1.19]
const GAIT = [1.24,1.09,1.13,1.06,1.0,1.11,1.27,.94,1.0,1.12,1.46,1.02,.91,1.15,.92,
    1.06,.94,1.02,.96,1.09,1.48,1.06,1.30,.95,1.16]
const ROSTER = [[0,10,3,15,6,11],[1,16,12,4,7],[2,13,5,14],Captains.ORDER]
const PATROL_IDS = [0,1,2,3,4,5,6,7,10,11,12,13,14,15,16]
const MUSTER = [15,0,1,2,10,12,3,13,16,6,4,14,11,7,8,5,9]
const MUSTER_ROLES = [0,0,1,2,0,1,0,2,1,0,1,2,0,1,2,2,2]
const RUSH = [15,26,0,11,38,0,32,29,0,0,24,51,48,0,0,25,36]
const VAULT = {6:24.0,11:41.0}
const FOES = ["Trail Runner", "Quartermaster", "Signal Scout", "Eagle Scout"]
const WAVES = [[0,0,1,0,1,0,1],[1,2,0,2,1,0,1,2],[0,1,0,1,3]]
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
var ducking := false
var rank_counts := [0,0,0,0]
var pending_slot := -1
var queue_index := 0
var spawn_in := 1.0
var enemies: Array = []
var shots: Array = []
var events: Array = []
var hit_ids: Dictionary = {}
var next_id := 1
var tempo:=0.0

# Stage zero is round one. Add two points per round for the first 30 increases.
# The tail keeps growing toward +85% without eventually making tells unreadable.
static func pace_bonus(number:int) -> float:
    if number<=30: return maxf(0,number*.02)
    var extra:float=number-30
    return .60+.25*extra/(extra+12.5)

func windup(kind:int) -> float:
    return WINDUP[kind]/(1.0+.24*tempo)

func entry_interval() -> float:
    return 1.75/(1.0+2.05*tempo)


func start_stage(number: int) -> void:
    round_coins = 0
    stage = number
    command_post=false
    in_court=false
    intro_left=0.0
    tempo = pace_bonus(number)
    rank_counts.fill(0)
    ducking=false
    pending_slot=-1
    arena = stage%NAMES.size()
    trip.reset(self)
    bolts.clear()
    forge.reset()
    footing=0
    motor=0
    swing_age=1
    switch_time=0
    old_item=-1
    finish_delay = -1.0
    shield = shield_capacity
    eggs.clear()
    dash_hits.clear()
    mode = Mode.PLAY
    x = 480.0
    height = 0.0
    vy = 0.0
    facing=1
    stage_time = 0.0
    stage_kills = 0
    queue_index = 0
    spawn_in = .95/(1.0+.35*tempo)
    invuln = 0.6
    slash = 0.0
    slash_cd = 0.0
    combo_step = 0
    chain_time = 0.0
    dash = 0.0
    dash_cd = 0.0
    walk_input = 0.0
    combo=0
    combo_time=0.0
    enemies.clear()
    shots.clear()
    hit_ids.clear()

func emit_cue(kind: String, px: float, elevation: float=42.0) -> void:
    events.append([kind, px, elevation])

func spawn(kind: int, side: int, uniform:int=-1,armed:bool=false) -> Dictionary:
    var options:Array=ROSTER[kind]
    var slot:int=(int(stage/3.0) if kind==3 else stage+rank_counts[kind])%options.size()
    var profile:int=uniform if uniform>=0 else options[slot]
    if not Trip.valid(profile): return {}
    rank_counts[kind]+=1
    # Later patrols scale faster than permanent bonuses. Keep a playable
    # ceiling for very long runs and for the weakest starting equipment.
    var veteran:=mini(100,stage/2+maxi(stage-15,0)/4)
    var toughness:int=HEALTH[kind]+veteran
    if kind==3:
        toughness+=16+5*veteran+mini(65,stage*2)
        if profile==Endless.VESPER: toughness+=64
        if profile>=Endless.CHIEFS: toughness+=45+12*(profile-Endless.CHIEFS)
        elif profile>=Endless.MASTERS: toughness+=32+12*(profile-Endless.MASTERS)
    elif kind==1: toughness+=veteran/4
    if profile>=Endless.FIRST_OFFICER and kind!=3: toughness+=2+veteran/6
    var foe = {"id":next_id, "beat":0, "kind":kind, "profile":profile, "x":-32.0 if side==1 else 992.0,
        "h":0.0, "hp":toughness, "max_hp":toughness, "chill":0.0, "face":side,
        "phase":float(next_id)*1.7, "state":"chase", "timer":0.0, "flash":0.0, "stun":0.0}
    foe.gear=Gear.pick(trip.route,stage,queue_index,kind,profile) if armed else -1
    foe.gear_turn=foe.gear>=0
    foe.haste=0.0
    foe.poise=0.0
    foe.ward=0
    foe.decoy=0.0
    foe.minion=false
    if kind==3:
        foe.art_in=0
        foe.art_age=-1.0
    if foe.gear>=0:
        foe.hp+=1+mini(3,stage/12)
        foe.max_hp=foe.hp
    next_id += 1
    enemies.append(foe)
    return foe

func clear_exchange() -> void:
    shots.clear()
    bolts.clear()
    forge.disarm()
    trip.zones.clear()
    trip.dark=0
    trip.slow=0
    trip.atlas_keys=0
    motor=0
    footing=0
    eggs.clear()
    hit_ids.clear()
    dash_hits.clear()
    slash=0
    dash=0
    height=0
    vy=0
    ducking=false
    walk_input=0
    chain_time=0
    if pending_slot>=0: commit_swap()

func enter_post() -> void:
    clear_exchange()
    command_post=true
    x=480
    facing=1
    emit_cue("post",x)

# Each captain has a fixed arena across campaigns and rotated watch starts.
# All six wing finales are flat. The map cursor stays on the original patrol.
const COURTS={17:19,8:34,20:24,18:29,9:39,21:34,19:24,22:19,23:39,24:44,Endless.SCRIBE:29,Endless.VESPER:44}
var in_court:=false

static func court_for(id:int) -> int:
    if id>=Endless.CHIEFS: return Endless.RELAY+id-Endless.CHIEFS
    if id>=Endless.MASTERS: return Endless.RIVER+id-Endless.MASTERS
    if id==52: return 5
    if COURTS.has(id): return COURTS[id]
    if id<Trip.KEEP: return [19,24,34,39,44,29][(id-Trip.FIRST)%6]
    return 19+5*(id-Endless.FIRST_WING_BOSS)

func location_name() -> String:
    return Trip.D.LEVELS[trip.map_index].name if in_court and trip.map_index>=0 else stage_title(stage)

func begin_intro() -> void:
    clear_exchange()
    in_court=boss_profile!=Trip.CHERUB
    if in_court and trip.route!=Trip.Story.ROUTE:
        trip.map_index=court_for(boss_profile)
    intro_left=Captains.INTRO_TIME
    emit_cue("faceoff",x)

func end_intro() -> void:
    if intro_left<=0: return
    intro_left=0
    x=282
    facing=1
    invuln=maxf(.65,invuln)
    slash_cd=0
    dash_cd=0
    if boss_profile==Trip.CHERUB:
        trip.elapsed=0
        trip.start_clock(self)
        return
    var captain:=spawn(3,-1,boss_profile)
    captain.x=678
    emit_cue("duel",x)

func jump() -> void:
    if mode==Mode.PLAY and not blocked() and grounded():
        ducking=false
        vy = 534.0
        height = footing+0.1
        emit_cue("jump",x,3)

func evade() -> void:
    if mode!=Mode.PLAY or blocked() or dash_cd>0.0: return
    dash_hits.clear()
    ducking=false
    dash = 0.19
    dash_cd = dash_delay
    invuln = maxf(invuln,0.28)
    emit_cue("dash",x,14)

func crouch(held:bool) -> void:
    ducking=held and not blocked() and mode==Mode.PLAY and grounded() and dash<=0 and finish_delay<0

# A swap never changes an already active hitbox or cancels its recovery.
func select_owned(slot:int) -> bool:
    if mode!=Mode.PLAY or blocked() or slot<0 or slot>=Armory.ITEMS.size(): return false
    if not bag.owned.has(Armory.ITEMS[slot].key): return false
    pending_slot=slot
    if slash<=0 and dash<=0: commit_swap()
    return true

func cycle_owned(direction:int) -> bool:
    var origin:int=pending_slot if pending_slot>=0 else bag.equipped
    for offset in range(1,Armory.ITEMS.size()):
        var slot:int=posmod(origin+offset*direction,Armory.ITEMS.size())
        if select_owned(slot): return true
    return false

func commit_swap() -> void:
    var slot:int=pending_slot
    pending_slot=-1
    if slot<0 or slot==bag.equipped: return
    old_item=bag.equipped
    switch_time=.28
    motor=0
    swing_age=1
    bag.equipped=slot
    emit_cue("switch",x)

func attack() -> void:
    if mode!=Mode.PLAY or blocked() or slash_cd>0.0: return
    if trip.clock>=0: return
    if pending_slot>=0 and dash<=0: commit_swap()
    if bag.equipped>=Arsenal.FIRST: Arsenal.on_attack(self)
    swing_age=0
    if bag.equipped in [6,20]: motor=.26
    if absf(walk_input)<0.15:
        var closest:float = bag.item().reach + 26.0
        for foe in enemies:
            var distance: float=absf(foe.x-x)
            if Trip.valid(foe.profile) and foe.hp>0 and distance<closest:
                facing=1 if foe.x>=x else -1
                closest=distance
    combo_step=(combo_step%3)+1 if chain_time>0.0 else 1
    chain_time=0.82
    egg_launched=false
    slash_cd=bag.item().delay*interval_factor*(1.44 if combo_step==3 and bag.equipped not in [6,20] else 1.0)
    swing_time=minf(slash_cd*.92,.41)
    slash=swing_time
    hit_ids.clear()
    emit_cue("cut",x+35*facing,height+39)

func stretch() -> float:
    return sin(PI*clampf(1.0-slash/swing_time,0,1))

func strike() -> void:
    var gear:Dictionary=bag.item()
    var finish:=combo_step==3
    if bag.equipped>=Arsenal.FIRST:
        Arsenal.strike(self,gear,finish)
        return
    var reach:float=gear.reach+(26 if finish else 0)
    var rear:float=reach if gear.key in ["scythe","sun"] or (gear.key=="hammer" and finish) else 17.0
    if gear.key=="storm" and finish: reach=265.0
    var slot:int=bag.equipped
    if slot in[24,26,30,31,33]: rear=reach
    if slot in[25,27,29,32,35]:
        if not egg_launched:
            egg_launched=true
            var paths: Array={25: [-80,0,80],27: [0],29: [-24,24],32: [0],35: ([-62,0,62] if finish else[0])}[slot]
            for offset in paths:
                bolts.append({"x":x,"h":height+(13 if slot==32 and combo_step==2 else 44),
                    "v":facing*(360 if slot==27 else 458),"vy":offset,"age":0.0,"slot":slot,
                    "hits":{},"amount":power+gear.bonus+(finisher_bonus if finish else 0)})
        return
    if gear.key in ["claw","comet"]:
        reach=68.0+(gear.reach-68.0)*stretch()
        if finish and stretch()>.94 and not egg_launched:
            egg_launched=true
            eggs.append({"x":clampf(x+facing*reach,18,942),"h":height+52.0,
                "vy":120.0,"v":facing*88.0,"wide":gear.key=="comet"})
    if gear.key in["saber","parasol","castle_weapon_03","grapnel"]:
        for shot in shots:
            if shot.delay>0: continue
            var distance:float=(shot.x-x)*facing
            var can_block:bool=shot.kind==0 or slot in [16,23]
            if can_block and distance>=-12 and distance<=reach and absf(shot.h-height-40)<55:
                shot.age=8.0
                emit_cue("parry",shot.x,shot.h)
        shots=shots.filter(func(shot): return shot.age<6.0)
    for foe in enemies:
        var along: float=(foe.x-x)*facing
        if not Trip.valid(foe.profile) or foe.hp<=0 or hit_ids.has(foe.id) or along< -rear or along>reach: continue
        if absf(height+35.0-(foe.h+(56.0 if foe.kind==3 else 29.0)))>66.0: continue
        hit_ids[foe.id]=true
        var amount:int=power+gear.bonus+(finisher_bonus if finish else 0)
        if gear.key=="star" and finish: amount*=2
        if gear.key=="weir_key" and finish: foe.ward=0
        if gear.key=="frost" or ((icy or gear.key=="oar") and finish): foe.chill=2.0
        if foe.kind!=3:
            var shove:=30.0 if finish else 15.0
            match gear.key:
                "axe": shove+=26.0
                "mower","chainsaw": shove=3.0
                "castle_weapon_01","castle_weapon_03","castle_weapon_11": shove+=31.0
                "claw": shove=-minf(47.0,maxf(0,absf(along)-35.0))
                "spring":
                    if finish: shove+=69.0
                "weir_key":
                    if finish: shove+=76.0
                "hook","grapnel": shove=-minf(65.0,maxf(0,absf(along)-32.0))
            # Veterans recover their footing between interrupts. Repeated
            # rapid hits still deal damage but cannot reset every attack tell.
            if foe.poise<=0:
                foe.x=clampf(foe.x+signf(foe.x-x)*shove,-22,982)
                foe.stun=.62 if gear.key=="prism" else .19
                if foe.state=="tell": foe.state="chase"
                if stage>=9: foe.poise=foe.stun+minf(2.4,.78+stage*.035)
        var motion:="sweep"
        if ducking or gear.key=="mower": motion="low"
        elif gear.key in ["hammer","ram","spring"] or height>10: motion="slam"
        elif finish or gear.key in ["storm","star"]: motion="burst"
        elif combo_step==2: motion="lift"
        if slot in [21,31]: motion="slam"
        if slot in [24,26,28,30]: motion="burst"
        deal_hit(foe,amount,motion)
        if gear.key=="fang" and finish and foe.hp<=0: hp=mini(max_hp,hp+1)

func deal_hit(foe:Dictionary,amount:int,motion:String="sweep") -> void:
    if not Trip.valid(foe.profile) or foe.hp<=0 or trip.clock>=0: return
    if foe.ward>0:
        foe.ward=0
        emit_cue("parry",foe.x,45)
        return
    foe.hp-=amount
    foe.flash=.13
    combo=combo+1 if combo_time>0 else 1
    combo_time=1.65
    score+=5*mini(combo,8)
    events.append(["hit",foe.x,foe.h+33,foe.profile,facing,bag.equipped,combo])
    if foe.hp>0: return
    kills+=1
    if not foe.minion: stage_kills+=1
    if lifesteal and kills%5==0: hp=mini(max_hp,hp+1)
    score+=[45,62,70,400][foe.kind]
    var reward:int=bag.bounty(3 if foe.profile in [8,9] else foe.kind)
    bag.coins+=reward
    round_coins+=reward
    earned+=reward
    var direction:int=1 if foe.x>x else (-1 if foe.x<x else facing)
    # Let the last reaction land before the command post or face-off clears the scene.
    if queue_index<wave.size() and (wave[queue_index]==3 or (boss_profile in Captains.LEADERS and queue_index==wave.size()-3)):
        spawn_in=maxf(spawn_in,FINISH_HOLD)
    events.append(["down",foe.x,foe.h+58,reward,foe.profile,foe.face,direction,motion,foe.h,bag.equipped,combo])

func advance_specials(dt:float) -> void:
    for b in bolts:
        b.age+=dt
        if b.slot==27 and b.age>=.46: b.v=signf(x-b.x)*410
        b.x+=b.v*dt
        b.h+=b.vy*dt
        for foe in enemies:
            if not Trip.valid(foe.profile) or b.hits.has(foe.id): continue
            if absf(b.x-foe.x)<28 and absf(b.h-foe.h-38)<56:
                b.hits[foe.id]=true
                deal_hit(foe,b.amount,"burst")
    bolts=bolts.filter(func(b):return b.age<(.95 if b.slot==27 else .64))
    if dash>0 and bag.item().key=="ram":
        for foe in enemies:
            if absf(foe.x-x)<49 and height<75 and not dash_hits.has(foe.id):
                dash_hits[foe.id]=true
                deal_hit(foe,power+3,"slam")
    for egg in eggs:
        egg.x=clampf(egg.x+egg.v*dt,18,942)
        egg.vy-=710*dt
        egg.h+=egg.vy*dt
        if egg.h>0: continue
        emit_cue("hatch",egg.x,14)
        for foe in enemies:
            if absf(foe.x-egg.x)<(144 if egg.wide else 108): deal_hit(foe,power+2,"burst")
    eggs=eggs.filter(func(egg): return egg.h>0)
    Arsenal.tick(self,dt)

func damage(amount: int, origin: float) -> void:
    if invuln>0.0 or mode!=Mode.PLAY: return
    if shield>0:
        shield-=1
        invuln=.85
        emit_cue("parry",x,45)
        return
    hp=maxi(0,hp-amount-mini(3,(stage+1)/25))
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

func launch(px:float, h:float, speed:float, kind:int, delay:float=0.0) -> void:
    shots.append({"x":px,"h":h,"v":speed*(1.0+.30*tempo),"kind":kind,"age":0.0,"delay":delay})

func release_attack(e:Dictionary) -> void:
    e.h=0.0
    if e.kind==3: e.art_in=maxi(0,e.art_in-1)
    if e.gear_turn:
        Gear.release(self,e)
        return
    e.gear_turn=e.gear>=0
    if e.profile>=Trip.FIRST:
        trip.release(self,e)
        return
    match int(e.kind):
        2:
            var speed:int={5:252,13:296,14:184}.get(e.profile,208)
            launch(e.x+e.face*12,64.0,speed*e.face,0)
            if e.profile==14:
                # A staggered pair that can both be ducked.
                launch(e.x,74.0,146*e.face,0)
        3:
            Captains.release(self,e)
        _:
            var rush:int=RUSH[e.profile]
            e.x=clampf(e.x+e.face*rush,0,960)
            e.h=0.0
            if absf(x-e.x)<66 and height<57: damage(1,e.x)
    e.state="recover"
    var recovery:float=[.68,.68,1.15,1.30][e.kind]
    e.timer=recovery/(1.0+.36*tempo)

func advance_foe(e:Dictionary, dt:float) -> void:
    if e.haste>0:
        e.haste-=dt
        dt*=1.24
    e.poise=maxf(0,e.poise-dt)
    e.decoy=maxf(0,e.decoy-dt)
    e.flash=maxf(0,e.flash-dt)
    # Frozen solid: no movement, tells or animation until the ice thaws or shatters.
    if e.get("frozen",0.0)>0:
        e.frozen=maxf(0,e.frozen-dt)
        return
    # Launched by the spade: a ballistic arc, then a short stagger on landing.
    if e.get("vh",0.0)!=0.0:
        e.vh-=1250*dt
        e.h=maxf(0,e.h+e.vh*dt)
        if e.h<=0:
            e.vh=0.0
            e.stun=maxf(e.stun,.18)
        return
    if e.chill>0:
        e.chill=maxf(0,e.chill-dt)
        dt*=.82 if e.kind==3 else .48
    e.phase+=dt*(6.9 if e.kind==1 else 4.8)
    if e.stun>0:
        e.h=move_toward(e.h,0,dt*maxf(160.0,e.h/e.stun))
        e.stun-=dt
        return
    if e.kind==3 and e.state=="special":
        Arts.step(self,e,dt)
        return
    if e.kind==3 and e.state=="chase" and in_court and e.art_in==0:
        Arts.begin(self,e)
        return
    if e.state!="chase":
        if e.kind==3 and e.state=="recover": dt*=1.28+.13*Trip.phase(e)
        e.timer-=dt
        if VAULT.has(e.profile) and e.state=="tell":
            e.h=VAULT[e.profile]*sin(PI*clampf(1.0-e.timer/windup(0),0,1))
        if e.profile>=Trip.FIRST and e.state=="tell" and Trip.entry(e.profile).move in ["leap","dive","pounce","flutter","bounce"]:
            e.h=62*sin(PI*clampf(1-e.timer/windup(e.kind),0,1))
        if e.timer<=0:
            if e.state=="tell": release_attack(e)
            else: e.state="chase"
        return
    var gap:float=x-e.x
    e.face=1 if gap>=0 else -1
    var target:float=[42.0,57.0,212.0,155.0][e.kind]
    if e.gear_turn: target=194.0
    elif Trip.ranged(e.profile): target=270+(e.profile-Endless.FIRST_RANGER)%5*19
    elif e.profile>=Trip.FIRST: target=[70,55,216,142][e.kind]
    elif e.kind==3 and Captains.signal_for(e)=="DUCK": target=238.0
    if VAULT.has(e.profile): target=46.0+RUSH[e.profile]
    elif e.profile==12: target=90.0
    elif e.profile==13: target=256.0
    if e.kind==3: dt*=1.16+.13*Trip.phase(e)
    if absf(gap)>target or e.x<8 or e.x>952:
        e.x+=e.face*SPEED[e.kind]*(GAIT[e.profile] if e.profile<Trip.FIRST else .91+.07*(e.profile%7))*dt*(1.0+tempo)
    else:
        e.state="tell"
        e.timer=windup(e.kind)
        if e.kind==3: emit_cue("warning",e.x,54)

func take_upgrade(choice:int) -> void:
    if mode!=Mode.SUPPLY or campaign_complete() or choice<0 or choice>2: return
    hp=mini(max_hp,hp+2)
    var card:int=upgrade_choices()[choice]
    match card:
        0: power+=1
        1:
            max_hp=mini(21,max_hp+2)
            hp=max_hp
        2: dash_delay=maxf(0.43,dash_delay*0.66)
        3: speed_factor=minf(1.6,speed_factor+.12)
        4: shield_capacity+=1
        5: interval_factor=maxf(.6,interval_factor-.08)
        6: revives+=1
        7: lifesteal=true
        8: icy=true
        9: finisher_bonus+=2
        10: hp=mini(max_hp,hp+6)
    emit_cue("upgrade",x)
    start_stage(stage+1)
    if card==11: shield+=2
    if card==12: invuln=6.0

func step(dt:float, move:float) -> void:
    if mode!=Mode.PLAY: return
    if trip.arrival>0:
        trip.arrival=maxf(0,trip.arrival-dt)
        return
    if intro_left>0:
        if intro_left<=dt: end_intro()
        else:
            if intro_left>2.0 and intro_left-dt<=2.0: emit_cue("clash",x)
            intro_left-=dt
        return
    if finish_delay>=0:
        finish_delay-=dt
        trip.departure=maxf(0,trip.departure-dt)
        if finish_delay<=0:
            bag.clear_stage(trip.route,stage+1)
            mode=Mode.SUPPLY
            shop()
            emit_cue("chime",x)
        return
    trip.tick(self,dt)
    if mode!=Mode.PLAY: return
    motor=maxf(0,motor-dt)
    swing_age+=dt
    switch_time=maxf(0,switch_time-dt)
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
        var pace:int=127 if slash>0 and bag.equipped not in [6,20] else 212
        x+=walk_input*speed_factor*(.64 if trip.slow>0 else 1.0)*(76 if ducking else pace)*dt
    x=clampf(x,32,928)
    footing=0
    for ledge in trip.ledges():
        if x>=ledge[0] and x<=ledge[0]+ledge[1] and height>=ledge[2] and vy<=0:
            footing=maxf(footing,ledge[2])
    if height>footing or vy>0:
        vy-=1290.0*dt
        height=maxf(footing,height+vy*dt)
        if height==footing: vy=0.0
    if slash>0:
        slash=maxf(0,slash-dt)
        if slash>swing_time*.13 and slash<swing_time*.88: strike()
    advance_specials(dt)
    if pending_slot>=0 and slash<=0 and dash<=0: commit_swap()
    spawn_in-=dt
    if queue_index<wave.size() and spawn_in<=0 and enemies.size()<mini(6,3+int(stage/6.0)):
        var kind:int=wave[queue_index]
        var guard_slot:=queue_index-(wave.size()-3)
        var guard:bool=boss_profile in Captains.LEADERS and guard_slot in [0,1]
        if (kind==3 or (guard and guard_slot==0)) and enemies.is_empty():
            if kind==3:
                queue_index+=1
                begin_intro()
                return
            enter_post()
        if kind!=3 and (not guard or command_post):
            var uniform:int=trip.lineup[queue_index]
            spawn(kind,1 if queue_index%2==(stage%2) else -1,uniform,true)
            queue_index+=1
            # Pairs enter from opposite wings. Leave a short break before the next pair.
            spawn_in=entry_interval()*(.58 if queue_index%2==1 else 1.32)
    for e in enemies:
        if e.hp>0: advance_foe(e,dt)
        if mode==Mode.LOST: return
    enemies=enemies.filter(func(e):return e.hp>0)
    # A cleared room disarms its projectiles before collision resolution.
    if queue_index==wave.size() and enemies.is_empty() and trip.clock<0:
        trip.zones.clear()
        bolts.clear()
        forge.disarm()
        motor=0
        shots.clear()
        score+=100+hp*12
        finish_delay=FINISH_HOLD
        slash=0
        dash=0
        eggs.clear()
        return
    for shot in shots:
        if shot.delay>0:
            shot.delay-=dt
            continue
        shot.x+=shot.v*dt
        shot.age+=dt
        if shot.get("style","")=="pebble": shot.h=7+absf(sin(shot.age*12))*17
        elif shot.get("style","")=="bow": shot.h=62+16*sin(minf(PI,shot.age*3.6))
        if shot.get("arc",false): shot.h=42+46*sin(shot.age*4+.68)
        if shot.get("bounce",0)>0 and (shot.x<10 or shot.x>950):
            shot.v*=-1
            shot.x=clampf(shot.x,10,950)
            shot.bounce-=1
        var touches_height:bool=height<32.0 if shot.kind==1 else (height<=shot.h+5 and height+(48 if ducking else 78)>=shot.h)
        if absf(shot.x-x)<24 and touches_height and invuln<=0:
            damage(2 if shot.kind==1 else 1,shot.x)
            shot.age=8.0
    shots=shots.filter(func(s):return s.age<6.0 and s.x> -35 and s.x<995)
