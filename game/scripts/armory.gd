extends RefCounted
## Catalog order also indexes the painted item strip. Save stable keys across upgrades.
const Data=preload("res://scripts/havoc_data.gd")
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
] + Data.ITEMS
# Pages use stable catalog slots. Originals and their two offshoots share page two.
const PAGES=[[0,1,2,3,4,5,6,7,8,17],[18,19,9,10,11,12,13,14,15,16],[20,21,22,23,24,25,26],[27,28,29,30,31,32]]
const LEGACY_PAIRS={"silicone":["spring","prism"],"glorp":["claw","comet"]}
const MIN_BOUNTY := 30
const MAX_BOUNTY := 100
# Keep rewards independent of visual effects, audio and the seeded wave generator.
var bounty_rng := RandomNumberGenerator.new()
var coins := 0
var owned := ["sword"]
var equipped := 0
var endless_record:=0
var keep_record:=0
var records:Dictionary={}
var last_maps:Dictionary={}

func locked(index:int) -> bool:
    return ITEMS[index].get("unlock",0)>keep_record and not owned.has(ITEMS[index].key)

func complete(route:int,number:int) -> void:
    var key:=str(route)
    records[key]=maxi(records.get(key,0),number)
    if route==0: endless_record=maxi(endless_record,number)
    if route==5 or (route==7 and number>=10 and number<=39):
        keep_record=maxi(keep_record,number-9 if route==7 else number)
        for item in Data.ITEMS:
            if item.unlock>0 and item.unlock<=keep_record and not owned.has(item.key):
                owned.append(item.key)

func bounty(kind:int) -> int:
    if kind==3: return MAX_BOUNTY
    return bounty_rng.randi_range(MIN_BOUNTY,MAX_BOUNTY)

func item() -> Dictionary:
    return ITEMS[equipped]

func purchase(index:int) -> bool:
    if index < 0 or index >= ITEMS.size() or locked(index): return false
    var entry:Dictionary = ITEMS[index]
    if not owned.has(entry.key):
        if entry.price > coins: return false
        coins -= entry.price
        owned.append(entry.key)
    equipped = index
    return true

func write_to(config:ConfigFile) -> void:
    config.set_value("routes","records",records)
    config.set_value("routes","maps",last_maps)
    config.set_value("shop","coins",coins)
    config.set_value("shop","owned",owned.duplicate())
    config.set_value("shop","equipped",item().key)

func restore(config:ConfigFile) -> void:
    var previous=config.get_value("routes","records",{})
    var maps=config.get_value("routes","maps",{})
    if previous is Dictionary: records=previous.duplicate()
    if maps is Dictionary: last_maps=maps.duplicate()
    endless_record=maxi(0,int(records.get("0",0)))
    keep_record=clampi(maxi(int(records.get("5",0)),int(records.get("7",0))-9),0,30)
    coins = maxi(0, int(config.get_value("shop","coins",0)))
    var saved = config.get_value("shop","owned",[])
    var selected = config.get_value("shop","equipped","sword")
    owned = ["sword"]
    equipped = 0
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
                if selected == key: equipped = i
