extends SceneTree
const Model=preload("res://scripts/watch_model.gd")
var failed:=0
var game
var output:=""
func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screens="):output=arg.trim_prefix("--screens=")
    call_deferred("run_checks")
func check(ok:bool,msg:String) -> void:
    if not ok: failed+=1; printerr("FAIL: ",msg)
func tap(id:int,p:Vector2,down:bool) -> void:
    var e=InputEventScreenTouch.new()
    e.index=id;e.position=p;e.pressed=down
    game._input(e)
func snap(name:String) -> void:
    if output=="": return
    await RenderingServer.frame_post_draw
    var im=root.get_texture().get_image()
    check(im!=null and im.get_width()>0,"render target available")
    if im:
        check(im.save_png(output+"/"+name+".png")==OK,"saved "+name)
func run_checks() -> void:
    game=load("res://scenes/watch.tscn").instantiate()
    game.save_path="user://qa-%d.cfg"%OS.get_process_id()
    root.add_child(game)
    await process_frame
    if game.m.mode==Model.Mode.PAUSE:game.toggle_pause()
    tap(1,Vector2(153,475),true)
    tap(2,Vector2(889,465),true)
    for i in 8:await physics_frame
    check(game.m.x>480 and game.m.slash>0,"simultaneous move and cut")
    tap(2,Vector2(889,465),false)
    tap(2,Vector2(694,474),true)
    for i in 5:await physics_frame
    check(game.m.height>0,"jump during movement")
    tap(2,Vector2(694,474),false);tap(1,Vector2(153,475),false)
    for i in 50:await physics_frame
    var foe=game.m.spawn(1,1);foe.x=game.m.x+80
    tap(4,Vector2(889,465),true)
    for i in 7:await physics_frame
    tap(4,Vector2(889,465),false)
    await snap("battle")
    tap(4,Vector2(911,40),true)
    check(game.m.mode==Model.Mode.PAUSE and game.fingers.is_empty(),"pause clears touches")
    await snap("journal")
    tap(4,Vector2(200,380),true)
    check(game.m.mode==Model.Mode.PLAY,"resume")
    game.m.mode=Model.Mode.SUPPLY
    game.m.shop()
    game.inventory.coins=16510
    game.inventory.owned=["sword"]
    game.inventory.equipped=0
    game.m.round_coins=41
    game.focus_shop()
    tap(4,Vector2(101,410),true)
    check(game.selection==6 and game.inventory.coins==16510,"tap previews without purchase")
    game.queue_redraw()
    await process_frame
    await snap("armory")
    tap(4,Vector2(760,380),true)
    check(game.inventory.coins==9010 and game.inventory.equipped==6,"buy and equip mower")
    tap(4,Vector2(760,380),true)
    check(game.inventory.coins==9010,"duplicate tap is free")
    tap(4,Vector2(541,44),true)
    tap(4,Vector2(307,155),true)
    check(game.selection==10 and game.page==1,"preview G'lorp")
    game.queue_redraw()
    await process_frame
    await snap("second-page")
    tap(4,Vector2(760,380),true)
    check(game.inventory.equipped==10 and game.inventory.coins==10,"second-page transaction")
    game.shop_key(KEY_Q)
    game.shop_key(KEY_E)
    game.shop_key(KEY_2)
    check(game.selection==10 and game.page==1,"keyboard paging")
    tap(4,Vector2(747,470),true)
    check(game.m.mode==Model.Mode.SUPPLY,"continue to chest")
    tap(4,Vector2(220,285),true)
    check(game.m.stage==1 and game.m.power==2,"supply card")
    for kind in 4:
        var scout=game.m.spawn(kind,1)
        scout.x=[135,287,674,829][kind]
    game.m.stage_time=5
    game.m.invuln=0
    game.queue_redraw()
    await process_frame
    await snap("patrol")
    game.m.start_stage(3)
    game.m.stage_time=5
    game.m.invuln=0
    game.m.spawn_in=100
    game.m.combo_step=2
    game.m.chain_time=1
    var victim=game.m.spawn(0,-1)
    victim.x=game.m.x+150
    game.m.attack()
    for frame in 13: await physics_frame
    await snap("stretch")
    for frame in 8: await physics_frame
    check(not game.knockout.pieces.is_empty() and not game.knockout.drops.is_empty(),"knockout animation")
    await snap("knockout")
    check(game.inventory.coins==15,"bounty after purchases")
    game.pickups.clear()
    game.dust.clear()
    for arena in range(3,9):
        game.m.start_stage(arena)
        game.m.stage_time=6
        game.m.invuln=0
        game.m.spawn_in=100
        game.knockout.clear()
        game.m.spawn(1,1).x=171
        game.m.spawn(2,-1).x=753
        game.queue_redraw()
        await process_frame
        await snap("map%d"%arena)
    game.m.start_stage(2)
    game.m.mode=Model.Mode.SUPPLY
    game.queue_redraw()
    await process_frame
    await snap("buffs")
    game.m.mode=Model.Mode.LOST
    tap(4,Vector2(615,394),true)
    check(game.m.stage==0 and game.m.hp==7,"retry")
    check(game.m.bag.coins==15 and game.m.bag.equipped==10,"retry keeps purchases")
    var loaded=ConfigFile.new()
    check(loaded.load(game.save_path)==OK and loaded.get_value("shop","coins")==15 and loaded.get_value("shop","equipped")=="glorp","persist the transaction")
    DirAccess.remove_absolute(game.save_path)
    print("Presentation: ",game.driver_line," | ",game.adapter_line," | ",failed," failures")
    game.queue_free()
    await process_frame
    # The threaded audio mix releases active WAV playbacks after the scene is removed.
    await create_timer(0.45).timeout
    quit(1 if failed else 0)
