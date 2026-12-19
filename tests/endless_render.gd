extends SceneTree
## Render every starter, level, encounter and the return to Lantern Clearing.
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
    game.save_path="user://watch-render-%d.cfg"%OS.get_process_id()
    root.add_child(game)
    await process_frame
    game.set_physics_process(false)
    if game.m.mode==M.Mode.PAUSE: game.toggle_pause()
    var w=game.winter
    var v=game.Winter
    check(game.m.trip.route==0 and game.m.stage==0,"default watch")
    tap(game.CONTROLS.pause.get_center())
    tap(v.CHAPTER.get_center())
    check(game.m.mode==M.Mode.ROUTES and w.route==0,"pause opens watch selector")
    for i in 64:
        check(w.pick==i,"picker order")
        await frame("picker%02d"%i if i in [0,5,49,53,63] else "")
        tap(v.NEXT.get_center())
    check(w.pick==0,"forward wrap")
    tap(v.PREV.get_center())
    check(w.pick==63,"backward wrap")
    tap(v.START.get_center())
    check(game.m.trip.route==0 and game.m.boss_profile==250 and game.m.stage==0,"start Cedar Meeting Hall without Keep access")
    check(game.inventory.keep_record==0 and game.inventory.endless_record==0,"no campaign credit for selecting an arena")
    game.m.mode=M.Mode.LOST
    tap(game.AGAIN.get_center())
    check(game.m.trip.offset==63 and game.m.stage==0,"restart keeps selected opener")
    game.reset_watch()
    var m=game.m
    var screens:=0
    for n in 65:
        check(m.stage==n and m.mode==M.Mode.PLAY,"continuous supply transition")
        for frame_id in 42: game.sync_music(1.0/60)
        check(game.music.stream==game.SCORE[(n/2)%2] and game.music.stream.loop,"rotating patrol song")
        var title:String=m.stage_title(n)
        var preview:String=m.stage_title(n+1)
        m.invuln=0
        for i in 3:
            m.spawn_in=0
            m.step(1.0/60,0)
            if m.intro_left>0: break
        for i in m.enemies.size():
            m.enemies[i].x=[125,298,743][i]
        await frame("map%02d"%(n+1) if n in [3,5,6,10,28,48,49,53,63,54] else "")
        check(m.stage_title(m.stage)==title,"stage title stable")
        if m.boss_profile>=0:
            m.enemies.clear()
            m.queue_index=m.wave.size()-1
            m.spawn_in=0
            m.step(1.0/60,0)
            check(m.intro_left>0,"intro begins")
            for frame_id in 42: game.sync_music(1.0/60)
            if m.boss_profile!=M.Trip.CHERUB:
                check(game.music.stream==game.SCORE[2] and game.music.stream.loop,"boss score")
            m.intro_left=1.6
            game.consume_events()
            await frame("intro%02d"%(n+1) if n in [5,6,8,10,17,39,49,53,63] else "")
            tap(Vector2(845,488))
            check(m.intro_left==0,"skip")
            m.invuln=0
            m.stage_time=8
            await frame("clock" if m.trip.clock>=0 else "")
            screens+=1
            if m.trip.clock>=0:
                for px in m.trip.seals:
                    m.x=px
                    m.step(1.0/60,0)
        m.queue_index=m.wave.size()
        m.enemies.clear()
        for t in 100: m.step(1.0/60,0)
        game.consume_events()
        check(m.mode==M.Mode.SHOP,"round clear")
        game.focus_shop()
        if n in [40,53]: await frame("shop%02d"%(n+1))
        tap(game.CONTINUE.get_center())
        if M.chest_at(n+1):
            check(m.mode==M.Mode.SUPPLY,"chest after a scheduled clear")
            if n in [2,9,28,39]: await frame("chest%02d"%(n+1))
            tap(game.SUPPLIES[0].get_center())
        else:
            check(m.mode==M.Mode.PLAY,"skip directly to next round")
        check(preview==m.stage_title(m.stage),"next arena matches supply")
    check(screens==40 and m.stage==65,"all intros and round 66")
    tap(game.CONTROLS.pause.get_center())
    await frame("journal")
    DirAccess.remove_absolute(game.save_path)
    print("Endless presentation: 64 previews, 65 rounds, ",screens," encounters, ",failures," failures")
    if failures==0:
        tap(game.CAMP.get_center())
        await create_timer(2.0).timeout
        printerr("FAIL return to camp timed out")
    quit(1)
