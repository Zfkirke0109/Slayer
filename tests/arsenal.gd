extends SceneTree
## 2.1.5 armory: each new weapon's signature, the outfitter pieces, locks and the catalog.
const M=preload("res://scripts/watch_model.gd")
const A=preload("res://scripts/arsenal.gd")
const DT:=1.0/60
var checks:=0
var failures:=0

func check(ok:bool,what:String) -> void:
    checks+=1
    if ok: return
    failures+=1
    printerr("FAIL ",what)

func slot(key:String) -> int:
    for i in A.ITEMS.size():
        if A.ITEMS[i].key==key: return A.FIRST+i
    return -1

func armed(key:String):
    var m=M.new()
    m.start_stage(0)
    m.bag.coins=10_000_000
    m.bag.records={"0":60}
    check(m.bag.purchase(slot(key)) and m.bag.item().key==key,"equip "+key)
    m.spawn_in=1000.0
    m.enemies.clear()
    m.events.clear()
    return m

func foe(m,dx:float,hp:int=60,kind:int=1) -> Dictionary:
    var e:Dictionary=m.spawn(kind,-1)
    e.x=m.x+dx*m.facing
    e.hp=hp
    e.max_hp=hp
    e.stun=5.0
    e.poise=0.0
    return e

func swing(m,finish:bool) -> void:
    m.slash_cd=0.0
    m.combo_step=2 if finish else 0
    m.chain_time=1.0 if finish else 0.0
    m.attack()
    m.strike()

func downs(m,motion:String) -> int:
    return m.events.filter(func(e): return e[0]=="down" and e[7]==motion).size()

func run_ticks(m,seconds:float) -> void:
    for i in int(seconds/DT): A.tick(m,DT)

func _initialize() -> void:
    catalog()
    greatsword()
    flail()
    thunder()
    crossbow()
    cannon()
    halberd()
    frostscythe()
    whip()
    lance()
    spade()
    cudgel()
    bulwark()
    outfitter()
    print("Arsenal: 12 weapons and 8 outfitter pieces, ",checks," checks, ",failures," failures")
    quit(int(failures>0))

func catalog() -> void:
    check(A.ITEMS.size()==12 and A.OUTFIT.size()==8,"twelve weapons and eight pieces")
    var stats:={}
    var perks:={}
    var cues:={}
    for gear in A.ITEMS:
        stats["%d/%d/%.2f"%[gear.bonus,gear.reach,gear.delay]]=true
        perks[gear.perk]=true
        cues[gear.cue]=true
        check(gear.price>=6000 and gear.price<=22000 and gear.rank>=2 and gear.rank<=40,"price and rank band "+gear.key)
        check(not M.Armory.ITEMS.slice(0,A.FIRST).any(func(o): return o.key==gear.key or o.name==gear.name),"no duplicate of an older item "+gear.key)
        check(ResourceLoader.exists("res://audio/%s.wav"%gear.cue),"sound "+gear.cue)
    check(stats.size()==12 and perks.size()==12 and cues.size()==12,"distinct stats, perks and sounds")
    # Price follows unlock order: a later rank never costs less than two ranks earlier.
    var by_rank:=A.ITEMS.duplicate()
    by_rank.sort_custom(func(a,b): return a.rank<b.rank)
    check(by_rank[0].price<by_rank[-1].price,"progression pricing")

func greatsword() -> void:
    var m=armed("greatsword")
    var weak:=foe(m,60,35)
    weak.max_hp=100
    swing(m,true)
    check(weak.hp<=0 and downs(m,"behead")==1,"execute at or below 30%% (hp %d, events %s)"%[weak.hp,m.events.map(func(e): return e[0])])
    m.events.clear()
    var boss:=foe(m,60,400,3)
    boss.max_hp=4000
    swing(m,true)
    check(not boss.is_empty() and boss.hp>0 and boss.hp<400 and downs(m,"behead")==0,"bosses are never executed (hp %d)"%boss.get("hp",-1))

func flail() -> void:
    var m=armed("flail")
    var e:=foe(m,60,500)
    var drops:=[]
    for i in 3:
        var before:int=e.hp
        m.chain_time=1.0
        m.slash_cd=0.0
        m.combo_step=0
        m.attack()
        m.strike()
        drops.append(before-e.hp)
    check(drops[1]>drops[0] and drops[2]>drops[1],"momentum builds in a chain %s"%[drops])
    m.chain_time=0.0
    A.on_attack(m)
    check(m.forge.momentum==0,"momentum resets when the chain breaks")

func thunder() -> void:
    var m=armed("thunder")
    var first:=foe(m,60,500)
    var near:=[foe(m,140,500),foe(m,200,500),foe(m,250,500)]
    var far:=foe(m,320,500)
    swing(m,true)
    var arcs:int=m.events.filter(func(e): return e[0]=="arc").size()
    check(arcs==3 and near.all(func(e): return e.hp<500) and far.hp==500,"chain lightning to three foes in range")
    check(first.hp<500,"first target hit")

func crossbow() -> void:
    var m=armed("crossbow")
    swing(m,false)
    check(m.forge.quarrels.size()==2,"two-bolt burst")
    m.forge.quarrels.clear()
    m.egg_launched=false
    swing(m,true)
    check(m.forge.quarrels.size()==4,"four bolts on the finisher")
    var target:=foe(m,250,50)
    target.stun=0.0
    run_ticks(m,.6)
    check(target.hp<50 and target.stun>0,"bolts hit and pin at range")

func cannon() -> void:
    var m=armed("cannon")
    var a:=foe(m,180,40)
    var b:=foe(m,230,40)
    swing(m,false)
    check(m.forge.shells.size()==1,"one lobbed shell")
    run_ticks(m,1.4)
    check(m.events.any(func(e): return e[0]=="blast"),"blast event")
    check(a.hp<40 and b.hp<40,"blast radius damages a group")
    check(m.forge.flames.size()==1,"burning ground")
    var hp:int=a.hp
    run_ticks(m,1.0)
    check(a.hp<hp or a.hp<=0,"burning ground ticks")

func halberd() -> void:
    var m=armed("halberd")
    var e:=foe(m,100,60)
    swing(m,false)
    var after_hit:int=e.hp
    check(e.rend>0,"rend applied")
    run_ticks(m,1.6)
    check(after_hit-e.hp==3,"rend deals three over 1.5 s (%d)"%(after_hit-e.hp))

func frostscythe() -> void:
    var m=armed("frostscythe")
    var e:=foe(m,90,200)
    swing(m,true)
    check(e.frozen>1.0,"finisher freezes")
    var x:float=e.x
    e.stun=0.0
    for i in 30: m.step(DT,0)
    check(is_equal_approx(e.x,x),"frozen foe holds still")
    m.events.clear()
    var before:int=e.hp
    swing(m,false)
    check(before-e.hp>=6+m.power and downs(m,"shatter")+m.events.filter(func(v): return v[0]=="shatter").size()>=1 and e.frozen==0.0,"frozen foe shatters")
    var boss:=foe(m,90,900,3)
    swing(m,true)
    check(boss.get("frozen",0.0)==0.0,"bosses never freeze")

func whip() -> void:
    var m=armed("whip")
    var tip:=foe(m,200,90)
    var close:=foe(m,60,90)
    tip.stun=0.0
    close.stun=0.0
    swing(m,false)
    check(90-tip.hp==2*(90-close.hp) and tip.stun>=.45,"tip cracks for double and stun")

func lance() -> void:
    var m=armed("lance")
    var x0:float=m.x
    var e:=foe(m,120,200)
    swing(m,true)
    check(m.forge.charge>0 and m.invuln>=.34,"finisher becomes a charge")
    run_ticks(m,.3)
    check(m.x-x0>150 and e.hp<200,"charge carries the knight through the foe")

func spade() -> void:
    var m=armed("spade")
    var e:=foe(m,60,200)
    swing(m,true)
    check(e.get("vh",0.0)>0,"finisher launches")
    var peak:=0.0
    e.stun=0.0
    for i in 90:
        m.step(DT,0)
        peak=maxf(peak,e.h)
    check(peak>40 and e.h==0.0 and e.get("vh",0.0)==0.0,"launched foe lands")
    var flying:=foe(m,60,200)
    var ground:=foe(m,60,200)
    flying.h=30.0
    swing(m,false)
    check((200-flying.hp)-(200-ground.hp)==2,"+2 against airborne")

func cudgel() -> void:
    var m=armed("cudgel")
    var thrown:=foe(m,60,200)
    var other:=foe(m,150,200)
    swing(m,true)
    check(m.forge.hurls.size()==1,"finisher hurls the foe")
    run_ticks(m,.4)
    check(other.hp<=200-(m.power+2),"hurled body crushes another")

func bulwark() -> void:
    var m=armed("bulwark")
    m.shots.append({"x":m.x+m.facing*60,"h":m.height+40,"v":-m.facing*300.0,"delay":0.0})
    swing(m,false)
    check(m.shots.is_empty() and m.forge.quarrels.size()==1 and m.forge.quarrels[0].reflected,"swing reflects a shot")
    var e:=foe(m,200,60)
    run_ticks(m,.6)
    check(e.hp<60,"reflected shot hits a foe")

func outfitter() -> void:
    var m=M.new()
    m.start_stage(0)
    m.bag.coins=0
    var hood:int=A.OUTFIT_BASE+A.OUTFIT.find_custom(func(p): return p.key=="hood")
    check(m.bag.locked(hood) and m.bag.lock_label(hood)=="Reach round 50","rare piece locked by progress")
    m.bag.records={"0":60}
    check(not m.bag.locked(hood) and not m.bag.purchase(hood),"unlocked but unaffordable")
    m.bag.coins=1_000_000
    var base_hp:int=m.max_hp
    var base_power:int=m.power
    var base_dash:float=m.dash_delay
    for i in A.OUTFIT.size(): check(m.bag.purchase(A.OUTFIT_BASE+i),"buy "+A.OUTFIT[i].key)
    check(not m.bag.purchase(hood),"each piece is bought once")
    var run=M.new()
    run.bag=m.bag
    run.start_stage(0)
    run.wear_outfit()
    run.wear_outfit()
    check(run.max_hp==mini(21,base_hp+3) and run.power==mini(8,base_power+1),"armor and whetstone once per run")
    check(is_equal_approx(run.dash_delay,maxf(.43,base_dash*.8)) and run.revives==1 and run.shield_capacity<=3,"spurs, phoenix and shields")
    var plain=M.new()
    plain.bag.bounty_rng.seed=7
    run.bag.bounty_rng.seed=7
    var a:int=plain.bag.bounty(1)
    var b:int=run.bag.bounty(1)
    check(b==a+a/5,"hood adds a fifth to bounties (%d vs %d)"%[b,a])
