extends RefCounted
## The original ten captains occupy every third slot through 30 in each watch loop. Each entry keeps its own tell, dialogue and colors.
const ORDER = [17,8,20,18,9,21,19,22,23,24]
const LEADERS = [15,16,17,18,19]
const INTRO_TIME := 3.9
const CARDS = {
    17:["Marshal Flint","Adult leader","Iron bell","#ff8462",
        "The bell tolls for you.","Then let it ring twice.",["tremor"]],
    8:["Red Ridge","Eagle Scout","Ridge break","#ff7d72",
        "This ridge is ours.","You can keep the view.",["ridge"]],
    20:["Quickfox","Senior Patrol Leader","Fox rush","#ffad51",
        "Think you can catch me?","I only need one step.",["rush","rush","flare"]],
    18:["Keeper Briar","Adult leader","Thorn volley","#8de29e",
        "The forest knows my voice.","Let’s see if it knows mine.",["twin","ridge"]],
    9:["Blue Peak","Eagle Scout","Blue surge","#78c9ff",
        "No one climbs the Peak.","I brought my boots.",["surge"]],
    21:["Copperbeat","Assistant Senior Patrol Leader","Drum roll","#ec9676",
        "March to my beat.","I’ll set the tempo.",["roll","tremor"]],
    19:["Commodore Gale","Adult leader","Riptide","#69e3e4",
        "You’re out of your depth.","I can still see the shore.",["tide","twin"]],
    22:["Stormcrest","Eagle Scout","Lightning step","#bcabff",
        "Can you outrun thunder?","I’ll take my chances.",["rush","surge"]],
    23:["Winterwing","Eagle Scout","Ice floe","#8adfff",
        "This pass stays frozen.","Then mind your footing.",["frost","flare"]],
    24:["Sunspire","Eagle Scout","Solar cycle","#ffda76",
        "The sun never sets here.","It does tonight.",["surge","roll","rush"]]
}
const NAME=0
const RANK=1
const MOVE=2
const COLOR=3
const TAUNT=4
const REPLY=5
const PATTERN=6

static func profile(stage:int) -> int:
    return ORDER[int(stage/3.0)%ORDER.size()]

static func move_for(foe:Dictionary) -> String:
    var pattern:Array=CARDS[foe.profile][PATTERN]
    return pattern[foe.beat%pattern.size()]

static func signal_for(foe:Dictionary) -> String:
    match move_for(foe):
        "flare","twin","roll": return "DUCK"
        "rush": return "EVADE"
        _: return "JUMP"

static func release(model,foe:Dictionary) -> void:
    var move:=move_for(foe)
    foe.beat+=1
    if move in ["flare","twin","roll"]:
        var count:int={"flare":1,"twin":2,"roll":3}[move]
        for i in count:
            model.launch(foe.x+foe.face*9,63+i*6,(282-28*i)*foe.face,0,i*.20)
        model.emit_cue("warning",foe.x,64)
        return
    if move=="rush":
        foe.x=clampf(foe.x+foe.face*112,26,934)
    else:
        var speed:int={"ridge":235,"surge":270,"tremor":215,"tide":300,"frost":172}[move]
        for face in [-1,1]:
            model.launch(foe.x,8,speed*face,1)
        if move=="tide" or move=="frost":
            model.launch(foe.x,8,(254 if move=="tide" else 225)*foe.face,1,.23)
    if absf(model.x-foe.x)<65 and model.height<48: model.damage(2,foe.x)
    model.emit_cue("slam",foe.x,2)
