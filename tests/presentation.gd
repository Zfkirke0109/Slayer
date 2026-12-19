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
    check(game.music.playing and game.music.stream.loop and not game.music_muted,"looping music in battle")
    check(absf(game.music.stream.get_length()-64)<.05,"32 bars at 120 bpm")
    check(game.PATROL.get_height()+game.COMMAND.get_height()==256*Model.RANK_NAMES.size(),"all animated ranks")
    check(game.Knockout.PARTS.get_height()==160*Model.RANK_NAMES.size(),"all breakaway ranks")
    game.music.seek(63.92)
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
    check(game.music.playing and game.music.get_playback_position()<60,"song continues across the loop point")
    await snap("battle")
    tap(4,Vector2(911,40),true)
    check(game.m.mode==Model.Mode.PAUSE and game.fingers.is_empty(),"pause clears touches")
    check(game.music.stream_paused,"pause freezes music")
    tap(4,game.MUSIC.get_center(),true)
    var preferences:=ConfigFile.new()
    check(preferences.load(game.save_path)==OK and preferences.get_value("watch","music_muted",false) and not game.muted,"separate music preference saved")
    tap(4,game.RESUME.get_center(),true)
    check(game.music.stream_paused,"stay muted in combat")
    game.toggle_pause()
    tap(4,game.MUSIC.get_center(),true)
    tap(4,game.SOUND.get_center(),true)
    check(not game.music_muted and game.muted,"independent effects switch")
    tap(4,game.SOUND.get_center(),true)
    await snap("journal")
    tap(4,Vector2(451,460),true)
    check(game.m.mode==Model.Mode.GUIDE,"open roster")
    game.queue_redraw()
    await process_frame
    await snap("guide")
    tap(4,game.guide.tab_rect(1).get_center(),true)
    check(game.guide.section==1 and game.m.mode==Model.Mode.GUIDE,"second guide page")
    await process_frame
    await snap("bosses")
    tap(4,Vector2(815,45),true)
    check(game.m.mode==Model.Mode.PAUSE,"exit roster to pause")
    tap(4,Vector2(200,380),true)
    check(game.m.mode==Model.Mode.PLAY and not game.music.stream_paused,"resume music and play")
    game.m.mode=Model.Mode.SUPPLY
    game.m.shop()
    game.inventory.coins=18710
    game.inventory.owned=["sword"]
    game.inventory.equipped=0
    game.m.round_coins=458
    for tick in 27: await physics_frame
    check(game.music.volume_db==game.CAMP_DB,"quieter armory music")
    game.focus_shop()
    tap(4,Vector2(108,384),true)
    check(game.selection==6 and game.inventory.coins==18710,"tap previews without purchase")
    game.queue_redraw()
    await process_frame
    await snap("armory")
    tap(4,Vector2(760,380),true)
    check(game.inventory.coins==11210 and game.inventory.equipped==6,"buy and equip mower")
    tap(4,Vector2(760,380),true)
    check(game.inventory.coins==11210,"duplicate tap is free")
    tap(4,Vector2(541,44),true)
    check(game.selection==18 and game.page==1,"collector pair on page two")
    check(game.shop_view.title_for(18)=="Silicone Dildo" and game.shop_view.title_for(19)=="G'lorp","original labels")
    for i in range(game.Armory.PAGES.size()):
        for slot in game.Armory.PAGES[game.page].size():
            var item:int=game.Armory.PAGES[game.page][slot]
            tap(6,game.card_rect(slot).get_center(),true)
            check(game.selection==item,"armory grid selects the matching slot")
            if slot in [0,1,9]: game.shop_key(KEY_T)
            await process_frame
            check(game.inventory.coins==11210,"previews never debit")
        if game.page>=4:
            await snap("armory-page%d"%(game.page+1))
            # Every card name fits its card at the size it is drawn.
            for item in game.Armory.PAGES[game.page]:
                var label:String=game.shop_view.title_for(item)
                var size:int=game.shop_view.fit(game,label,17,159)
                check(game.headline.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=159,"card name fits: "+label)
        game.shop_key(KEY_E)
    tap(4,Vector2(414,139),true)
    check(game.selection==19 and game.page==1,"preview G'lorp")
    check(game.ShopView.PERKS["comet"]=="Stretches · drops burst eggs","original 1.3 item description")
    game.queue_redraw()
    await process_frame
    await snap("second-page")
    tap(5,Vector2(759,235),true)
    for frame in 17: await physics_frame
    check(game.shop_view.chain==1 and game.inventory.coins==11210 and game.m.mode==Model.Mode.SHOP,"play a trial before buying")
    await snap("gong")
    tap(4,Vector2(415,216),true)
    check(game.selection==10 and game.shop_view.chain==0,"separate claw selection")
    tap(4,Vector2(760,380),true)
    check(game.inventory.equipped==10 and game.inventory.coins==10,"second-page transaction")
    game.shop_key(KEY_Q)
    game.shop_key(KEY_E)
    game.shop_key(KEY_4)
    check(game.selection==10 and game.page==1,"keyboard paging")
    game.shop_key(KEY_2)
    game.shop_key(KEY_ENTER)
    check(game.inventory.coins==10 and game.inventory.equipped==10,"denied collector purchase")
    game.shop_key(KEY_4)
    tap(4,Vector2(747,470),true)
    check(game.m.mode==Model.Mode.SUPPLY,"continue to chest")
    tap(4,Vector2(220,285),true)
    check(game.m.stage==1 and game.m.power==2,"supply card")
    for slot in [0,6,10]:
        tap(9,Vector2(604,488),true)
        tap(9,Vector2(604,488),false)
        check(game.inventory.equipped==slot and game.inventory.coins==10,"swap owned gear without debit")
    for kind in 4:
        var scout=game.m.spawn(kind,1)
        scout.x=[135,287,674,829][kind]
    game.m.stage_time=5
    game.m.invuln=0
    game.queue_redraw()
    await process_frame
    await snap("patrol")
    tap(7,Vector2(228,466),true)
    game.m.launch(game.m.x+53,64,-210,0)
    for i in 3: await physics_frame
    check(game.m.ducking,"touch crouch")
    await snap("crouch")
    tap(7,Vector2(228,466),false)
    for i in 2: await physics_frame
    check(not game.m.ducking,"release crouch")
    game.m.start_stage(Model.Endless.ORDER.find(3))
    game.m.stage_time=5
    game.m.invuln=0
    game.m.spawn_in=100
    game.m.combo_step=2
    game.m.chain_time=1
    game.knockout.clear() # Isolate arena retention from earlier nonlethal impacts.
    var victim=game.m.spawn(0,-1,15)
    # The round 12 veteran takes a setup hit before the finishing swing.
    check(victim.hp==7,"round 12 cannot be one-shot with a claw")
    game.m.deal_hit(victim,game.m.power+game.inventory.item().bonus)
    game.consume_events()
    check(victim.hp==3 and game.m.kills==0,"setup hit leaves a finisher")
    victim.x=game.m.x+150
    game.m.attack()
    for frame in 13: await physics_frame
    await snap("stretch")
    for frame in 8: await physics_frame
    check(not game.knockout.pieces.is_empty() and not game.knockout.drops.is_empty(),"knockout animation")
    await snap("knockout")
    var wallet:int=game.inventory.coins
    check(wallet>=40 and wallet<=110 and wallet==10+game.m.round_coins,"bounty after purchases")
    check(not game.pickups.is_empty() and game.pickups.back().amount==wallet-10,"visible reward matches wallet")
    game.pickups.clear()
    game.dust.clear()
    var fx=game.knockout
    for i in 4:
        var rank:int=[16,17,18,19][i]
        fx.burst([128,275,535,827][i],rank,1,Model.SCALE[rank],(-1 if i%2==0 else 1),
            ["low","sweep","lift","slam"][i],0,game.rng)
    for frame in 180: fx.tick(1.0/60)
    var settled_marks:int=fx.splashes.size()
    for frame in 320: fx.tick(1.0/60)
    check(fx.pieces.size()==40 and fx.moving==0 and fx.drops.is_empty(),"all eight layers settle per adult")
    check(settled_marks>0 and fx.splashes.size()==settled_marks,"all settled marks persist for five more seconds")
    game.m.x=410
    game.queue_redraw()
    await process_frame
    await snap("settled")
    game.m.mode=Model.Mode.SUPPLY
    game.overlay_action(0)
    check(fx.floors.size()==1 and fx.pieces.is_empty(),"bank arena on upgrade")
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var original:Image=fx.floors[3].get_texture().get_image()
    check(original.get_used_rect().size.x>450,"persistent surface populated")
    game.m.start_stage(Model.Endless.ORDER.find(3)+64)
    game.m.stage_time=6
    game.m.invuln=0
    game.m.spawn_in=100
    game.queue_redraw()
    await process_frame
    await snap("return")
    fx.burst(852,15,-1,Model.SCALE[15],1,"sweep",0,game.rng)
    fx.archive(game,3)
    await RenderingServer.frame_post_draw
    await RenderingServer.frame_post_draw
    var updated:Image=fx.floors[3].get_texture().get_image()
    var left:=Rect2i(0,0,320,112)
    check(original.get_region(left).get_data()==updated.get_region(left).get_data(),"earlier remains survive a second visit")
    check(original.get_data()!=updated.get_data(),"new remains accumulate on revisit")
    check(fx.floors.size()==1,"constant texture count on revisit")
    for arena in range(3,9):
        game.m.start_stage(Model.Endless.ORDER.find(arena))
        game.m.stage_time=6
        game.m.invuln=0
        game.m.spawn_in=100
        game.knockout.reset_motion()
        game.m.spawn(1,1).x=171
        game.m.spawn(2,-1).x=753
        game.queue_redraw()
        await process_frame
        await snap("map%d"%arena)
    for visit in range(18):
        var arena:int=visit%9
        var profile:int=15+visit%5
        fx.burst(480,profile,1,Model.SCALE[profile],1,"burst",0,game.rng)
        fx.archive(game,arena)
        await RenderingServer.frame_post_draw
    check(fx.floors.size()==9,"two complete rotations allocate just nine floor textures")
    for layer in fx.floors.values():
        check(layer.size==Vector2i(960,112),"surface bounds")
    game.m.start_stage(2)
    game.m.mode=Model.Mode.SUPPLY
    game.queue_redraw()
    await process_frame
    await snap("buffs")
    game.m.mode=Model.Mode.LOST
    tap(4,Vector2(615,394),true)
    check(game.m.stage==0 and game.m.hp==7,"retry")
    check(fx.floors.is_empty(),"new run clears old arenas")
    check(game.m.bag.coins==wallet and game.m.bag.equipped==10,"retry keeps purchases")
    var loaded=ConfigFile.new()
    check(loaded.load(game.save_path)==OK and loaded.get_value("shop","coins")==wallet and loaded.get_value("shop","equipped")=="claw","persist the transaction")
    game.inventory.coins=19200
    game.m.mode=Model.Mode.SUPPLY
    game.m.shop()
    game.focus_shop()
    check(game.page==1 and game.selection==10 and game.overlay_choice==3,"shop reopens on equipped item")
    game.shop_key(KEY_1)
    game.shop_key(KEY_ENTER)
    game.shop_key(KEY_2)
    game.shop_key(KEY_ENTER)
    check(game.inventory.equipped==19 and game.inventory.coins==0,"separate paid slots")
    game.shop_key(KEY_ESCAPE)
    game.overlay_action(0)
    check(game.m.mode==Model.Mode.PLAY and game.inventory.item().name=="Void Comet","battle uses the field artwork")
    game.m.spawn_in=100
    game.m.invuln=0
    game.m.stage_time=7
    game.m.attack()
    for tick in 10: await physics_frame
    await snap("comet")
    for tick in 19: await physics_frame
    tap(3,Vector2(600,475),true)
    tap(3,Vector2(600,475),false)
    check(game.inventory.equipped==0,"wrap from last collectible to sword")
    check(game.m.cycle_owned(-1) and game.m.cycle_owned(-1) and game.inventory.item().name=="Prism Fan","reverse cycling maps inventory to arena gear")
    await process_frame
    await snap("fan")
    game.pickups.clear()
    game.m.events.clear()
    var balance:int=game.inventory.coins
    for role in [0,1,3]:
        var new_foe=game.m.spawn(role,1,15 if role==0 else -1)
        new_foe.x=520
        game.m.deal_hit(new_foe,200)
        game.m.deal_hit(new_foe,200)
    game.consume_events()
    check(game.pickups.size()==3 and game.pickups[2].amount==100,"one payout per defeat in a group")
    for i in 3:
        balance+=game.pickups[i].amount
        if i>0: check(game.pickups[i].p.y<=game.pickups[i-1].p.y-28,"stack simultaneous rewards")
    check(game.inventory.coins==balance,"multi-hit pickups match saved total")
    check(game.pending_wallet and game.hitstop<=0,"no inline wallet write or group freeze")
    for tick in 16: await physics_frame
    var grouped=ConfigFile.new()
    check(not game.pending_wallet and grouped.load(game.save_path)==OK and grouped.get_value("shop","coins")==balance,"grouped payouts saved together")
    await process_frame
    await snap("payouts")
    check(not game.cabinet_active(),"standard patrol presentation")
    game.m.start_stage(2)
    game.m.queue_index=game.m.wave.size()-3
    game.m.spawn_in=0
    game.m.step(1.0/60,0)
    game.consume_events()
    check(game.cabinet_active() and game.knockout==game.post_floor,"command post switches to separate artwork")
    check(game.patrol_floor.floors.has(2) and game.post_floor.floors.is_empty(),"separate retained surfaces")
    game.m.enemies.front().x=714
    game.m.enemies.front().face=-1
    game.m.stage_time=5
    game.m.attack()
    for tick in 6: await physics_frame
    await snap("warden")
    for tick in 15: await physics_frame
    game.m.select_owned(19)
    game.m.attack()
    for tick in 10: await physics_frame
    check(game.cabinet_active() and game.m.stretch()>.65,"command post collector swing")
    await snap("post")
    game.m.enemies.clear()
    game.m.queue_index=game.m.wave.size()-1
    game.m.spawn_in=0
    game.m.step(1.0/60,0)
    game.consume_events()
    check(game.m.intro_left>0,"opening begins with an empty arena")
    game.m.intro_left=2.67
    await process_frame
    await snap("opening")
    game.toggle_pause()
    var freeze:float=game.m.intro_left
    for tick in 6: await physics_frame
    check(game.m.intro_left==freeze,"pause halts the face-off")
    game.toggle_pause()
    game.m.intro_left=1.1
    await process_frame
    await snap("reply")
    tap(5,Vector2(851,512),true)
    tap(5,Vector2(851,512),false)
    check(game.m.intro_left<=0 and game.m.enemies.size()==1 and game.cabinet_active(),"skip to adult boss")
    game.m.enemies[0].x=596
    for tick in 8: await physics_frame
    await snap("marshal")
    game.m.mode=Model.Mode.SUPPLY
    game.overlay_action(0)
    check(game.knockout==game.patrol_floor and not game.cabinet_active(),"restore patrol visuals on transition")
    game.m.start_stage(5)
    game.m.queue_index=game.m.wave.size()-1
    game.m.spawn_in=0
    game.m.step(1.0/60,0)
    game.consume_events()
    game.m.intro_left=2.62
    await process_frame
    await snap("ridge")
    var skip=InputEventKey.new()
    skip.keycode=KEY_SPACE
    skip.pressed=true
    game._input(skip)
    check(game.m.intro_left<=0 and game.m.enemies.size()==1 and not game.cabinet_active(),"ordinary gear after keyboard skip")
    game.m.enemies[0].x=593
    for tick in 9: await physics_frame
    await snap("eagle")
    var legacy:=ConfigFile.new()
    legacy.set_value("watch","muted",true)
    legacy.save(game.save_path)
    var old_save=load("res://scenes/watch.tscn").instantiate()
    old_save.save_path=game.save_path
    root.add_child(old_save)
    check(old_save.muted and old_save.music_muted and old_save.music.stream_paused,"respect previous audio mute")
    old_save.queue_free()
    game.toggle_pause()
    DirAccess.remove_absolute(game.save_path)
    print("Presentation: ",game.driver_line," | ",game.adapter_line," | ",failed," failures")
    if failed==0:
        tap(4,game.CAMP.get_center(),true)
        await create_timer(2.0).timeout
        printerr("FAIL: return to camp timed out")
    game.queue_free()
    await process_frame
    await create_timer(.45).timeout
    quit(1)
