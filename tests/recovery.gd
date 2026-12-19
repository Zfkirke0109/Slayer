extends SceneTree
const Store=preload("res://scripts/save_store.gd")
const Shop=preload("res://scripts/armory.gd")
var failures:=0
var checks:=0
var path:="user://save-test-%d.cfg"%OS.get_process_id()

func check(ok:bool,what:String) -> void:
    checks+=1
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
    for bad in ["","[watch]\nbest={","[watch]\nbest=Vector2(4,9)","[watch]\nbest="+"[".repeat(20)+"]".repeat(20),"[watch]\n"+" ".repeat(Store.MAX_BYTES),"[unknown]\na=true",
            # A quote inside a comment must not hide deep nesting from the depth check.
            "[watch]\n; \"\nbest="+"[".repeat(20)+"]".repeat(20)+"\n; \"",
            "[watch]\nbest=["+"[1],".repeat(70)+"1]"]:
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
    check(game.save_store.write(path,cfg)!=OK and Store.read(path).get_value("watch","best")==500,"failed write preserves good file")
    game.queue_free()
    await process_frame
    DirAccess.remove_absolute(path)
    test_io()
    test_outfit_saves()
    test_legacy_pair()
    await test_pending()
    test_rewards()
    print("Save migration, interrupted writes, replay and rewards, ",checks," checks, ",failures," failures")
    quit(int(failures>0))

# 2.1.5 outfitter pieces round-trip, a full legitimate save stays under the bracket cap,
# and a 2.1.4 save without the new key keeps every purchase and unlock.
func test_outfit_saves() -> void:
    var full:=Shop.new()
    full.coins=987654
    for item in Shop.ITEMS:
        if not full.owned.has(item.key): full.owned.append(item.key)
    for piece in Shop.Arsenal.OUTFIT: full.outfit.append(piece.key)
    for route in Shop.Routes.ROUTES.size():
        full.records[str(route)]=29
        full.ahead[str(route)]=[31,33]
        full.last_maps[str(route)]="xmas_02"
    var cfg:=ConfigFile.new()
    cfg.set_value("watch","best",123456)
    full.write_to(cfg)
    var text:=cfg.encode_to_text()
    check(Store.plain(text) and text.count("[")+text.count("{")<=Store.MAX_BRACKETS/2,"full save well inside the bracket cap")
    var store:=Store.new()
    var file:=path+".outfit"
    check(store.write(file,cfg)==OK,"write full save")
    var back:=Shop.new()
    back.restore(Store.read(file))
    check(back.outfit==full.outfit and back.owned.size()==Shop.ITEMS.size() and back.coins==987654,"outfit and arsenal round-trip")
    var legacy:=ConfigFile.new()
    legacy.set_value("shop","coins",4321)
    var bought:=["sword",Shop.ITEMS[3].key,Shop.ITEMS[6].key,Shop.ITEMS[20].key,Shop.ITEMS[36].key]
    legacy.set_value("shop","owned",bought)
    legacy.set_value("shop","equipped",Shop.ITEMS[20].key)
    legacy.set_value("routes","records",{"5":12})
    var old_bag:=Shop.new()
    old_bag.restore(legacy)
    check(old_bag.outfit.is_empty() and bought.all(func(k): return old_bag.owned.has(k)) and old_bag.coins==4321 and old_bag.item().key==Shop.ITEMS[20].key,"2.1.4 save keeps purchases")
    var unknown:=ConfigFile.new()
    unknown.set_value("shop","owned",["sword"])
    unknown.set_value("shop","outfit",["hood","nonsense",7,"hood"])
    var odd:=Shop.new()
    odd.restore(unknown)
    check(odd.outfit==["hood"],"outfit keeps known pieces once")
    DirAccess.remove_absolute(file)

# Use real temporary files while controlling just the failing operation.
class FaultStore extends Store:
    var fault:=""
    var attempts:=0
    func _store(file:FileAccess,data:PackedByteArray) -> bool:
        attempts+=1
        if fault=="short":
            file.store_buffer(data.slice(0,data.size()-3))
            return false
        if fault=="mismatch":
            var changed:=data.duplicate()
            changed[changed.size()-1]=32
            return file.store_buffer(changed)
        return super._store(file,data)
    func _replace(source:String,dest:String) -> Error:
        if fault=="rename": return ERR_FILE_CANT_WRITE
        return super._replace(source,dest)

func fixture(value:int) -> ConfigFile:
    var cfg:=ConfigFile.new()
    cfg.set_value("watch","best",value)
    cfg.set_value("shop","coins",value+1)
    return cfg

func remove_pair() -> void:
    for suffix in ["",".tmp",".legacy"]:
        if FileAccess.file_exists(path+suffix): DirAccess.remove_absolute(path+suffix)

func test_io() -> void:
    remove_pair()
    var io:=FaultStore.new()
    check(io.write(path,fixture(1))==OK,"initial write")
    for fault in ["short","mismatch"]:
        var old:=FileAccess.get_file_as_bytes(path)
        io.fault=fault
        check(io.write(path,fixture(3))==ERR_FILE_CANT_WRITE,"detect "+fault)
        check(FileAccess.get_file_as_bytes(path)==old and Store.read(path+".tmp")==null,"protect main "+fault)
        io.fault=""
        check(io.write(path,fixture(2))==OK and Store.read(path).get_value("watch","best")==2,"retry "+fault)
    var stale:=FileAccess.get_file_as_bytes(path)
    io.fault="rename"
    check(io.write(path,fixture(4))==ERR_FILE_CANT_WRITE,"promotion fault")
    check(Store.read(path).get_value("watch","best")==2 and Store.read(path+".tmp").get_value("watch","best")==4,"old and new valid")
    var recovered:=FaultStore.new()
    recovered.fault="rename"
    check(recovered.recover(path).get_value("watch","best")==4,"prefer complete newer file")
    var saved:=FileAccess.get_file_as_bytes(path+".tmp")
    check(recovered.write(path,fixture(5))!=OK and recovered.attempts==0,"retry promotion before touching temp")
    check(FileAccess.get_file_as_bytes(path+".tmp")==saved,"preserve pending save")
    recovered.fault="short"
    check(recovered.write(path,fixture(5))!=OK and Store.read(path).get_value("watch","best")==4,"protect promoted data")
    recovered.fault=""
    check(recovered.write(path,fixture(5))==OK,"retry after rename")
    var out:=FileAccess.open(path+".tmp",FileAccess.WRITE)
    out.store_buffer(stale)
    out.close()
    check(Store.new().recover(path).get_value("watch","best")==5,"older temporary never rolls back")
    put_legacy_temp(70)
    check(Store.new().recover(path).get_value("watch","best")==5,"unversioned temporary cannot replace newer file")
    # The tail of a truncated payload may be a syntactically valid ConfigFile.
    var complete:=FileAccess.get_file_as_string(path)
    put(complete.get_slice("[shop]",0))
    check(Store.read(path)==null,"reject parseable partial write")
    remove_pair()

func put_legacy_temp(value:int) -> void:
    check(fixture(value).save(path+".tmp")==OK,"write legacy fixture")

func test_legacy_pair() -> void:
    remove_pair()
    check(fixture(41).save(path)==OK,"legacy primary")
    put_legacy_temp(53)
    var io:=FaultStore.new()
    io.fault="short"
    var newer:=FileAccess.get_file_as_bytes(path+".tmp")
    check(io.recover(path).get_value("watch","best")==53,"newer legacy temp, even in the same second")
    check(io.write(path,fixture(64))!=OK and Store.read(path).get_value("watch","best")==41,"failed backup leaves primary intact")
    io.fault="rename"
    check(io.write(path,fixture(64))!=OK and FileAccess.get_file_as_bytes(path+".tmp")==newer,"failed legacy promotion retains new data")
    io.fault=""
    check(io.write(path,fixture(64))==OK and Store.read(path).get_value("watch","best")==64,"retry after legacy promotion")
    check(FileAccess.file_exists(path+".legacy") and Store.read(path+".legacy").get_value("watch","best")==41,"ambiguous legacy primary retained")
    remove_pair()
    check(fixture(71).save(path)==OK,"complete legacy primary")
    var partial:=ConfigFile.new()
    partial.set_value("watch","best",80)
    check(partial.save(path+".tmp")==OK,"parseable partial legacy temp")
    var prefix:=FileAccess.get_file_as_bytes(path+".tmp")
    io=FaultStore.new()
    io.fault="rename"
    check(io.recover(path).get_value("watch","best")==71,"incomplete legacy temp cannot replace full save")
    check(io.write(path,fixture(85))!=OK and io.attempts==0 and FileAccess.get_file_as_bytes(path+".tmp")==prefix,"block temporary reuse until archived")
    io.fault=""
    check(io.write(path,fixture(85))==OK and FileAccess.file_exists(path+".legacy") and FileAccess.get_file_as_bytes(path+".legacy")==prefix,"preserve differing temp before reuse")
    remove_pair()

func test_pending() -> void:
    put_legacy_temp(83)
    var original:=FileAccess.get_file_as_bytes(path+".tmp")
    var io:=FaultStore.new()
    io.fault="rename"
    var game=load("res://scenes/watch.tscn").instantiate()
    game.save_path=path
    game.save_store=io
    root.add_child(game)
    game.set_physics_process(false)
    check(game.best==83 and game.save_error and game.pending_wallet,"schedule pending promotion")
    game.inventory.coins=703
    game.save_settings()
    check(io.attempts==0 and FileAccess.get_file_as_bytes(path+".tmp")==original,"keep sole copy")
    io.fault=""
    game._physics_process(2.1)
    check(not game.pending_wallet and not game.save_error and not FileAccess.file_exists(path+".tmp"),"retry during play")
    check(Store.read(path).get_value("shop","coins")==703,"retry persists current wallet")
    game.queue_free()
    await process_frame
    remove_pair()

func test_rewards() -> void:
    for route in [5,7]:
        var offset:=9 if route==7 else 0
        for item in Shop.Data.ITEMS:
            if item.unlock==0: continue
            var bag:=Shop.new()
            var stage:int=offset+item.unlock
            bag.clear_stage(route,stage)
            bag.clear_stage(route,stage)
            check(bag.owned.count(item.key)==1 and bag.keep_record==0,"grant exact item once")
            check(bag.owned.size()==2 and bag.records.get(str(route),0)==0,"no earlier or later reward")
            var old:=ConfigFile.new()
            bag.write_to(old)
            old.set_value("shop","owned",["sword"])
            var restored:=Shop.new()
            restored.restore(old)
            check(restored.owned.count(item.key)==1 and restored.owned.size()==2,"repair missing reward from existing save")
            for n in range(1,stage): restored.clear_stage(route,n)
            check(restored.keep_record==item.unlock and restored.owned.count(item.key)==1 and restored.ahead.is_empty(),"close gaps without duplicate reward")
