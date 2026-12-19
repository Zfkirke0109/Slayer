extends SceneTree
func _initialize():
    call_deferred("run")
func run():
    var g=load("res://scenes/watch.tscn").instantiate()
    g.save_path="user://stress-%d.cfg"%OS.get_process_id()
    root.add_child(g)
    g.set_physics_process(false)
    await process_frame
    g.m.start_stage(100)
    var bursts=[]
    var ticks=[]
    var peak=0
    for run_id in 17:
        g.knockout.reset_motion()
        g.pickups.clear()
        g.dust.clear()
        g.m.enemies.clear()
        for i in 6:
            var e=g.m.spawn(0,1,67+i)
            e.x=420+16*i
            g.m.deal_hit(e,500,"burst")
        var start=Time.get_ticks_usec()
        g.consume_events()
        bursts.append(Time.get_ticks_usec()-start)
        peak=max(peak,g.knockout.drops.size())
        start=Time.get_ticks_usec()
        for j in 90: g.knockout.tick(1./60)
        ticks.append(Time.get_ticks_usec()-start)
        await process_frame
    bursts.sort()
    ticks.sort()
    print("6 foes, R101, 17 runs | events median us ",bursts[8]," | 90 FX ticks median us ",ticks[8]," | peak live drops ",peak)
    g.commit_best()
    DirAccess.remove_absolute(g.save_path)
    g.return_to_camp()
