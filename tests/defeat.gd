extends SceneTree
const M=preload("res://scripts/watch_model.gd")
const Fall=preload("res://scripts/knockdown.gd")
const DT=1.0/60
const MOTIONS=["low","sweep","lift","slam","burst"]
var failures:=0
var checks:=0
var target:=""
var g

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screens="): target=arg.trim_prefix("--screens=")
    call_deferred("run")

func check(ok:bool,message:String) -> void:
    checks+=1
    if ok: return
    failures+=1
    if failures<12: printerr("FAIL ",message)

func snap(label:String) -> void:
    if target=="": return
    g.queue_redraw()
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    check(img!=null and img.save_png(target+"/"+label+".png")==OK,label)

func defeat(id:int,x:float,altitude:float,style:String) -> void:
    var face:int=-1 if x>g.m.x else 1
    var kind:int=M.Trip.entry(id).kind if id>=25 else (3 if id in M.Captains.ORDER else 0)
    var foe=g.m.spawn(kind,face,id)
    foe.x=x
    foe.h=altitude
    var kills:int=g.m.kills
    var coins:int=g.inventory.coins
    g.m.deal_hit(foe,foe.hp,style)
    g.m.deal_hit(foe,100,style)
    g.consume_events()
    check(g.m.kills==kills+1 and g.inventory.coins>coins and g.pickups.size()==1,"one hit credit")
    g.pickups.clear()
    g.dust.clear()
    g.m.enemies.clear()

func adult_profiles() -> void:
    var fx=g.knockout
    var total:=0
    for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
        if M.Trip.material(id)!="adult": continue
        total+=1
        for mode in [2,1,0]:
            g.effects=mode
            fx.intensity=mode
            for reduced in [false,true]:
                g.reduced=reduced
                g.winter.clear_reactions()
                fx.reset_motion()
                defeat(id,-18 if id%2 else 980,float((id%4)*32),MOTIONS[id%5])
                if mode==0:
                    check(fx.pieces.is_empty() and fx.drops.is_empty() and fx.splashes.is_empty(),"FX Off")
                    check(g.winter.knockdowns.size()==1 and g.winter.knockdowns[0].still,"static pose with FX Off")
                    continue
                check(fx.pieces.size()==8 and g.winter.knockdowns.is_empty(),"all layers for adult %d / FX %d"%[id,mode])
                check(not fx.drops.is_empty() and not fx.splashes.is_empty(),"visible impact %d"%id)
                if mode==1 or reduced: check(fx.ribbons.is_empty(),"simplified effects")
                for tick in 180: fx.tick(DT)
                check(fx.moving==0 and fx.drops.is_empty(),"settled %d"%id)
                for part in fx.pieces:
                    check(part.rest and part.p.is_finite() and part.p.x>=18 and part.p.x<=942,"rest in bounds")
    check(total==129,"all adult profiles")
    fx.reset_motion()
    g.effects=2
    fx.intensity=2
    g.reduced=false
    g.winter.clear_reactions()
    # A new event must still be visible after earlier attacks have filled the pools.
    fx.palette=fx.REDS
    for n in fx.MAX_MARKS: fx.pool(55,408,3,0)
    fx.palette=fx.AMBER
    for n in fx.COMIC_LIMIT: fx.pool(55,410,2,0)
    for i in 16:
        defeat(15+i%5,120+i*44,0,"burst")
        var x:=120+i*44
        check(fx.drops.any(func(d): return d.p.x==x),"fresh spray during group attack")
        check(fx.ribbons.any(func(r): return r.p.x==x),"fresh trail during group attack")
        check(fx.splashes.any(func(d): return d.p.x==x and d.r>=12),"fresh primary mark during group attack")
        check(fx.splashes.size()<=fx.MAX_MARKS+fx.COMIC_LIMIT,"bounded ground marks")
        check(fx.drops.size()<=fx.MAX_DROPS and fx.ribbons.size()<=fx.MAX_RIBBONS,"bounded group attack")
    fx.reset_motion()
    defeat(52,640,0,"sweep")
    g.m.mode=M.Mode.LOST
    for tick in 80: g._physics_process(DT)
    g.m.mode=M.Mode.PLAY
    check(g.winter.knockdowns.size()==1 and g.winter.knockdowns[0].profile==52,"relic remains on ground")
    check(not g.winter.knockdowns.is_empty() and g.winter.knockdowns[0].age==Fall.DURATION,"last impact settles after player defeat")
    check(fx.pieces.is_empty() and fx.drops.is_empty(),"relic is not a combatant with blood")
    check(g.m.spawn(3,1,M.Trip.CHERUB).is_empty(),"timed challenge stays noncombat")
    g.winter.clear_reactions()
    # The room transition must not clear the final hit while it is still airborne.
    g.m.start_stage(2)
    g.m.queue_index=g.m.wave.size()-3
    g.m.spawn_in=0
    defeat(15,640,80,"lift")
    for tick in floori(M.FINISH_HOLD/DT):
        g.m.step(DT,0)
        fx.tick(DT)
    check(not g.m.command_post and g.m.spawn_in>0,"hold the room until the last tick")
    check(fx.pieces.size()==8 and fx.pieces.all(func(p): return p.bounces>0),"land before command post")
    g.m.step(DT,0)
    g.consume_events()
    check(g.m.command_post and g.knockout==g.post_floor,"command post still starts")
    g.clear_round()
    g.m.start_stage(0)
    g.m.spawn_in=100

func render_roster() -> void:
    if target=="": return
    for mode in [1,2]:
        g.effects=mode
        g.knockout.intensity=mode
        var slot:=0
        for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
            if not M.Trip.valid(id): continue
            defeat(id,80+slot*160,0,MOTIONS[id%5])
            slot+=1
            if slot<6 and id!=M.Trip.FIRST+M.Trip.D.ACTORS.size()-1: continue
            for tick in 110:
                g.winter.tick(g,DT)
                g.knockout.tick(DT)
                if tick in [10,109]: await snap("roster%d_%03d_%03d"%[mode,id,tick])
            g.knockout.reset_motion()
            g.winter.clear_reactions()
            slot=0

func run() -> void:
    g=load("res://scenes/watch.tscn").instantiate()
    g.save_path="user://defeat-%d.cfg"%OS.get_process_id()
    root.add_child(g)
    g.set_physics_process(false)
    g.m.x=475
    g.m.stage_time=8
    g.m.spawn_in=100
    adult_profiles()
    await render_roster()
    g.winter.clear()
    var total:=0
    for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
        if M.Trip.material(id)!="scout": continue
        total+=1
        for mode in [2,1,0]:
            g.effects=mode
            g.knockout.intensity=mode
            for reduced in [false,true]:
                g.reduced=reduced
                g.winter.clear_reactions()
                var height:=float(id%3)*38.0
                var x:=4.0 if id%2 else 957.0
                defeat(id,x,height,["low","sweep","lift","slam","burst"][id%5])
                check(g.knockout.drops.is_empty() and g.knockout.pieces.is_empty(),"intact scout")
                check(g.winter.knockdowns.size()==1,"one pose for each Scout")
                if g.winter.knockdowns.is_empty(): continue
                var fall:Fall=g.winter.knockdowns[0]
                if reduced or mode==0: check(fall.center==fall.landing,"reduced pose")
                else: check(is_equal_approx(fall.center.y+fall.pivot,M.GROUND-height),"start at hit height")
                for i in 80:
                    g.winter.tick(g,DT)
                    if i in [0,9,18]: check(fall.center.x>=60*fall.size and fall.center.x<=960-60*fall.size,"arc in bounds")
                check(fall.center==fall.landing and is_equal_approx(absf(fall.rotation),PI/2),"resting on ground")
                check(fall.center.x>=60*fall.size and fall.center.x<=960-60*fall.size,"edges")
                g.winter.tick(g,15)
                check(g.winter.knockdowns.has(fall) and fall.center==fall.landing,"no walk cycle or timeout")
    check(total==120,"all scout profiles")
    g.winter.clear_reactions()
    g.effects=2
    g.knockout.intensity=2
    g.reduced=false
    var i:=0
    for id in [0,140,206,171,240,249]:
        defeat(id,[24,193,339,615,766,931][i],float(i%2)*43.0,["sweep","slam","lift"][i%3])
        i+=1
    await snap("start")
    for tick in 80:
        g.winter.tick(g,DT)
        if tick in [9,24,37,79]: await snap("fall%d"%tick)
    for j in 24:
        defeat(206,300,0,"low")
        g.winter.tick(g,1.2)
    check(g.winter.knockdowns.size()<=7,"overlapping groups bounded")
    g.clear_round()
    check(g.winter.knockdowns.is_empty(),"clear after stage")
    defeat(247,380,0,"lift")
    g.winter.tick(g,.10)
    g.reduced=true
    g.winter.tick(g,.02)
    var fixed:Fall=g.winter.knockdowns[0]
    check(fixed.still and fixed.center==fixed.landing,"motion toggle settles immediately")
    g.m.events.append(["post"])
    g.consume_events()
    check(g.winter.knockdowns.is_empty(),"command post clears the previous encounter")
    # Require stable instance IDs on every draw through a seven-atlas set.
    var ids:={}
    for frame in [10,11,12,13,65,66]:
        for key in 7:
            var rid:int=g.winter.sheet(key,frame).get_instance_id()
            if frame==10: ids[key]=rid
            check(ids[key]==rid,"visible atlas was evicted")
    if target!="":
        g.guide.open(g)
        for section in [2,3,7,8,9]:
            g.guide.select(g,section)
            g.queue_redraw()
            await RenderingServer.frame_post_draw
        g.guide.back(g)
        for key in 7:
            check(g.winter.sheet(key,200).get_instance_id()==ids[key],"guide displaced combat atlas")
    g.winter.sheet(1,201)
    g.winter.sheet(1,202)
    check(g.winter.sheets.size()==6,"trim idle atlases")
    g.commit_best()
    DirAccess.remove_absolute(g.save_path)
    print("Defeat ",total," Scouts, 129 adults, 1 relic and 1 timed challenge, ",checks," checks, ",failures," failures")
    if failures==0: g.return_to_camp()
    else: quit(1)
