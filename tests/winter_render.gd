extends SceneTree
const M=preload("res://scripts/watch_model.gd")
const T=M.Trip
var g
var target:=""
var failed:=0
func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screens="):target=arg.trim_prefix("--screens=")
    call_deferred("run")
func ok(value:bool,label:String) -> void:
    if not value:
        failed+=1
        printerr("FAIL ",label)
func snap(label:String) -> void:
    g.queue_redraw()
    await RenderingServer.frame_post_draw
    if target!="": root.get_texture().get_image().save_png(target+"/"+label+".png")
func run() -> void:
    g=load("res://scenes/watch.tscn").instantiate()
    g.save_path="user://winter-qa-%d.cfg"%OS.get_process_id()
    root.add_child(g)
    await process_frame
    g.set_physics_process(false)
    if g.m.mode==M.Mode.PAUSE:g.toggle_pause()
    g.toggle_pause()
    g.overlay_tap(g.Winter.CHAPTER.get_center())
    ok(g.m.mode==M.Mode.ROUTES,"routes")
    await snap("campaigns")
    g.winter.choose(g,5)
    g.winter.start(g)
    ok(g.m.mode==M.Mode.PLAY and g.m.trip.route==5,"open Keep")
    g.winter.open(g,5)
    g.winter.choose(g,1)
    g.overlay_tap(g.Winter.ARCHIVE.get_center())
    ok(g.m.mode==M.Mode.GUIDE,"shared field guide")
    for section in g.guide.TABS.size():
        g.overlay_tap(g.guide.tab_rect(section).get_center())
        ok(g.guide.section==section and g.guide.leaf==0,"direct chapter navigation")
        for page in g.guide.pages():
            ok(g.guide.leaf==page,"next page")
            await snap("guide%d-%d"%[section,page])
            g.overlay_tap(g.guide.NEXT.get_center())
    g.overlay_tap(g.guide.PREV.get_center())
    ok(g.guide.section==9,"reverse wrap")
    g.overlay_tap(g.BACK.get_center())
    ok(g.m.mode==M.Mode.ROUTES,"back to campaigns")
    g.overlay_tap(g.Winter.NEXT.get_center())
    g.overlay_tap(g.Winter.START.get_center())
    ok(g.m.trip.map_index==1,"selection")
    g.inventory.complete(0,35)
    g.inventory.complete(5,30)
    g.inventory.coins=16000
    g.inventory.purchase(20)
    for route in range(1,7): g.inventory.complete(route,30)
    g.save_settings()
    for i in 55:
        if i>=45: g.reset_watch(7,54+i-45)
        else: g.reset_watch(4 if i<15 else 5,0 if i<15 else i-15,i if i<15 else 0)
        var m=g.m
        m.trip.arrival=0
        m.stage_time=5.25
        m.invuln=0
        m.x=444
        for j in 4:
            var id:int=m.trip.lineup[j]
            var e=m.spawn(m.wave[j],1 if j<2 else -1,id,true)
            e.x=[95,272,592,828][j]
            e.phase=j
            if j==3:
                e.gear=M.Gear.FIRST+i%6
                e.gear_turn=true
                e.state="tell"
                e.timer=.42
        m.attack()
        m.slash=m.swing_time*.5
        await snap("map%02d"%i)
    for pair in [[1,29],[2,29],[3,29],[5,4],[5,29]]:
        g.reset_watch(pair[0],pair[1],0)
        var m=g.m
        m.queue_index=m.wave.size()
        m.begin_intro()
        m.intro_left=1.75
        await snap("intro%d-%d"%pair)
        m.end_intro()
        m.invuln=0
        m.stage_time=7
        if m.trip.clock>=0:
            m.trip.tick(m,.02)
            await snap("clock")
            m.trip.seal=4
        else:
            var e=m.enemies.front()
            e.hp=1
            m.release_attack(e)
        await snap("boss%d-%d"%pair)
    g.reset_watch(6,0,0)
    g.m.stage_time=5
    g.m.invuln=0
    for i in 5:
        var id:int=[133,139,142,145,148][i]
        var e=g.m.spawn(T.entry(id).kind,1,id)
        e.x=[101,247,359,631,793][i]
        e.face=1 if i<=2 else -1
        if i in [0,3]: g.m.deal_hit(e,99,"lift")
    g.consume_events()
    g.m.enemies=g.m.enemies.filter(func(e):return e.hp>0)
    for i in 14:g.knockout.tick(1.0/60)
    await snap("blackthorn")
    for direction in [-1,1]:
        g.m.facing=direction
        for slot in [6]+range(20,37):
            g.inventory.equipped=slot
            g.m.slash_cd=0
            g.m.attack()
            g.m.slash=g.m.swing_time*.45
            await snap("gear%d-%d"%[direction,slot])
    g.m.mode=M.Mode.SUPPLY
    g.m.shop()
    for slot in [6,20,32]:
        g.inventory.equipped=slot
        g.focus_shop()
        g.shop_view.try_swing(g,slot)
        g.shop_view.tick(g,.18)
        await snap("shop%d"%slot)
    g.reset_watch(5,0)
    await snap("keep")
    g.pointer(0,Vector2(400,360),true)
    ok(g.m.trip.arrival==0,"skip")
    g.toggle_pause()
    g.overlay_tap(g.Winter.FX.get_center())
    g.overlay_tap(g.Winter.MOTION.get_center())
    ok(g.effects==0 and g.reduced,"settings")
    var path:String=g.save_path
    g.queue_free()
    await process_frame
    var other=load("res://scenes/watch.tscn").instantiate()
    other.save_path=path
    root.add_child(other)
    await process_frame
    ok(other.effects==0 and other.reduced and other.inventory.keep_record==30 and other.inventory.last_maps["1"]=="xmas_02","fresh scene restore")
    DirAccess.remove_absolute(path)
    print("Winter presentation: ",failed," failures")
    if failed==0:
        # Let the mixer release the freshly loaded scene through the same
        # bounded shutdown path as the in-game Return to camp button.
        other.return_to_camp()
        await create_timer(2.0).timeout
        printerr("FAIL return to camp timed out")
    quit(1)
