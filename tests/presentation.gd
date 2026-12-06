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
    tap(4,Vector2(220,285),true)
    check(game.m.stage==1 and game.m.power==2,"supply card")
    game.m.mode=Model.Mode.LOST
    tap(4,Vector2(615,394),true)
    check(game.m.stage==0 and game.m.hp==7,"retry")
    print("Presentation: ",game.driver_line," | ",game.adapter_line," | ",failed," failures")
    game.queue_free()
    await process_frame
    # The threaded audio mix releases active WAV playbacks after the scene is removed.
    await create_timer(0.45).timeout
    quit(1 if failed else 0)
