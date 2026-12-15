extends RefCounted
## Catalog order also indexes the painted item strip. Save stable keys across upgrades.
const ITEMS = [
    {"key":"sword", "name":"Knight Sword", "price":0, "bonus":0, "reach":96, "delay":.27, "perk":"Balanced three-hit combo"},
    {"key":"dagger", "name":"Twin Fangs", "price":3000, "bonus":0, "reach":68, "delay":.14, "perk":"Double blades · rapid strikes"},
    {"key":"axe", "name":"Battle Axe", "price":4500, "bonus":2, "reach":92, "delay":.44, "perk":"Heavy hits · extra knockback"},
    {"key":"pike", "name":"Ember Pike", "price":5500, "bonus":1, "reach":153, "delay":.37, "perk":"Thrust through a whole line"},
    {"key":"hammer", "name":"Quake Maul", "price":6500, "bonus":3, "reach":85, "delay":.53, "perk":"Finishers hit both sides"},
    {"key":"scythe", "name":"Moon Scythe", "price":8000, "bonus":1, "reach":116, "delay":.34, "perk":"Sweep foes on both sides"},
    {"key":"mower", "name":"Lawn Mower", "price":7500, "bonus":0, "reach":87, "delay":.12, "perk":"Hold CUT to mow at full speed"},
    {"key":"saber", "name":"Light Saber", "price":11000, "bonus":1, "reach":122, "delay":.20, "perk":"Cut through incoming flares"},
    {"key":"storm", "name":"Storm Blade", "price":13500, "bonus":2, "reach":110, "delay":.29, "perk":"Third hit sends a lightning wave"},
    {"key":"silicone", "name":"Silicone Dildo", "price":2000, "bonus":1, "reach":101, "delay":.27, "perk":"Bouncy hits stun for longer"},
    {"key":"glorp", "name":"G'lorp", "price":9000, "bonus":1, "reach":216, "delay":.39, "perk":"Stretches · drops burst eggs"},
    {"key":"frost", "name":"Frost Bell", "price":5400, "bonus":1, "reach":119, "delay":.36, "perk":"Chills the patrol for 2 seconds"},
    {"key":"sun", "name":"Sun Disc", "price":7400, "bonus":1, "reach":108, "delay":.31, "perk":"Orbit hits foes on both sides"},
    {"key":"fang", "name":"Blood Fang", "price":8400, "bonus":1, "reach":88, "delay":.24, "perk":"Finishers heal on a knockout"},
    {"key":"star", "name":"Starfall", "price":10500, "bonus":2, "reach":98, "delay":.34, "perk":"Third hit deals double damage"},
    {"key":"hook", "name":"Void Hook", "price":6800, "bonus":1, "reach":174, "delay":.35, "perk":"Pull scouts into your combo"},
    {"key":"parasol", "name":"Iron Parasol", "price":12200, "bonus":1, "reach":102, "delay":.32, "perk":"Blocks waves and flares on swing"},
    {"key":"ram", "name":"Meteor Ram", "price":14500, "bonus":2, "reach":106, "delay":.38, "perk":"Dash through foes to deal damage"}
]
const BOUNTY = [5, 7, 9, 30]
var coins := 0
var owned := ["sword"]
var equipped := 0

func item() -> Dictionary:
    return ITEMS[equipped]

func purchase(index:int) -> bool:
    if index < 0 or index >= ITEMS.size(): return false
    var entry:Dictionary = ITEMS[index]
    if not owned.has(entry.key):
        if entry.price > coins: return false
        coins -= entry.price
        owned.append(entry.key)
    equipped = index
    return true

func write_to(config:ConfigFile) -> void:
    config.set_value("shop","coins",coins)
    config.set_value("shop","owned",owned.duplicate())
    config.set_value("shop","equipped",item().key)

func restore(config:ConfigFile) -> void:
    coins = maxi(0, int(config.get_value("shop","coins",0)))
    var saved = config.get_value("shop","owned",[])
    var selected = config.get_value("shop","equipped","sword")
    owned = ["sword"]
    equipped = 0
    if saved is Array:
        for i in range(1,ITEMS.size()):
            var key:String = ITEMS[i].key
            if saved.has(key):
                owned.append(key)
                if selected == key: equipped = i
