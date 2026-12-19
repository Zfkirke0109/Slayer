extends RefCounted
## The 2.1.5 armory: twelve weapons (armory slots 37-48) and eight outfitter
## pieces. Saves store stable keys only. Never reorder either list: the order
## indexes rows of art/arsenal.png, and the slots follow the 2.1.4 catalog.
const Trip=preload("res://scripts/expedition.gd")
const FIRST:=37
const OUTFIT_BASE:=200
const ROW_OUTFIT:=12
# "rank" is the deepest continuous round cleared on any route. Owned items
# never lock again, so older saves keep everything they already bought.
const ITEMS=[
    {"key":"greatsword","name":"Executioner's Greatsword","price":16800,"bonus":9,"reach":128,"delay":.52,"rank":20,
        "perk":"Finishers execute weakened foes","cue":"cleave",
        "lore":"A square-ended blade made for the block. A finisher ends any patrol foe below a third of its vitality."},
    {"key":"flail","name":"Spiked Flail","price":9200,"bonus":2,"reach":118,"delay":.40,"rank":8,
        "perk":"Momentum: +1 damage per hit in a chain","cue":"rattle",
        "lore":"The ball gathers speed through a combo, up to four extra damage, and staggers even veterans."},
    {"key":"thunder","name":"Thunder Hammer","price":18400,"bonus":5,"reach":96,"delay":.46,"rank":30,
        "perk":"Finishers chain lightning to three foes","cue":"thunder",
        "lore":"Storm iron bound in silver. The third blow calls a bolt that leaps between nearby foes."},
    {"key":"crossbow","name":"Repeating Crossbow","price":12600,"bonus":0,"reach":300,"delay":.44,"rank":14,
        "perk":"Two-bolt bursts · four on the third shot","cue":"twang",
        "lore":"A lever-fed magazine. Each bolt stops in the first foe it meets and pins it briefly."},
    {"key":"cannon","name":"Dragonfire Cannon","price":19800,"bonus":4,"reach":330,"delay":.62,"rank":36,
        "perk":"Lobbed blast leaves burning ground","cue":"boom",
        "lore":"A brass hand cannon with a roaring muzzle. Each shell bursts on contact and sets the ground alight."},
    {"key":"halberd","name":"Serrated Halberd","price":13900,"bonus":3,"reach":150,"delay":.44,"rank":18,
        "perk":"Saw teeth rend for damage over time","cue":"rasp",
        "lore":"A long axe with a saw edge. Each hit rends for a second and a half, the finisher for three."},
    {"key":"frostscythe","name":"Frostbound Scythe","price":15600,"bonus":4,"reach":132,"delay":.40,"rank":24,
        "perk":"Finishers freeze · frozen foes shatter","cue":"shatter",
        "lore":"A blade of old ice. Its finisher freezes patrol foes solid. The next hit shatters them for six more."},
    {"key":"whip","name":"Chain Whip","price":7800,"bonus":1,"reach":226,"delay":.27,"rank":4,
        "perk":"Tip cracks deal double and stun","cue":"crack",
        "lore":"Forged links with a barbed tip. Keep your distance: only the last third of the chain cracks."},
    {"key":"lance","name":"Black Knight's Lance","price":21400,"bonus":5,"reach":140,"delay":.50,"rank":40,
        "perk":"Finishers become a jousting charge","cue":"charge",
        "lore":"The finisher charges across the field untouchable, skewering and carrying everything in the way."},
    {"key":"spade","name":"Gravedigger's Spade","price":6400,"bonus":1,"reach":104,"delay":.33,"rank":2,
        "perk":"Finishers launch foes · +2 against airborne","cue":"clank",
        "lore":"A dented spade. The finisher scoops patrol foes into the air, where every hit lands harder."},
    {"key":"cudgel","name":"Ogre's Cudgel","price":11800,"bonus":5,"reach":98,"delay":.47,"rank":12,
        "perk":"Finishers hurl foes into the patrol","cue":"thud",
        "lore":"A knotted club of nails. The finisher throws a patrol foe like a bowling ball through the line."},
    {"key":"bulwark","name":"Spiked Bulwark","price":10400,"bonus":2,"reach":90,"delay":.36,"rank":10,
        "perk":"Swings reflect projectiles back","cue":"clang",
        "lore":"An iron heater shield ringed with spikes. A swing returns flares and shots to the sender."},
]
# Permanent outfitter pieces. Their bonuses apply when a run starts and as soon
# as they are bought. The two rare pieces only unlock late in a campaign.
const OUTFIT=[
    {"key":"leather","name":"Boiled Leather","price":2400,"rank":0,"kind":"Armor","perk":"+1 max vitality",
        "lore":"Wax-hardened hide. The first armor a squire can afford."},
    {"key":"mail","name":"Blackened Mail","price":6800,"rank":10,"kind":"Armor","perk":"+2 max vitality",
        "lore":"Riveted rings, oiled black against the forest damp."},
    {"key":"kite","name":"Kite Shield","price":5600,"rank":6,"kind":"Shield","perk":"+1 shield each round",
        "lore":"A teal kite shield. It blocks one extra hit every round."},
    {"key":"tower","name":"Tower Shield","price":12200,"rank":22,"kind":"Shield","perk":"+1 shield each round",
        "lore":"A slab of riveted iron. Stacks with the kite shield."},
    {"key":"whetstone","name":"Dwarven Whetstone","price":9400,"rank":16,"kind":"Upgrade","perk":"+1 damage with every weapon",
        "lore":"A grey stone that keeps every edge and spike keen."},
    {"key":"spurs","name":"Gilded Spurs","price":7600,"rank":8,"kind":"Upgrade","perk":"Dash recovers 20% faster",
        "lore":"Gold rowels for a knight who never stands still."},
    {"key":"phoenix","name":"Phoenix Feather","price":26000,"rank":45,"kind":"Rare","perk":"One revival every run",
        "lore":"Still warm. When the knight falls, it burns once and lifts him back up."},
    {"key":"hood","name":"Executioner's Hood","price":30000,"rank":50,"kind":"Rare","perk":"+20% coin bounties",
        "lore":"The patrols pay more to be rid of whoever wears it."},
]

static func is_outfit(slot:int) -> bool:
    return slot>=OUTFIT_BASE and slot<OUTFIT_BASE+OUTFIT.size()

static func piece(slot:int) -> Dictionary:
    return OUTFIT[slot-OUTFIT_BASE]

static func row(slot:int) -> int:
    return ROW_OUTFIT+slot-OUTFIT_BASE if is_outfit(slot) else slot-FIRST

## Active projectiles, burning ground, thrown foes and the lance charge.
class Forge extends RefCounted:
    var quarrels:Array=[]
    var shells:Array=[]
    var flames:Array=[]
    var hurls:Array=[]
    var charge:=0.0
    var charge_hits:Dictionary={}
    var momentum:=0

    func disarm() -> void:
        quarrels.clear()
        shells.clear()
        flames.clear()
        hurls.clear()
        charge=0.0
        charge_hits.clear()

    func reset() -> void:
        disarm()
        momentum=0

static func key_of(m) -> String:
    return m.bag.item().key

# Called once per press, before the combo step advances. A lapsed chain
# resets the flail's momentum; a continuing chain keeps it through the cycle.
static func on_attack(m) -> void:
    if m.chain_time<=0.0: m.forge.momentum=0

static func strike(m,gear:Dictionary,finish:bool) -> void:
    var key:String=gear.key
    var amount:int=m.power+gear.bonus
    match key:
        "crossbow":
            if m.egg_launched: return
            m.egg_launched=true
            var count:=4 if finish else 2
            for i in count:
                var last:=i==count-1
                m.forge.quarrels.append({"x":m.x+m.facing*24,"h":m.height+46,"v":m.facing*760.0,
                    "delay":i*.07,"age":0.0,"life":gear.reach/760.0,"amount":amount+(m.finisher_bonus if finish and last else 0),
                    "pin":.3,"reflected":false})
            return
        "cannon":
            if m.egg_launched: return
            m.egg_launched=true
            m.forge.shells.append({"x":m.x+m.facing*30,"h":m.height+48,"v":m.facing*430.0,"vy":210.0,
                "age":0.0,"amount":amount+(m.finisher_bonus if finish else 0),"radius":110.0 if finish else 80.0,
                "burn":3.0 if finish else 2.0})
            m.emit_cue("boom",m.x+m.facing*40,m.height+48)
            return
        "lance":
            if finish:
                if m.egg_launched: return
                m.egg_launched=true
                m.forge.charge=.26
                m.forge.charge_hits.clear()
                m.invuln=maxf(m.invuln,.34)
                m.emit_cue("charge",m.x,m.height+40)
                return
        "bulwark":
            reflect(m,gear)
    melee(m,gear,finish)

static func reflect(m,gear:Dictionary) -> void:
    var kept:Array=[]
    for shot in m.shots:
        var distance:float=(shot.x-m.x)*m.facing
        if shot.delay<=0 and distance>=-12 and distance<=gear.reach+24 and absf(shot.h-m.height-40)<62:
            m.forge.quarrels.append({"x":shot.x,"h":shot.h,"v":-signf(shot.v)*maxf(absf(shot.v)*1.2,420),
                "delay":0.0,"age":0.0,"life":1.4,"amount":m.power+gear.bonus+2,"pin":.4,"reflected":true})
            m.emit_cue("parry",shot.x,shot.h)
        else:
            kept.append(shot)
    m.shots=kept

static func melee(m,gear:Dictionary,finish:bool) -> void:
    var key:String=gear.key
    var reach:float=gear.reach+(26 if finish else 0)
    var rear:=17.0
    var first:Dictionary={}
    var connected:=false
    for foe in m.enemies:
        var along:float=(foe.x-m.x)*m.facing
        if not Trip.valid(foe.profile) or foe.hp<=0 or m.hit_ids.has(foe.id) or along< -rear or along>reach: continue
        if absf(m.height+35.0-(foe.h+(56.0 if foe.kind==3 else 29.0)))>66.0: continue
        m.hit_ids[foe.id]=true
        connected=true
        var amount:int=m.power+gear.bonus+(m.finisher_bonus if finish else 0)
        var motion:="burst" if finish else ("lift" if m.combo_step==2 else "sweep")
        var stun:=.19
        var shove:=30.0 if finish else 15.0
        match key:
            "greatsword":
                shove+=20
                motion="behead" if finish else "sweep"
            "flail":
                amount+=m.forge.momentum+1
                motion="crush" if finish else "slam"
            "thunder":
                motion="shock" if finish else "slam"
            "halberd":
                foe.rend=maxf(foe.get("rend",0.0),3.0 if finish else 1.5)
                if not foe.has("rend_clock"): foe.rend_clock=0.0
                motion="rend"
            "frostscythe":
                if foe.get("frozen",0.0)>0:
                    amount+=6
                    foe.frozen=0.0
                    motion="shatter"
                    m.emit_cue("shatter",foe.x,foe.h+40)
                elif finish: motion="shatter"
            "whip":
                if along>=reach*.68:
                    amount*=2
                    stun=.45
                    motion="lift"
                    m.emit_cue("crack",foe.x,foe.h+44)
            "lance":
                motion="skewer"
            "spade":
                if foe.h>12: amount+=2
                motion="lift"
            "cudgel":
                shove+=30
                motion="crush" if finish else "slam"
            "bulwark":
                if finish: stun=.7
                motion="slam"
        if foe.kind!=3 and (foe.poise<=0 or key=="flail"):
            foe.x=clampf(foe.x+signf(foe.x-m.x)*shove,-22,982)
            foe.stun=maxf(foe.stun,stun)
            if foe.state=="tell": foe.state="chase"
            if m.stage>=9 and key!="flail": foe.poise=foe.stun+minf(2.4,.78+m.stage*.035)
        if first.is_empty(): first=foe
        var execute:bool=key=="greatsword" and finish and foe.kind!=3
        m.deal_hit(foe,amount,motion)
        if foe.hp<=0: continue
        if execute and foe.hp*10<=foe.max_hp*3:
            m.deal_hit(foe,foe.hp,"behead")
            continue
        if not finish or foe.kind==3: continue
        match key:
            "frostscythe":
                foe.frozen=1.4
                m.emit_cue("freeze",foe.x,foe.h+40)
            "spade":
                foe.vh=430.0
                foe.stun=maxf(foe.stun,.1)
            "cudgel":
                m.forge.hurls.append({"id":foe.id,"v":m.facing*560.0,"t":.34,"hits":{}})
                foe.stun=maxf(foe.stun,.6)
    if connected and key=="flail": m.forge.momentum=mini(3,m.forge.momentum+1)
    if finish and key=="thunder" and not first.is_empty(): chain(m,first)

# Lightning leaps from the first foe to the three nearest others in range.
static func chain(m,origin:Dictionary) -> void:
    var from:=Vector2(origin.x,origin.h+40)
    var targets:Array=m.enemies.filter(func(e): return e.hp>0 and e.id!=origin.id and Trip.valid(e.profile) and absf(e.x-origin.x)<230)
    targets.sort_custom(func(a,b): return absf(a.x-origin.x)<absf(b.x-origin.x))
    m.emit_cue("thunder",origin.x,origin.h+40)
    for e in targets.slice(0,3):
        var to:=Vector2(e.x,e.h+40)
        m.events.append(["arc",from.x,from.y,to.x,to.y])
        m.deal_hit(e,m.power+3,"shock")
        from=to

static func foe_by_id(m,id:int) -> Dictionary:
    for e in m.enemies:
        if e.id==id: return e
    return {}

static func tick(m,dt:float) -> void:
    var forge=m.forge
    if forge.charge>0:
        forge.charge=maxf(0,forge.charge-dt)
        m.x=clampf(m.x+m.facing*700*dt,32,928)
        var gear:Dictionary=m.bag.item()
        for foe in m.enemies:
            if foe.hp<=0 or forge.charge_hits.has(foe.id) or absf(foe.x-m.x)>46 or m.height>80: continue
            forge.charge_hits[foe.id]=true
            m.deal_hit(foe,m.power+gear.get("bonus",0)+m.finisher_bonus+3,"skewer")
            if foe.hp>0 and foe.kind!=3:
                foe.x=clampf(m.x+m.facing*42,-22,982)
                foe.stun=maxf(foe.stun,.4)
    for q in forge.quarrels:
        if q.delay>0:
            q.delay-=dt
            continue
        q.age+=dt
        q.x+=q.v*dt
        for foe in m.enemies:
            if foe.hp<=0 or not Trip.valid(foe.profile): continue
            if absf(foe.x-q.x)<24 and q.h>=foe.h+4 and q.h<=foe.h+(112.0 if foe.kind==3 else 86.0):
                m.deal_hit(foe,q.amount,"skewer")
                if foe.hp>0 and foe.kind!=3: foe.stun=maxf(foe.stun,q.pin)
                q.age=99.0
                break
    forge.quarrels=forge.quarrels.filter(func(q): return q.age<q.life and q.x>-30 and q.x<990)
    for s in forge.shells:
        s.age+=dt
        s.vy-=700*dt
        s.x+=s.v*dt
        s.h+=s.vy*dt
        var touched:bool=s.h<=0 or s.age>1.3 or s.x<8 or s.x>952
        for foe in m.enemies:
            if foe.hp>0 and absf(foe.x-s.x)<26 and s.h<=foe.h+(100.0 if foe.kind==3 else 76.0): touched=true
        if touched:
            s.age=99.0
            var x:float=clampf(s.x,20,940)
            m.events.append(["blast",x,maxf(0,s.h),s.radius])
            for foe in m.enemies:
                if foe.hp>0 and absf(foe.x-x)<s.radius: m.deal_hit(foe,s.amount,"burn")
            forge.flames.append({"x":x,"w":s.radius*.85,"life":s.burn,"clock":0.0,"age":0.0})
            if forge.flames.size()>4: forge.flames.pop_front()
    forge.shells=forge.shells.filter(func(s): return s.age<99.0)
    for f in forge.flames:
        f.life-=dt
        f.age+=dt
        f.clock+=dt
        if f.clock<.5: continue
        f.clock-=.5
        for foe in m.enemies:
            if foe.hp>0 and foe.h<20 and absf(foe.x-f.x)<f.w: m.deal_hit(foe,1,"burn")
    forge.flames=forge.flames.filter(func(f): return f.life>0)
    for hurl in forge.hurls:
        hurl.t-=dt
        var body:=foe_by_id(m,hurl.id)
        if body.is_empty() or body.hp<=0:
            hurl.t=0
            continue
        body.x=clampf(body.x+hurl.v*dt,-22,982)
        body.h=maxf(body.h,26.0*sin(PI*clampf(hurl.t/.34,0,1)))
        for other in m.enemies:
            if other.hp<=0 or other.id==hurl.id or hurl.hits.has(other.id) or absf(other.x-body.x)>40: continue
            hurl.hits[other.id]=true
            m.deal_hit(other,m.power+2,"crush")
            if other.hp>0 and other.kind!=3:
                other.stun=maxf(other.stun,.5)
                other.x=clampf(other.x+signf(hurl.v)*36,-22,982)
        if body.x<=-20 or body.x>=980:
            m.deal_hit(body,2,"crush")
            hurl.t=0
    forge.hurls=forge.hurls.filter(func(h): return h.t>0)
    # Rending wounds tick twice a second on any foe, from any source.
    for foe in m.enemies:
        if foe.get("rend",0.0)<=0 or foe.hp<=0: continue
        foe.rend=maxf(0,foe.rend-dt)
        foe.rend_clock+=dt
        if foe.rend_clock>=.5:
            foe.rend_clock-=.5
            m.deal_hit(foe,1,"rend")

# Permanent outfitter bonuses for a new model or a newly bought piece.
static func wear(m,key:String) -> void:
    match key:
        "leather":
            m.max_hp=mini(21,m.max_hp+1)
            m.hp=mini(m.max_hp,m.hp+1)
        "mail":
            m.max_hp=mini(21,m.max_hp+2)
            m.hp=mini(m.max_hp,m.hp+2)
        "kite","tower":
            # Same ceiling as the Aegis upgrade: three blocked hits per round.
            m.shield_capacity=mini(3,m.shield_capacity+1)
            m.shield=mini(m.shield_capacity,m.shield+1)
        "whetstone": m.power=mini(8,m.power+1)
        "spurs": m.dash_delay=maxf(.43,m.dash_delay*.8)
        "phoenix": m.revives=mini(2,m.revives+1)
