extends SceneTree
const M=preload("res://scripts/watch_model.gd")
const T=M.Trip
const D=T.D
var count:=0
var failures:=0
func ok(b:bool,s:String) -> void:
    count+=1
    if not b:
        failures+=1
        if failures<20: printerr(s)

func _initialize() -> void:
    var keys:={}
    for group in [D.ACTORS,D.LEVELS,D.ITEMS]:
        for item in group:
            var key:String=item.get("id",item.get("key",""))
            ok(key!="" and not keys.has(key),"nonunique ID "+key)
            keys[key]=true
    ok(D.ACTORS.size()==226 and D.LEVELS.size()==55 and D.ITEMS.size()==17,"counts")
    for i in 3:
        var season:Array=D.ACTORS.slice(14*i,14*i+14)
        ok(season.filter(func(a):return a.kind==3).size()==4,"boss count")
    var seen:={}
    var stages:={}
    var equipment:={}
    var bag=M.Armory.new()
    ok(not bag.purchase(21),"keep lock")
    ok(M.new().to_chapter(5,0),"direct Keep access")
    bag.complete(0,35)
    for r in range(1,7):
        var m=M.new()
        m.bag=bag
        ok(m.to_chapter(r,0),"start chapter")
        for n in 30:
            if n>0: m.start_stage(n)
            var expected:bool=n%5==4 if r==5 else ((n%10==9 or n in T.RIVER_ROUNDS or n in T.RELAY_ROUNDS) if r==6 else n+1 in T.MILESTONES)
            ok((m.boss_profile>=0)==expected,"schedule %d/%d"%[r,n])
            if m.trip.map_index>=0:
                stages[m.trip.map_index]=true
                for ledge in m.trip.ledges():
                    ok(ledge[0]>=0 and ledge[0]+ledge[1]<=960 and ledge[2]<109,"reachable ledge")
                    m.x=ledge[0]+10
                    m.trip.arrival=0
                    m.height=ledge[2]+.5
                    m.vy=-60
                    m.step(1.0/60,0)
                    ok(m.height==ledge[2] and m.grounded(),"platform collision")
            var resolved:=false
            m.trip.arrival=0
            for step in 600:
                m.spawn_in=0
                if m.intro_left>0: m.end_intro()
                if m.trip.clock>=0:
                    var kills:int=m.kills
                    var before:int=bag.coins
                    ok(m.enemies.is_empty() and m.spawn(3,1,66).is_empty(),"no cherub target")
                    var phantom={"profile":66,"hp":1}
                    m.deal_hit(phantom,99)
                    ok(phantom.hp==1,"no damage")
                    m.attack()
                    ok(m.slash==0,"objective only")
                    for pos in m.trip.seals:
                        m.x=pos
                        m.height=0
                        m.vy=0
                        m.step(1.0/60,0)
                    ok(m.kills==kills and bag.coins==before+100 and m.trip.raid_done,"resolve without kill")
                    resolved=true
                    seen[66]=true
                for e in m.enemies:
                    seen[e.profile]=true
                    if e.gear>=0:
                        equipment[e.gear]=true
                        ok(e.kind!=3 and e.gear not in [18,19] and (e.gear<37 or (e.gear>=M.Gear.FIRST and e.gear<M.Gear.FIRST+M.Gear.TROPHIES.size())),"legal gear")
                    m.deal_hit(e,999)
                m.step(1.0/60,0)
                m.events.clear()
                if m.mode==M.Mode.SHOP: break
            ok(resolved==(m.boss_profile==66),"clock finale")
            ok(m.mode==M.Mode.SHOP,"finish route %d round %d"%[r,n+1])
            ok(bag.records[str(r)]==n+1,"clear save")
            if r==5:
                for row in D.ITEMS.slice(1):
                    ok(bag.owned.has(row.key)==(row.unlock>0 and row.unlock<=n+1),"stage unlock")
    for i in range(25,170)+range(171,251): ok(seen.has(i),"unreachable actor "+str(i))
    ok(stages.size()==55,"map rotation")
    for i in range(M.Gear.FIRST,M.Gear.FIRST+6): ok(equipment.has(i),"missing exclusive "+str(i))
    for id in range(25,251):
        if id==66: continue
        var m=M.new()
        m.start_stage(0)
        m.spawn_in=1000
        m.hp=1000
        var a=T.entry(id)
        var e=m.spawn(a.kind,1,id)
        for phase in (3 if e.kind==3 else 1):
            for beat in 2:
                e.hp=[e.max_hp,e.max_hp*.55,1][phase]
                e.x=m.x-18
                e.state="chase"
                m.advance_foe(e,.016)
                ok(e.state=="tell","tell "+a.name)
                for t in 100:
                    m.advance_foe(e,.016)
                    if e.state=="recover": break
                ok(e.state=="recover" and e.timer>0,"release "+a.name)
                m.advance_foe(e,3)
                ok(e.state=="chase","recover "+a.name)
    for id in equipment:
        var m=M.new()
        m.start_stage(0)
        var e=m.spawn(1,1)
        e.x=404
        e.gear=id
        e.gear_turn=true
        m.advance_foe(e,.01)
        ok(e.state=="tell" and M.Gear.label(id)!="" and M.Gear.cue(id)!="","equipment cue")
        m.advance_foe(e,1)
        ok(not e.gear_turn and (not m.shots.is_empty() or not m.trip.zones.is_empty()),"armed release")
    for slot in range(20,37):
        var m=M.new()
        m.bag=bag
        bag.coins=30000
        ok(bag.purchase(slot),"equip")
        m.start_stage(0)
        var e=m.spawn(3,1,17)
        e.x=533
        m.attack()
        for t in 18: m.step(1.0/60,0)
        ok(e.hp<e.max_hp,"new gear lands "+str(slot))
    var data:=ConfigFile.new()
    bag.write_to(data)
    var restored=M.Armory.new()
    restored.restore(data)
    ok(restored.records==bag.records and restored.keep_record==30 and restored.endless_record==35 and restored.equipped==36,"restore")
    for intensity in 3:
        var fx=preload("res://scripts/knockout.gd").new()
        fx.intensity=intensity
        var rng=RandomNumberGenerator.new()
        fx.burst(332,66,1,1,1,"burst",0,rng)
        ok(fx.pieces.is_empty() and fx.drops.is_empty(),"noncombat puzzle")
        for id in [52,38,15,17,18,19,37]:
            fx.burst(332,id,1,1,1,"burst",0,rng)
        ok(fx.pieces.size()==[0,48,48][intensity],"living cast")
        for id in [141,67,28]:
            fx.burst(400,id,1,1,1,"lift",0,rng)
        ok(fx.pieces.size()==[0,72,72][intensity],"intensity")
        for t in 220: fx.tick(1.0/60)
        ok(fx.moving==0 and fx.drops.is_empty(),"no stale motion")
    print("Havoc: %d checks, %d failures, %d maps, %d enemy items."%[count,failures,stages.size(),equipment.size()])
    quit(int(failures!=0))
