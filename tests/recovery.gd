extends SceneTree
const Store=preload("res://scripts/save_store.gd")
const Shop=preload("res://scripts/armory.gd")
var failures:=0
var path:="user://save-test-%d.cfg"%OS.get_process_id()

func check(ok:bool,what:String) -> void:
    if not ok:
        printerr("FAIL ",what)
        failures+=1

func put(data:String) -> void:
    var out:=FileAccess.open(path,FileAccess.WRITE)
    out.store_string(data)
    out.close()

func _initialize() -> void:
    call_deferred("run")

func run() -> void:
    for bad in ["","[watch]\nbest={","[watch]\nbest=Vector2(4,9)","[watch]\nbest="+"[".repeat(20)+"]".repeat(20),"[watch]\n"+" ".repeat(Store.MAX_BYTES),"[unknown]\na=true"]:
        put(bad)
        check(Store.read(path)==null,"reject invalid save")
    for value in [INF,-INF,NAN,1e32,9223372036854775807,"9".repeat(300),{},[],true]:
        check(Shop.natural(value,7)==7,"invalid numeric value")
    var bag:=Shop.new()
    bag.coins=2180
    bag.clear_stage(7,3)
    bag.clear_stage(7,1)
    bag.clear_stage(7,3)
    bag.last_maps["1"]="xmas_02"
    var cfg:=ConfigFile.new()
    cfg.set_value("watch","muted",true)
    cfg.set_value("watch","best","500")
    bag.write_to(cfg)
    check(cfg.save(path+".tmp")==OK,"legacy save")
    put("[watch]\nbest={")
    var game=load("res://scenes/watch.tscn").instantiate()
    game.save_path=path
    root.add_child(game)
    game.set_physics_process(false)
    check(game.best==500 and game.music_muted and game.muted,"resume old options and best")
    check(not game.save_error and not FileAccess.file_exists(path+".tmp"),"recover temporary save")
    check(game.inventory.ahead=={"7":[3]} and game.inventory.coins==2180,"restore queued wins and coins")
    game.inventory.clear_stage(7,2)
    game.inventory.clear_stage(7,1)
    game.save_settings()
    check(not game.save_error,"new save")
    var again:=Shop.new()
    again.restore(Store.read(path))
    check(again.ahead.is_empty() and again.records=={"7":3} and again.last_maps["1"]=="xmas_02","bridge a gap once")
    cfg.set_value("watch","best","a".repeat(Store.MAX_BYTES))
    check(Store.write(path,cfg)!=OK and Store.read(path).get_value("watch","best")==500,"failed write preserves good file")
    game.queue_free()
    await process_frame
    DirAccess.remove_absolute(path)
    print("Save migration, bounds, interrupted write and replay tests, ",failures," failures")
    quit(int(failures>0))
