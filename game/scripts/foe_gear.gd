extends RefCounted
## Hostile equipment IDs 0–36 share armory art. 37+ have no shop registration.
const Shop=preload("res://scripts/armory.gd")
const FIRST=37
const RANGED=FIRST+6
const TROPHIES=["Briar Drum","Rift Lantern","Crow Standard","Echo Chime","Void Dial","Ash Comet","Slingshot","Trail Bow","Crossbow","Spark Rifle","Thunder Shotgun"]
const TIERS=[[2,3,9,37],[4,7,11,38,39],[8,12,14,22,40],[24,29,31,41,42]]
const START=[5,12,21,30]

static func pick(route:int,stage:int,sequence:int,kind:int,profile:int) -> int:
    if kind==3 or profile<0 or profile>=155 or profile==66: return -1
    var level:=stage+1+(12 if route==5 else 0)
    var tier:=-1
    for i in START.size():
        if level>=START[i]: tier=i
    if tier<0: return -1
    var roll:=sequence*17+stage*7+profile*3
    if posmod(sequence+stage,6)>tier+1: return -1
    var pool:Array=TIERS[tier if sequence%3 else posmod(roll,tier+1)]
    return pool[posmod(roll+sequence/2,pool.size())]

static func label(id:int) -> String:
    return Shop.ITEMS[id].name if id<FIRST else TROPHIES[id-FIRST]

static func cue(id:int) -> String:
    if id in[7,8,14,22,29,40,42,44,46,47]: return "DUCK"
    if id in[38,41]: return "MOVE"
    return "JUMP"

static func release(m,e) -> void:
    var id:int=e.gear
    var v: float=185+(id-4 if id>=FIRST else id)%6*14
    match id:
        38,41:
            m.trip.mark(m.x,62,1.05,"rift")
            if id==41: m.trip.mark(m.x+120*e.face,51,1.35,"dial")
        39:
            for ally in m.enemies: ally.haste=2.0
            m.launch(e.x,9,e.face*v,1)
        7,8,14,22,29,40,42:
            var count: int=3 if id in[40,42] else (2 if id in[8,29] else 1)
            for i in count: m.launch(e.x,64+i*5,e.face*(v+i*17),0,.23*i)
        _:
            if id==11: m.trip.mark(m.x,54,.63,"ice")
            if id in [2,3,9]: e.x=clampf(e.x+e.face*61,25,935)
            m.launch(e.x,10,e.face*v,1)
            if id in[4,12,24,31,37]: m.launch(e.x,10,-e.face*v,1)
            if id in[31,37]: m.launch(e.x,10,e.face*v,1,0.36)
    e.state="recover"
    e.timer=1.13
    e.gear_turn=false
    m.emit_cue("pulse",e.x)
