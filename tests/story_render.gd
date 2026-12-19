extends SceneTree
## Exercise campaign navigation, live specials, every stage and the epilogue.
const M=preload("res://scripts/watch_model.gd")
const E=M.Endless
var game
var target:=""
var failures:=0

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screens="): target=arg.trim_prefix("--screens=")
    call_deferred("run")

func check(test:bool,message:String) -> void:
    if not test:
        failures+=1
        printerr("FAIL ",message)

func tap(p:Vector2) -> void:
    game.pointer(0,p,true)
    game.pointer(0,p,false)

func frame(label:="") -> void:
    game.queue_redraw()
    await RenderingServer.frame_post_draw
    if label!="" and target!="":
        var img=root.get_texture().get_image()
        check(img!=null and img.save_png(target+"/"+label+".png")==OK,"capture "+label)

func run() -> void:
    game=load("res://scenes/watch.tscn").instantiate()
    game.save_path="user://campaign-render-%d.cfg"%OS.get_process_id()
    root.add_child(game)
    await process_frame
    game.set_physics_process(false)
    var w=game.winter
    var v=game.Winter
    var story=M.Trip.Story
    w.open(game,7,true)
    await frame("new")
    tap(v.NEXT.get_center())
    tap(v.START.get_center())
    check(game.m.mode==M.Mode.PLAY and game.m.stage==1,"direct stage selection")
    w.open(game,7,true)
    tap(v.StoryView.CHAPTER_NEXT.get_center())
    check(w.replay==4,"chapter tap")
    await frame("chapter")
    tap(v.StoryView.CHAPTER_PREV.get_center())
    tap(v.START.get_center())
    check(game.m.trip.route==7 and game.m.stage==0,"new story")
    tap(Vector2(500,404))
    check(game.m.trip.arrival==0,"arrival skip")
    game.toggle_pause()
    tap(v.CHAPTER.get_center())
    tap(v.CLOSE.get_center())
    check(game.m.mode==M.Mode.PAUSE,"return to pause")
    game.toggle_pause()
    game.inventory.complete(7,63)
    w.open(game,7)
    check(w.replay==63,"resume at newest stage")
    tap(v.StoryView.point(61))
    check(w.replay==61,"path selection")
    tap(v.ARCHIVE.get_center())
    game.guide.select(game,1)
    await frame("guide-boss")
    game.guide.select(game,7)
    await frame("guide-ranged")
    tap(game.BACK.get_center())
    var arts:=0
    for n in 64:
        w.open(game,7)
        w.replay=n
        if n in [11,23,41,53,58,63]: await frame("path%02d"%n)
        tap(v.START.get_center())
        var m=game.m
        check(m.stage==n and m.trip.route==7,"start stage")
        m.trip.arrival=1.42
        await frame("intro%02d"%n)
        m.trip.arrival=0
        m.stage_time=9
        m.invuln=100
        m.queue_index=m.wave.size()
        if m.boss_profile<0: continue
        m.stage_kills=m.queue_index-1
        m.begin_intro()
        game.consume_events()
        m.intro_left=2.15
        await frame("face%02d"%n)
        m.end_intro()
        game.consume_events()
        if m.trip.clock>=0:
            for i in 3:
                m.x=m.trip.seals[i]
                m.step(1.0/60,0)
            await frame("seals")
            continue
        var boss=m.enemies.front()
        for i in 32: m.step(1.0/60,0)
        check(boss.state=="special","boss opening "+str(boss.profile))
        await frame("art%03d"%boss.profile)
        for i in 50: m.step(1.0/60,0)
        game.consume_events()
        await frame("release%03d"%boss.profile)
        arts+=1
    var last=game.m
    check(arts==39,"every special rendered")
    var chief=last.enemies.front()
    check(chief.profile==250,"last chieftain")
    if chief.ward>0:
        last.deal_hit(chief,5000)
        check(chief.hp>0 and chief.ward==0,"ward takes first strike")
    last.deal_hit(chief,5000)
    game.consume_events()
    check(game.knockout.pieces.size()==8,"boss breakup")
    for i in 100:
        last.step(1.0/60,0)
        game.knockout.tick(1.0/60)
    game.consume_events()
    check(last.mode==M.Mode.SHOP and last.campaign_complete(),"final armory")
    game.focus_shop()
    tap(game.CONTINUE.get_center())
    check(w.ending and w.from_camp and last.mode==M.Mode.ROUTES,"no phantom round")
    await frame("ending")
    game.reset_watch(7,1)
    var combat=game.m
    combat.stage_time=7
    combat.trip.arrival=0
    for j in 5:
        var e=combat.spawn(2,-1,155+j+5*(j%3),true)
        e.x=93+187*j
        e.state="tell"
        e.timer=.36
        e.face=1 if j<2 else -1
    await frame("formation")
    for e in combat.enemies: combat.release_attack(e)
    for i in 12: combat.step(1.0/60,0)
    await frame("volley")
    game.reset_watch(7,14)
    game.m.trip.arrival=0
    game.m.stage_time=10
    for i in 5:
        var e=game.m.spawn(1,1,[15,16,52,67,37][i])
        e.x=110+i*165
        game.m.deal_hit(e,e.hp,"burst")
    game.consume_events()
    game.m.enemies.clear()
    check(game.knockout.pieces.size()==32 and game.winter.knockdowns.size()==1 and game.winter.knockdowns[0].relic,"relic stays intact")
    for i in 17: game.knockout.tick(1.0/60)
    await frame("group")
    DirAccess.remove_absolute(game.save_path)
    print("Campaign presentation 64 stages / ",arts," specials / ",failures," failures")
    if failures==0: game.return_to_camp()
    else: quit(1)
