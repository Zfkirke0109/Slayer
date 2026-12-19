extends RefCounted
## Catalog order also indexes the painted item strip. Save stable keys across upgrades.
const Routes=preload("res://scripts/expedition.gd")
const Data=preload("res://scripts/havoc_data.gd")
const Arsenal=preload("res://scripts/arsenal.gd")
const ITEMS = [
    {"key":"sword", "name":"Knight Sword", "price":0, "bonus":0, "reach":96, "delay":.30, "perk":"Balanced three-hit combo"},
    {"key":"dagger", "name":"Twin Fangs", "price":3800, "bonus":0, "reach":68, "delay":.19, "perk":"Double blades · rapid strikes"},
    {"key":"axe", "name":"Battle Axe", "price":5400, "bonus":2, "reach":92, "delay":.47, "perk":"Heavy hits · extra knockback"},
    {"key":"pike", "name":"Ember Pike", "price":6800, "bonus":1, "reach":153, "delay":.42, "perk":"Thrust through a whole line"},
    {"key":"hammer", "name":"Quake Maul", "price":9800, "bonus":6, "reach":85, "delay":.49, "perk":"Finishers hit both sides"},
    {"key":"scythe", "name":"Moon Scythe", "price":10400, "bonus":2, "reach":116, "delay":.38, "perk":"Sweep foes on both sides"},
    {"key":"mower", "name":"Lawn Mower", "price":7500, "bonus":0, "reach":87, "delay":.15, "perk":"Hold CUT to mow at full speed"},
    {"key":"saber", "name":"Light Saber", "price":14000, "bonus":2, "reach":122, "delay":.23, "perk":"Cut through incoming flares"},
    {"key":"storm", "name":"Storm Blade", "price":17200, "bonus":5, "reach":110, "delay":.30, "perk":"Third hit sends a lightning wave"},
    {"key":"spring", "name":"Spring Hammer", "price":3900, "bonus":1, "reach":101, "delay":.40, "perk":"Finishers bounce foes away"},
    {"key":"claw", "name":"Alien Claw", "price":11200, "bonus":2, "reach":216, "delay":.39, "perk":"Retracts with a pull · plasma burst"},
    {"key":"frost", "name":"Frost Bell", "price":6900, "bonus":1, "reach":119, "delay":.39, "perk":"Chills the patrol for 2 seconds"},
    {"key":"sun", "name":"Sun Disc", "price":9900, "bonus":2, "reach":108, "delay":.34, "perk":"Orbit hits foes on both sides"},
    {"key":"fang", "name":"Blood Fang", "price":11300, "bonus":2, "reach":88, "delay":.27, "perk":"Finishers heal on a knockout"},
    {"key":"star", "name":"Starfall", "price":17800, "bonus":5, "reach":98, "delay":.35, "perk":"Third hit deals double damage"},
    {"key":"hook", "name":"Void Hook", "price":8500, "bonus":2, "reach":174, "delay":.35, "perk":"Pull scouts into your combo"},
    {"key":"parasol", "name":"Iron Parasol", "price":15400, "bonus":3, "reach":102, "delay":.34, "perk":"Blocks waves and flares on swing"},
    {"key":"ram", "name":"Meteor Ram", "price":19600, "bonus":7, "reach":106, "delay":.36, "perk":"Dash through foes to deal damage"},
    {"key":"prism", "name":"Prism Fan", "price":4600, "bonus":1, "reach":101, "delay":.31, "perk":"Fast strikes · extended stun"},
    {"key":"comet", "name":"Void Comet", "price":14600, "bonus":4, "reach":216, "delay":.39, "perk":"Third strike bursts in a wide arc"}
] + Data.ITEMS + Arsenal.ITEMS
# Pages use stable catalog slots. Originals and their two offshoots share page two.
# Pages five and six hold the 2.1.5 weapons; outfitter pieces use slots 200+.
const PAGES=[[0,1,2,3,4,5,6,7,8,17],[18,19,9,10,11,12,13,14,15,16],[20,21,22,23,24,25,26],[27,28,29,30,31,32,33,34,35,36],
    [37,38,39,40,41,42,43,44,45,46],[47,48,200,201,202,203,204,205,206,207]]
const LEGACY_PAIRS={"silicone":["spring","prism"],"glorp":["claw","comet"]}
const MIN_BOUNTY := 30
const MAX_BOUNTY := 100
# Keep rewards independent of visual effects, audio and the seeded wave generator.
var bounty_rng := RandomNumberGenerator.new()
var coins := 0
var owned := ["sword"]
var outfit:Array=[]
var equipped := 0
var endless_record:=0
var keep_record:=0
var records:Dictionary={}
var last_maps:Dictionary={}


var ahead: Dictionary={}

func clear_stage(route: int,number: int) -> void:
    var key:=str(route)
    var next:=int(records.get(key,0))+1
    if route==0 or number<next:
        complete(route,number)
        return
    # Stage rewards are independent of the next continuous checkpoint.
    if number>next:
        if route==5: grant_keep_rewards(number)
        elif route==7 and number>=10 and number<=39: grant_keep_rewards(number-9)
    if not ahead.has(key): ahead[key]=[]
    var wins: Array=ahead[key]
    if not wins.has(number): wins.append(number)
    while next in wins:
        wins.erase(next)
        complete(route,next)
        next+=1
    if wins.is_empty(): ahead.erase(key)

# The deepest continuous round cleared on any route gates the 2.1.5 armory.
func progress() -> int:
    var best:=0
    for key in records: best=maxi(best,int(records[key]))
    return best

static func entry(slot:int) -> Dictionary:
    return Arsenal.piece(slot) if Arsenal.is_outfit(slot) else ITEMS[slot]

func has(slot:int) -> bool:
    if Arsenal.is_outfit(slot): return outfit.has(Arsenal.piece(slot).key)
    return slot>=0 and slot<ITEMS.size() and owned.has(ITEMS[slot].key)

func locked(index:int) -> bool:
    if has(index): return false
    var gear:Dictionary=entry(index)
    return gear.get("unlock",0)>keep_record or gear.get("rank",0)>progress()

func lock_label(index:int) -> String:
    var gear:Dictionary=entry(index)
    if gear.get("unlock",0)>keep_record: return "Clear Keep %02d"%gear.unlock
    return "Reach round %d"%gear.rank

func complete(route:int,number:int) -> void:
    var key:=str(route)
    records[key]=maxi(records.get(key,0),number)
    if route==0: endless_record=maxi(endless_record,number)
    if route==5 or (route==7 and number>=10 and number<=39):
        keep_record=maxi(keep_record,number-9 if route==7 else number)
        grant_keep_rewards()

func grant_keep_rewards(just_cleared:int=0) -> void:
    for gear in Data.ITEMS:
        var stage:int=gear.unlock
        if stage<=0 or owned.has(gear.key): continue
        # Include ahead wins recorded by versions that delayed the item.
        if stage<=keep_record or stage==just_cleared or stage in ahead.get("5",[]) or (stage+9) in ahead.get("7",[]):
            owned.append(gear.key)

func bounty(kind:int) -> int:
    var amount:=MAX_BOUNTY if kind==3 else bounty_rng.randi_range(MIN_BOUNTY,MAX_BOUNTY)
    if outfit.has("hood"): amount+=amount/5
    return amount

func item() -> Dictionary:
    return ITEMS[equipped]

func purchase(index:int) -> bool:
    if Arsenal.is_outfit(index):
        var gear:Dictionary=Arsenal.piece(index)
        if outfit.has(gear.key) or locked(index) or gear.price>coins: return false
        coins-=gear.price
        outfit.append(gear.key)
        return true
    if index < 0 or index >= ITEMS.size() or locked(index): return false
    var entry:Dictionary = ITEMS[index]
    if not owned.has(entry.key):
        if entry.price > coins: return false
        coins -= entry.price
        owned.append(entry.key)
    equipped = index
    return true

func write_to(config:ConfigFile) -> void:
    config.set_value("routes","ahead",ahead.duplicate(true))
    config.set_value("routes","records",records.duplicate())
    config.set_value("routes","maps",last_maps.duplicate())
    config.set_value("shop","coins",coins)
    config.set_value("shop","owned",owned.duplicate())
    config.set_value("shop","equipped",item().key)
    if not outfit.is_empty(): config.set_value("shop","outfit",outfit.duplicate())

static func natural(value: Variant,fallback:=0) -> int:
    # Keep headroom for payouts, score increments and a next-stage lookup.
    const MAX_SAVED=9_000_000_000_000_000
    if value is String:
        if value.length()>18 or not value.is_valid_int(): return fallback
        value=int(value)
    if value is float and (not is_finite(value) or absf(value)>MAX_SAVED): return fallback
    if (value is int or value is float) and value<=MAX_SAVED:
        return maxi(0,int(value))
    return fallback

func restore(config:ConfigFile) -> void:
    var previous=config.get_value("routes","records",{})
    var maps=config.get_value("routes","maps",{})
    var wins=config.get_value("routes","ahead",{})
    ahead={}
    records={}
    last_maps={}
    for route in Routes.ROUTES.size():
        var key:=str(route)
        if previous is Dictionary and previous.has(key):
            var progress:=natural(previous[key])
            records[key]=progress if route==0 else mini(progress,Routes.length(route))
        if route>0 and wins is Dictionary and wins.get(key) is Array:
            for n in wins[key]:
                var stage:=natural(n)
                if stage>int(records.get(key,0))+1 and stage<=Routes.length(route):
                    if not ahead.has(key): ahead[key]=[]
                    if stage not in ahead[key]: ahead[key].append(stage)
        if maps is Dictionary and maps.get(key) is String and maps[key].length()<=80:
            last_maps[key]=maps[key]
    endless_record=records.get("0",0)
    keep_record=clampi(maxi(records.get("5",0),records.get("7",0)-9),0,30)
    coins=natural(config.get_value("shop","coins",0))
    var saved = config.get_value("shop","owned",[])
    var selected = config.get_value("shop","equipped","sword")
    owned = ["sword"]
    equipped = 0
    if not selected is String: selected="sword"
    if saved is Array:
        # The two prior releases used identical keys for different items. Give old
        # owners both, and retain the 1.4 selection. Never mutate the source ConfigFile.
        saved=saved.duplicate()
        for old_key in LEGACY_PAIRS:
            if saved.has(old_key):
                saved.append_array(LEGACY_PAIRS[old_key])
                if selected==old_key: selected=LEGACY_PAIRS[old_key][0]
        for i in range(1,ITEMS.size()):
            var key:String = ITEMS[i].key
            if saved.has(key):
                owned.append(key)
    grant_keep_rewards()
    outfit=[]
    var worn=config.get_value("shop","outfit",[])
    if worn is Array:
        for gear in Arsenal.OUTFIT:
            if worn.has(gear.key): outfit.append(gear.key)
    if owned.has(selected):
        for i in ITEMS.size():
            if ITEMS[i].key==selected:
                equipped=i
                break
