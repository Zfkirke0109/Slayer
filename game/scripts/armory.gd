extends RefCounted
## Catalog order also indexes the painted item strip. Save stable keys across upgrades.
const ITEMS = [
    {"key":"sword", "name":"Knight Sword", "price":0, "bonus":0, "reach":96, "delay":.27, "perk":"Balanced three-hit combo"},
    {"key":"dagger", "name":"Twin Fangs", "price":30, "bonus":0, "reach":68, "delay":.14, "perk":"Double blades · rapid strikes"},
    {"key":"axe", "name":"Battle Axe", "price":45, "bonus":2, "reach":92, "delay":.44, "perk":"Heavy hits · extra knockback"},
    {"key":"pike", "name":"Ember Pike", "price":55, "bonus":1, "reach":153, "delay":.37, "perk":"Thrust through a whole line"},
    {"key":"hammer", "name":"Quake Maul", "price":65, "bonus":3, "reach":85, "delay":.53, "perk":"Finishers hit both sides"},
    {"key":"scythe", "name":"Moon Scythe", "price":80, "bonus":1, "reach":116, "delay":.34, "perk":"Sweep foes on both sides"},
    {"key":"mower", "name":"Lawn Mower", "price":75, "bonus":0, "reach":87, "delay":.12, "perk":"Hold CUT to mow at full speed"},
    {"key":"saber", "name":"Light Saber", "price":110, "bonus":1, "reach":122, "delay":.20, "perk":"Cut through incoming flares"},
    {"key":"storm", "name":"Storm Blade", "price":135, "bonus":2, "reach":110, "delay":.29, "perk":"Third hit sends a lightning wave"}
]
const BOUNTY = [10, 15, 18, 60]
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
