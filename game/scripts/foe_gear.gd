extends RefCounted
## Hostile equipment IDs 0–36 share armory art. Enemy-only items start at FIRST.
## Armory slots 37 and later are player-only, so the two ranges never overlap.
## These IDs live only in a running encounter and are never written to a save.
const Shop=preload("res://scripts/armory.gd")
const FIRST=100
const RANGED=FIRST+6
const TROPHIES=["Briar Drum","Rift Lantern","Crow Standard","Echo Chime","Void Dial","Ash Comet","Slingshot","Trail Bow","Crossbow","Spark Rifle","Thunder Shotgun"]
const TIERS=[[2,3,9,FIRST],[4,7,11,FIRST+1,FIRST+2],[8,12,14,22,FIRST+3],[24,29,31,FIRST+4,FIRST+5]]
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
    if id in[7,8,14,22,29,FIRST+3,FIRST+5,RANGED+1,RANGED+3,RANGED+4]: return "DUCK"
    if id in[FIRST+1,FIRST+4]: return "MOVE"
    return "JUMP"

static func release(m,e) -> void:
    var id:int=e.gear
    # Keep the 2.1.4 projectile speeds: trophy n used (33+n)%6.
    var v: float=185+(id-FIRST+33 if id>=FIRST else id)%6*14
    match id:
        FIRST+1,FIRST+4:
            m.trip.mark(m.x,62,1.05,"rift")
            if id==FIRST+4: m.trip.mark(m.x+120*e.face,51,1.35,"dial")
        FIRST+2:
            for ally in m.enemies: ally.haste=2.0
            m.launch(e.x,9,e.face*v,1)
        7,8,14,22,29,FIRST+3,FIRST+5:
            var count: int=3 if id in[FIRST+3,FIRST+5] else (2 if id in[8,29] else 1)
            for i in count: m.launch(e.x,64+i*5,e.face*(v+i*17),0,.23*i)
        _:
            if id==11: m.trip.mark(m.x,54,.63,"ice")
            if id in [2,3,9]: e.x=clampf(e.x+e.face*61,25,935)
            m.launch(e.x,10,e.face*v,1)
            if id in[4,12,24,31,FIRST]: m.launch(e.x,10,-e.face*v,1)
            if id in[31,FIRST]: m.launch(e.x,10,e.face*v,1,0.36)
    e.state="recover"
    e.timer=1.13
    e.gear_turn=false
    m.emit_cue("pulse",e.x)
