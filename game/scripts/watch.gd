extends Node2D
const Model = preload("res://scripts/watch_model.gd")
const Winter=preload("res://scripts/winter_view.gd")
const Trip=Model.Trip
var winter=Winter.new()
var effects:=2
var reduced:=false
var audio_output:=DisplayServer.get_name()!="headless"
var bells:=AudioStreamPlayer.new()
var engine:=AudioStreamPlayer.new()
const GROUNDS = [preload("res://art/ground0.png"), preload("res://art/ground1.png"), preload("res://art/ground2.png"),
    preload("res://art/ground3.png"), preload("res://art/ground4.png"), preload("res://art/ground5.png"),
    preload("res://art/ground6.png"), preload("res://art/ground7.png"), preload("res://art/ground8.png")]
const Boss=preload("res://scripts/captains.gd")
const ArtView=preload("res://scripts/boss_art_view.gd")
const Faceoff=preload("res://scripts/faceoff.gd")
const COMMAND=preload("res://art/command.png")
const Knockout=preload("res://scripts/knockout.gd")
const ShopView=preload("res://scripts/armory_view.gd")
var shop_view=ShopView.new()
const ArsenalView=preload("res://scripts/arsenal_view.gd")
var arsenal_view=ArsenalView.new()
const RelicBlast=preload("res://scripts/relic_blast.gd")
var relic_blast=RelicBlast.new()
const PAGE_SIZE=10
const BUY_ACTION=PAGE_SIZE
const CONTINUE_ACTION=PAGE_SIZE+1
const TRY_ACTION=PAGE_SIZE+4
const PREVIOUS_PAGE=Rect2(356,25,62,51)
const NEXT_PAGE=Rect2(514,25,62,51)
var page:=0
var patrol_floor=Knockout.new()
var post_floor=Knockout.new()
var knockout=patrol_floor
const GEAR = preload("res://art/gear.png")
const Armory = preload("res://scripts/armory.gd")
const BUY = Rect2(610,352,308,61)
const CONTINUE = Rect2(610,433,308,62)
const OPEN_SHOP = Rect2(355,445,250,55)
const PATROL = preload("res://art/patrol.png")
const CAST = preload("res://art/cast.png")
const SOUNDS = {"whirr":preload("res://audio/whirr.wav"),"brake":preload("res://audio/brake.wav"),
    "ring":preload("res://audio/ring.wav"),"whip":preload("res://audio/whip.wav"),"splat":preload("res://audio/splat.wav"),"hatch":preload("res://audio/hatch.wav"),
    "coin":preload("res://audio/coin.wav"),"mower":preload("res://audio/mower.wav"),
    "smash":preload("res://audio/smash.wav"),"saber":preload("res://audio/saber.wav"),
    "cut":preload("res://audio/cut.wav"),"hit":preload("res://audio/hit.wav"),
    "jump":preload("res://audio/jump.wav"),"hurt":preload("res://audio/hurt.wav"),"dash":preload("res://audio/dash.wav"),
    "chime":preload("res://audio/chime.wav"),"upgrade":preload("res://audio/upgrade.wav"),
    "warning":preload("res://audio/warning.wav"),"fall":preload("res://audio/fall.wav"),
    "cleave":preload("res://audio/cleave.wav"),"rattle":preload("res://audio/rattle.wav"),"thunder":preload("res://audio/thunder.wav"),
    "twang":preload("res://audio/twang.wav"),"boom":preload("res://audio/boom.wav"),"rasp":preload("res://audio/rasp.wav"),
    "shatter":preload("res://audio/shatter.wav"),"crack":preload("res://audio/crack.wav"),"charge":preload("res://audio/charge.wav"),
    "clank":preload("res://audio/clank.wav"),"thud":preload("res://audio/thud.wav"),"clang":preload("res://audio/clang.wav"),
    "sever":preload("res://audio/sever.wav"),"relic":preload("res://audio/relic.wav")}
const PAPER = Color("#f7e8c9")
const AMBER = Color("#ffb56b")
const INK = Color("#102328")
const TEAL = Color("#a2c9bc")
const SHORTCUTS = [KEY_Z,KEY_X,KEY_C,KEY_V,KEY_B,KEY_N,KEY_M]
const CONTROLS = {
    "duck":Rect2(198,430,80,91),"swap":Rect2(555,437,89,85),
    "left":Rect2(24,430,80,91),"right":Rect2(111,430,80,91),
    "jump":Rect2(651,437,86,85),"dash":Rect2(744,437,86,85),"cut":Rect2(839,417,99,105),
    "pause":Rect2(875,13,64,58)}
const SUPPLIES = [Rect2(102,230,244,131),Rect2(358,230,244,131),Rect2(614,230,244,131)]
const RETURN = Rect2(208,368,250,56)
const AGAIN = Rect2(503,368,250,56)
const GUIDE = Rect2(226,429,240,61)
const MUSIC = Rect2(488,429,240,61)
const SCORE=[preload("res://audio/blackthorn.ogg"),preload("res://audio/rollcall.ogg"),
    preload("res://audio/verdict.ogg")]
const BATTLE_DB := -11.0
const CAMP_DB := -19.0
var guide=preload("res://scripts/field_guide.gd").new()
const BACK = Rect2(743,12,193,49)
const RESUME = Rect2(108,352,222,62)
const SOUND = Rect2(351,352,238,62)
const CAMP = Rect2(609,352,239,62)
var m=Model.new()
var inventory=Armory.new()
var selection:=0
var pickups:Array=[]
var swap_hint:=0.0
var save_error:=false
var leaving:=false
var save_path:="user://watch.cfg"
var fingers:Dictionary={}
var mouse_action:=""
var players:Array[AudioStreamPlayer]=[]
var sound_slot:=0
var muted:=false
var music_muted:=false
var music:=AudioStreamPlayer.new()
var best:=0
var dust:Array=[]
var shake:=0.0
var hitstop:=0.0
var local_time:=0.0
var fps_sample:=0
var fps_time:=0.0
var overlay_choice:=0
var driver_line:=""
var adapter_line:=""
var font:Font
var headline:Font
const SaveStore=preload("res://scripts/save_store.gd")
var save_store:=SaveStore.new()
var settings:=ConfigFile.new()
var rng:=RandomNumberGenerator.new()

func saved_flag(key: String,fallback:=false) -> bool:
    var value: Variant=settings.get_value("watch",key,fallback)
    if value is bool: return value
    if value is int and value in[0,1]: return value==1
    if value is String:
        match value.strip_edges().to_lower():
            "true","1": return true
            "false","0": return false
    return fallback

func _ready() -> void:
    font=ThemeDB.fallback_font
    var bold=FontVariation.new()
    bold.base_font=font
    bold.variation_embolden=0.55
    headline=bold
    rng.seed=1093
    var restored:=save_store.recover(save_path)
    if restored!=null:
        settings=restored
        inventory.restore(settings)
        best=Armory.natural(settings.get_value("watch","best",0))
        muted=saved_flag("muted")
        # Respect the old single mute switch until a separate choice is saved.
        music_muted=saved_flag("music_muted",muted)
        effects=clampi(Armory.natural(settings.get_value("watch","effects",2),2),0,2)
        reduced=saved_flag("reduced")
    bells.stream=SOUNDS.ring
    bells.volume_db=-23
    add_child(bells)
    engine.volume_db=-12
    add_child(engine)
    music.stream=SCORE[0]
    music.volume_db=BATTLE_DB
    add_child(music)
    if audio_output: music.play()
    sync_music(0.0)
    for i in range(7):
        var voice=AudioStreamPlayer.new()
        add_child(voice)
        voice.volume_db=-10
        players.append(voice)
    var driver=RenderingServer.get_current_rendering_driver_name()
    var adapter=RenderingServer.get_video_adapter_name()
    var vendor=RenderingServer.get_video_adapter_vendor()
    if driver=="vulkan": driver_line="Native Vulkan"
    elif "angle" in (driver+" "+adapter+" "+vendor).to_lower(): driver_line="OpenGL ES via ANGLE"
    elif driver.begins_with("opengl"): driver_line="OpenGL · "+driver+" (ANGLE unconfirmed)"
    else: driver_line=driver
    adapter_line=adapter if adapter!="" else vendor
    print("Slayer renderer: ",driver," | ",vendor," | ",adapter)
    reset_watch()
    if not save_store.pending.is_empty():
        save_error=true
        pending_wallet=true
        flush_in=2.0
    if "campaigns" in OS.get_cmdline_user_args(): winter.open(self,Trip.Story.ROUTE,true)

func reset_watch(route:=0,number:=0,offset:=0) -> void:
    if pending_wallet: save_settings()
    winter.clear()
    engine.stop()
    bells.stop()
    m=Model.new()
    m.bag=inventory
    arsenal_view.clear()
    relic_blast.clear()
    pickups.clear()
    swap_hint=0.0
    patrol_floor.clear()
    post_floor.clear()
    knockout=patrol_floor
    if not m.to_chapter(route,number,offset): m.start_stage(0)
    m.wear_outfit()
    patrol_floor.intensity=effects
    post_floor.intensity=effects
    hitstop=0.0
    freeze_cooldown=0
    shake=0.0
    dust.clear()
    release_inputs()
    cue("chime")

var pending_wallet:=false
var flush_in:=0.0
var freeze_cooldown:=0.0

func save_settings() -> void:
    # Persist only recognized values, even after migrating an older save.
    settings=ConfigFile.new()
    settings.set_value("watch","best",best)
    settings.set_value("watch","muted",muted)
    settings.set_value("watch","music_muted",music_muted)
    settings.set_value("watch","effects",effects)
    settings.set_value("watch","reduced",reduced)
    inventory.write_to(settings)
    save_error=save_store.write(save_path,settings)!=OK
    pending_wallet=save_error
    if save_error: flush_in=2.0

func commit_best() -> void:
    if m.score>best or pending_wallet:
        best=maxi(best,m.score)
        save_settings()

# Hold the current song during shopping. Fade through silence on a change of scene.
func sync_music(dt:float) -> void:
    var hold:bool=music_muted or m.mode in [Model.Mode.PAUSE,Model.Mode.GUIDE,Model.Mode.ROUTES]
    bells.stream_paused=hold or m.mode!=Model.Mode.PLAY
    if muted or m.mode!=Model.Mode.PLAY or m.blocked() or inventory.equipped not in [6,20]:
        engine.stop()
    elif m.motor<=0 and engine.playing:
        engine.stop()
        cue("brake")
    if music.stream_paused!=hold: music.stream_paused=hold
    if hold: return
    var level:=BATTLE_DB if m.mode==Model.Mode.PLAY else CAMP_DB
    if m.mode==Model.Mode.PLAY:
        var track:int=2 if m.in_court else (m.stage/2+m.trip.route)%2
        if music.stream!=SCORE[track]:
            music.volume_db=move_toward(music.volume_db,-44,dt*150)
            if music.volume_db>-44: return
            music.stream=SCORE[track]
            if audio_output: music.play()
    if music.volume_db!=level:
        music.volume_db=move_toward(music.volume_db,level,dt*(94.0 if music.volume_db<CAMP_DB else 21.0))

func cue(name:String) -> void:
    if not audio_output: return
    if name=="pulse": name="hit"
    if name=="freeze": name="shatter"
    if name=="cut" and inventory.equipped in [6,20]:
        if muted: return
        if not engine.playing:
            engine.stream=SOUNDS.mower if inventory.equipped==6 else SOUNDS.whirr
            engine.pitch_scale=.96 if inventory.equipped==6 else 1.26
            engine.play()
        return
    var pitch:=1.0
    if name=="cut":
        pitch=.85+inventory.equipped*.013
        if inventory.equipped>20: name="whip"
        if inventory.item().has("cue"):
            name=inventory.item().cue
            pitch=1.0
        match inventory.item().key:
            "mower": name="mower"
            "comet","claw","prism": name="hatch"
            "axe","hammer","spring": name="smash"
            "saber","storm": name="saber"
    if muted or not SOUNDS.has(name) or players.is_empty(): return
    var player=players[sound_slot]
    sound_slot=(sound_slot+1)%players.size()
    player.stream=SOUNDS[name]
    player.pitch_scale=rng.randf_range(.94,1.06) if name in ["cut","hit","jump"] else pitch
    player.play()

func sparks(px:float, h:float, count:int, color:Color) -> void:
    if effects==0: return
    for i in range(count if effects==2 else maxi(1,count/3)):
        if dust.size()>100: dust.pop_front()
        dust.append({"p":Vector2(px,Model.GROUND-h),"v":Vector2(rng.randf_range(-108,108),
            rng.randf_range(-148,5)),"life":rng.randf_range(.20,.55),"color":color})

func leave_patrol() -> void:
    if m.arena>=Model.Endless.CLASSIC_COUNT or m.trip.route in [1,2,3,4,5]:
        patrol_floor.forget(m.arena)
    else:
        patrol_floor.archive(self,m.arena)

func clear_round() -> void:
    if knockout==patrol_floor: leave_patrol()
    post_floor.clear()
    knockout=patrol_floor
    winter.clear()
    relic_blast.clear()
    pickups.clear()
    dust.clear()
    release_inputs()

func consume_events() -> void:
    if m.events.is_empty(): return
    var hits:=0
    var falls:=0
    var group:bool=m.events.size()>=4
    for e in m.events:
        var name:String=e[0]
        if name=="resolved":
            pickups.append({"p":Vector2(m.x,293),"amount":100,"life":.87})
            save_settings()
        elif name=="post":
            leave_patrol()
            winter.clear_reactions()
            knockout=post_floor
            pickups.clear()
            dust.clear()
            swap_hint=0
            release_inputs()
            cue("chime")
        elif name=="clash": cue("ring" if m.boss_profile>=25 else "saber")
        elif name=="faceoff" or name=="duel":
            if name=="faceoff" and m.in_court:
                if knockout==patrol_floor: leave_patrol()
                post_floor.clear()
                knockout=post_floor
                pickups.clear()
                dust.clear()
                winter.clear_reactions()
            release_inputs()
            swap_hint=0
            cue("warning" if name=="faceoff" else "smash")
        elif name=="arc" or name=="blast":
            arsenal_view.event(self,e)
            if name=="blast": sparks(e[1],e[2]+10,12,Color("#ff9a3c"))
        elif name=="down":
            if falls==0: cue("coin")
            var variant:int=posmod(e[9]+e[10]+e[4]+m.kills+["low","sweep","slam","lift","burst"].find(e[7]),6)
            winter.react(self,e,variant,falls==0)
            # Adult finishers: the greatsword execution and boss finales get the sever sound.
            if effects!=0 and Trip.material(e[4])=="adult" and (e[7]=="behead" or knockout.quake>0): cue("sever")
            if knockout.quake>0:
                if not reduced: shake=maxf(shake,knockout.quake)
                knockout.quake=0.0
            # The Dreidel keeps its intact fall; the explosion is drawn around it.
            if Trip.material(e[4])=="relic":
                relic_blast.start(Vector2(clampf(e[1],40,920),Model.GROUND-e[8]-40),effects,reduced)
                if effects!=0: cue("relic")
            falls+=1
            # Stack nearby payouts above the spray when one attack clears a group.
            var pos:=Vector2(clampf(e[1]-17,27,880),Model.GROUND-e[2]-28)
            for coin in pickups:
                if absf(coin.p.x-pos.x)<84: pos.y=minf(pos.y,coin.p.y-29)
            pickups.append({"p":pos,"amount":e[3],"life":.87})
            if not pending_wallet:
                pending_wallet=true
                flush_in=.22
        elif name=="switch":
            cue("dash")
            save_settings()
        elif name=="hatch":
            sparks(e[1],e[2],27,Color("#bdfb79"))
            cue("hatch")
        elif name=="parry":
            sparks(e[1],e[2],8,Color("#74f2ff"))
            cue("chime")
        elif name=="slam":
            cue("warning")
            sparks(e[1],e[2],17,AMBER)
            shake=0.20
        else:
            if name!="hit" or hits==0: cue(name)
            if name=="hit":
                hits+=1
                if hits==1 and not group and freeze_cooldown<=0 and e[5] not in [6,20] and not reduced:
                    hitstop=.014
                    freeze_cooldown=.19
                var variation:int=(e[5]+e[6]+e[3])%3
                if hits<=2 and not reduced: knockout.impact(Vector2(e[1],402-e[2]),e[3],e[4],variation,rng)
                var color:Color=winter.palette[(e[5]+variation)%6]
                sparks(e[1],e[2],3 if group else 5+4*variation,color)
                shake=.08
            elif name=="hurt":
                sparks(e[1],e[2],10,Color("#fb9161"))
                shake=.16
            elif name=="dash": sparks(e[1],e[2],7,TEAL)
    m.events.clear()

func _physics_process(dt:float) -> void:
    if pending_wallet:
        flush_in-=dt
        if flush_in<=0 or ( not save_error and m.mode!=Model.Mode.PLAY): save_settings()
    freeze_cooldown=maxf(0,freeze_cooldown-dt)
    if m.mode!=Model.Mode.PAUSE: local_time+=dt
    fps_time+=dt
    if fps_time>.55:
        fps_time=0.0
        fps_sample=Engine.get_frames_per_second()
    if m.mode==Model.Mode.SHOP: shop_view.tick(self,dt)
    if m.mode in [Model.Mode.PLAY,Model.Mode.LOST]:
        winter.tick(self,dt)
        arsenal_view.tick(dt)
        relic_blast.tick(dt)
    if m.mode==Model.Mode.PLAY:
        var left=held("left") or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
        var right=held("right") or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
        var axis=float(int(right)-int(left))
        var duck:=held("duck") or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
        if not Input.get_connected_joypads().is_empty():
            var pad:int=Input.get_connected_joypads()[0]
            duck=duck or Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_DOWN) or Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)>.65
            if absf(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X))>.25: axis=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
            if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT): axis=-1
            if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT): axis=1
        m.crouch(duck)
        swap_hint=maxf(0,swap_hint-dt)
        if hitstop>0:
            hitstop-=dt
        else:
            if held("cut") or Input.is_physical_key_pressed(KEY_J) or Input.is_physical_key_pressed(KEY_SPACE): m.attack()
            m.step(dt,axis)
        if m.mode!=Model.Mode.PLAY:
            release_inputs()
            overlay_choice=0
            if m.mode==Model.Mode.SHOP:
                focus_shop()
                best=maxi(best,m.score)
                save_settings()
            else: commit_best()
    if m.mode not in [Model.Mode.PAUSE,Model.Mode.GUIDE,Model.Mode.ROUTES]:
        knockout.tick(dt)
        if knockout.settled() and (not knockout.pieces.is_empty() or not knockout.splashes.is_empty()):
            knockout.archive(self,m.arena)
        shake=maxf(0,shake-dt)
        for coin in pickups:
            coin.life-=dt
            coin.p.y-=dt*56
        pickups=pickups.filter(func(c): return c.life>0)
        for particle in dust:
            particle.p+=particle.v*dt
            particle.v.y+=290*dt
            particle.life-=dt
        dust=dust.filter(func(p):return p.life>0)
    consume_events()
    sync_music(dt)
    queue_redraw()

func release_inputs() -> void:
    fingers.clear()
    mouse_action=""

func held(action:String) -> bool:
    return mouse_action==action or fingers.find_key(action)!=null

func toggle_pause() -> void:
    if m.mode==Model.Mode.PLAY:
        m.mode=Model.Mode.PAUSE
        overlay_choice=0
        release_inputs()
        commit_best()
    elif m.mode==Model.Mode.PAUSE: m.mode=Model.Mode.PLAY
    sync_music(0.0)

func _notification(what:int) -> void:
    if leaving: return
    if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        if pending_wallet: save_settings()
        if m!=null and m.mode==Model.Mode.PLAY:
            toggle_pause()
    elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
        if m.mode==Model.Mode.PLAY or m.mode==Model.Mode.PAUSE: toggle_pause()
        elif m.mode==Model.Mode.ROUTES: winter.key(self,KEY_ESCAPE)
        elif m.mode==Model.Mode.GUIDE: guide.back(self)
        elif m.mode==Model.Mode.SHOP: overlay_action(CONTINUE_ACTION)
        else: return_to_camp()

func action_at(p:Vector2) -> String:
    for key in CONTROLS:
        if CONTROLS[key].has_point(p): return key
    return ""

func act(action:String) -> void:
    match action:
        "jump": m.jump()
        "cut": m.attack()
        "dash": m.evade()
        "duck": m.crouch(true)
        "swap":
            if not m.cycle_owned(1): swap_hint=1.4
        "pause": toggle_pause()

func focus_shop() -> void:
    selection=inventory.equipped
    for i in Armory.PAGES.size():
        var pos:int=Armory.PAGES[i].find(selection)
        if pos>=0:
            page=i
            overlay_choice=pos
            break
    shop_view.reset()
    release_inputs()

func choose_card(slot:int) -> void:
    if slot<0 or slot>=Armory.PAGES[page].size(): return
    var item:int=Armory.PAGES[page][slot]
    if item!=selection: shop_view.reset()
    selection=item
    overlay_choice=slot

func change_page(direction:int) -> void:
    page=posmod(page+direction,Armory.PAGES.size())
    choose_card(0)
    cue("dash")

func card_rect(i:int) -> Rect2:
    return Rect2(29+(i%2)*277,100+floori(i/2.0)*84,267,76)

func overlay_action(i:int) -> void:
    match m.mode:
        Model.Mode.SHOP:
            if i>=0 and i<PAGE_SIZE: choose_card(i)
            elif i==TRY_ACTION:
                shop_view.try_swing(self,selection)
                overlay_choice=Armory.PAGES[page].find(selection)
            elif i==CONTINUE_ACTION+1 or i==CONTINUE_ACTION+2:
                change_page(-1 if i==CONTINUE_ACTION+1 else 1)
            elif i==BUY_ACTION and selection!=inventory.equipped:
                if m.buy(selection): save_settings()
                else: cue("warning")
            elif i==CONTINUE_ACTION:
                shop_view.reset()
                if m.skip_chest(): clear_round()
                m.leave_shop()
                if m.mode==Model.Mode.SUPPLY and m.campaign_complete():
                    winter.open(self,m.trip.route,true,true)
                overlay_choice=0
                release_inputs()
        Model.Mode.SUPPLY:
            if i<0 or i>=3: return
            clear_round()
            m.take_upgrade(i)
        Model.Mode.PAUSE:
            if i==0: toggle_pause()
            elif i==1:
                muted=not muted
                if muted:
                    for p in players: p.stop()
                else: cue("chime")
                save_settings()
            elif i==2: return_to_camp()
            elif i==3:
                guide.open(self)
            elif i==4:
                music_muted=not music_muted
                save_settings()
            elif i==5: winter.open(self,m.trip.route)
            elif i==6:
                effects=(effects+1)%3
                for floor_fx in [patrol_floor,post_floor]:
                    floor_fx.clear()
                    floor_fx.intensity=effects
                dust.clear()
                winter.clear_reactions()
                save_settings()
            elif i==7:
                reduced=not reduced
                save_settings()
        Model.Mode.GUIDE:
            m.mode=guide.return_mode
            overlay_choice=0
        Model.Mode.LOST:
            if i==0: return_to_camp()
            elif i==1: reset_watch(m.trip.route,m.stage if m.trip.route>0 else 0,m.trip.offset)
            elif i==2:
                m.shop()
                focus_shop()

func overlay_tap(p:Vector2) -> void:
    var choices:Array=[]
    match m.mode:
        Model.Mode.SHOP:
            for i in PAGE_SIZE: choices.append(card_rect(i))
            choices.append_array([BUY,CONTINUE,PREVIOUS_PAGE,NEXT_PAGE,ShopView.TRY_RECT])
        Model.Mode.SUPPLY: choices=SUPPLIES
        Model.Mode.ROUTES: winter.tap(self,p)
        Model.Mode.PAUSE: choices=[RESUME,SOUND,CAMP,GUIDE,MUSIC,Winter.CHAPTER,Winter.FX,Winter.MOTION]
        Model.Mode.GUIDE: guide.tap(self,p)
        Model.Mode.LOST: choices=[RETURN,AGAIN,OPEN_SHOP]
    for i in choices.size():
        if choices[i].has_point(p):
            if m.mode==Model.Mode.SHOP and i<PAGE_SIZE and i>=Armory.PAGES[page].size(): return
            overlay_choice=i
            overlay_action(i)
            return

func pointer(id:int,p:Vector2,pressed:bool) -> void:
    if not pressed:
        if id== -1: mouse_action=""
        else: fingers.erase(id)
        return
    if m.mode!=Model.Mode.PLAY:
        overlay_tap(p)
        return
    if m.trip.arrival>0:
        m.trip.arrival=0
        release_inputs()
        return
    if m.intro_left>0:
        m.end_intro()
        release_inputs()
        return
    var action=action_at(p)
    if id==-1: mouse_action=action
    else: fingers[id]=action
    act(action)

func shop_key(key:int) -> void:
    if key in [KEY_ESCAPE,KEY_BACKSPACE]:
        overlay_action(CONTINUE_ACTION)
    elif key in [KEY_Q,KEY_PAGEUP,KEY_E,KEY_PAGEDOWN]:
        change_page(-1 if key in [KEY_Q,KEY_PAGEUP] else 1)
    elif key>=KEY_1 and key<=KEY_9: choose_card(key-KEY_1)
    elif key==KEY_0: choose_card(9)
    elif key==KEY_T: overlay_action(TRY_ACTION)
    elif key in [KEY_ENTER,KEY_SPACE]:
        overlay_action(BUY_ACTION if overlay_choice<PAGE_SIZE else overlay_choice)
    elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D,KEY_UP,KEY_W,KEY_DOWN,KEY_S,KEY_TAB]:
        var size:int=Armory.PAGES[page].size()
        var i:=overlay_choice
        if key==KEY_TAB:
            i=(i+1)%(CONTINUE_ACTION+1)
            if i==size: i=BUY_ACTION
        elif i>=PAGE_SIZE:
            if key in [KEY_LEFT,KEY_A]: i=Armory.PAGES[page].find(selection)
            else: i=CONTINUE_ACTION if i==BUY_ACTION else BUY_ACTION
        elif key in [KEY_LEFT,KEY_A]: i=posmod(i-1,size)
        elif key in [KEY_RIGHT,KEY_D]: i=BUY_ACTION if i%2 or i+1>=size else i+1
        elif key in [KEY_UP,KEY_W]: i=posmod(i-2,size)
        else: i=CONTINUE_ACTION if i>=size-2 else i+2
        if i<PAGE_SIZE: choose_card(i)
        else: overlay_choice=i

func _input(e:InputEvent) -> void:
    if e is InputEventScreenTouch:
        pointer(e.index,e.position,e.pressed)
    elif e is InputEventScreenDrag and fingers.has(e.index):
        if fingers[e.index] in["left","right","duck",""]:
            var target:=action_at(e.position)
            fingers[e.index]=target if target in["left","right","duck"] else ""
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        pointer(-1,e.position,e.pressed)
    elif e is InputEventKey and e.pressed and not e.echo:
        var key=e.keycode
        if m.mode==Model.Mode.ROUTES: winter.key(self,key)
        elif m.mode==Model.Mode.PLAY and m.trip.arrival>0: m.trip.arrival=0
        elif m.mode==Model.Mode.SHOP:
            shop_key(key)
        elif m.mode==Model.Mode.GUIDE: guide.key(self,key)
        elif m.mode==Model.Mode.PLAY and m.intro_left>0 and key in [KEY_SPACE,KEY_ENTER,KEY_J]:
            m.end_intro()
        elif key in [KEY_ESCAPE,KEY_P]:
            if m.mode in [Model.Mode.PLAY,Model.Mode.PAUSE]: toggle_pause()
        elif m.mode==Model.Mode.PLAY:
            if key in [KEY_UP,KEY_W]: act("jump")
            elif key==KEY_K: act("dash")
            elif key in [KEY_J,KEY_SPACE]: act("cut")
            elif key==KEY_E: act("swap")
            elif key==KEY_Q:
                if not m.cycle_owned(-1): swap_hint=1.4
            elif key>=KEY_1 and key<=KEY_9: m.select_owned(key-KEY_1)
            elif key==KEY_0: m.select_owned(Armory.PAGES[0][9])
            elif key in SHORTCUTS: m.select_owned(SHORTCUTS.find(key))
        elif m.mode==Model.Mode.PAUSE and key==KEY_G:
            overlay_action(3)
        else:
            if key in [KEY_1,KEY_2,KEY_3]: overlay_action(key-KEY_1)
            elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
                var count=8 if m.mode==Model.Mode.PAUSE else 3
                overlay_choice=posmod(overlay_choice+(-1 if key in [KEY_LEFT,KEY_A] else 1),count)
            elif key in [KEY_ENTER,KEY_SPACE]: overlay_action(overlay_choice)
    elif e is InputEventJoypadButton and e.pressed:
        if m.mode==Model.Mode.ROUTES:
            winter.key(self,{JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_G,JOY_BUTTON_Y:KEY_R}.get(e.button_index,0))
        elif m.mode==Model.Mode.PLAY and m.trip.arrival>0: m.trip.arrival=0
        elif m.mode==Model.Mode.SHOP:
            var keys={JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_UP:KEY_UP,
                JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
                JOY_BUTTON_X:KEY_T,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_START:KEY_ESCAPE,
                JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E}
            shop_key(keys.get(e.button_index,0))
        elif m.mode==Model.Mode.GUIDE:
            guide.key(self,{JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
                JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_LEFT_SHOULDER:KEY_Q,
                JOY_BUTTON_RIGHT_SHOULDER: KEY_E,JOY_BUTTON_A: KEY_ENTER,JOY_BUTTON_X: KEY_T,JOY_BUTTON_B: KEY_ESCAPE,
                JOY_BUTTON_START:KEY_ESCAPE}.get(e.button_index,0))
        elif m.mode==Model.Mode.PLAY and m.intro_left>0 and e.button_index in [JOY_BUTTON_A,JOY_BUTTON_X]:
            m.end_intro()
        elif e.button_index==JOY_BUTTON_START: toggle_pause()
        elif m.mode==Model.Mode.PLAY:
            if e.button_index==JOY_BUTTON_A: act("jump")
            elif e.button_index==JOY_BUTTON_X: act("cut")
            elif e.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_Y]: act("swap")
            elif e.button_index in [JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER]: act("dash")
        else:
            var count=8 if m.mode==Model.Mode.PAUSE else 3
            if e.button_index==JOY_BUTTON_DPAD_LEFT: overlay_choice=posmod(overlay_choice-1,count)
            elif e.button_index==JOY_BUTTON_DPAD_RIGHT: overlay_choice=(overlay_choice+1)%count
            elif e.button_index==JOY_BUTTON_A: overlay_action(overlay_choice)

func words(x:float,y:float,txt:String,size:int,col:Color=PAPER,heavy:=false,width:float=-1.0,align:=HORIZONTAL_ALIGNMENT_LEFT) -> void:
    draw_string(headline if heavy else font,Vector2(x,y),txt,align,width,size,col)

func box(r:Rect2, fill:Color, edge:Color) -> void:
    draw_rect(r,fill)
    draw_rect(r,edge,false,1.5)

func button(r:Rect2,txt:String,selected:bool=false) -> void:
    box(r,AMBER if selected else Color("#203c3f"),AMBER if selected else Color("#66837a"))
    words(r.position.x,r.get_center().y+8,txt,22,INK if selected else PAPER,true,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func actor(row:int,frame:int,px:float,h:float,face:int,scale_factor:float,flash:float=0) -> void:
    var base=Vector2(px,Model.GROUND-h)
    draw_set_transform(base,0,Vector2(face,1)*scale_factor)
    var tint=Color(1.65,1.55,1.25) if flash>0 and not reduced else Color.WHITE
    draw_texture_rect_region(CAST,Rect2(-64,-122,128,128),Rect2(256*posmod(frame,8),256*row,256,256),tint)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func patrol_actor(profile:int,frame:int,base:Vector2,face:int,scale_factor:float,flash:=0.0,fade:=Color.WHITE,angle:=0.0) -> void:
    if profile>=25:
        winter.actor(self,profile,frame,base,face,scale_factor,Color(1.55,1.45,1.1) if flash>0 and not reduced else fade,angle)
        return
    draw_set_transform(base,angle,Vector2(face,1)*scale_factor)
    var tint=Color(1.65,1.55,1.25) if flash>0 and not reduced else Color.WHITE
    var split:=floori(PATROL.get_height()/256.0)
    var sheet:=COMMAND if profile>=split else PATROL
    var row:=profile-split if profile>=split else profile
    draw_texture_rect_region(sheet,Rect2(-64,-122,128,128),Rect2(256*frame,256*row,256,256),tint*fade)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func shadow_at(px: float,rad: float,footing:=0.0) -> void:
    draw_set_transform(Vector2(px,Model.GROUND+2-footing),0,Vector2(1,0.14))
    draw_circle(Vector2.ZERO,rad,Color(0.03,.07,.08,.50))
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func game_world() -> void:
    if m.trip.map_index>=0: winter.world(self)
    else:
        draw_texture_rect(GROUNDS[m.arena],Rect2(0,0,960,540),false)
        for i in 12:
            var p=Vector2(fposmod(i*89+local_time*(4+i%3),954),255+sin(i*2.7+local_time*.65)*74)
            draw_circle(p,1.2,Color(1,.83,.47,.37+.16*sin(i+local_time)))
        if m.arena in [3,4,7]:
            for i in 42:
                var p=Vector2(fposmod(i*169+sin(local_time+i)*17,960),fposmod(i*97+local_time*46,408))
                if m.arena==3: p.y=407-p.y
                var tint:Color=Color("#ffb149") if m.arena==3 else Color("#b9efff")
                draw_circle(p,1.6,tint)
    winter.encounter_overlays(self)
    if m.command_post:
        draw_rect(Rect2(0,0,960,425),Color(.07,.015,.035,.24))
        for px in [114,846]:
            var hue:=Color(Boss.CARDS[m.boss_profile][Boss.COLOR])
            var flag:=PackedVector2Array([Vector2(px-23,88),Vector2(px+23,88),Vector2(px+23,198),Vector2(px,181),Vector2(px-23,198)])
            draw_colored_polygon(flag,Color("#18232d"))
            draw_polyline(flag,hue,2)
            draw_arc(Vector2(px,139),14,0,TAU,22,hue,2)
            draw_line(Vector2(px,121),Vector2(px,157),hue,4)
    knockout.paint(self,m.arena)
    winter.paint_reactions(self)
    relic_blast.paint(self)
    shadow_at(m.x,26,m.footing)
    for e in m.enemies:
        if e.hp<=0: continue
        shadow_at(e.x,40 if e.kind==3 else 20)
        var sz:float=Model.SCALE[e.profile] if e.profile<25 else Trip.size(e.profile)
        if e.kind==3 and e.state=="special":
            ArtView.paint(self,e,sz)
            continue
        if e.state=="tell":
            var pulse=.6+.35*sin(local_time*19)
            var top=Vector2(e.x,Model.GROUND-e.h-(111*sz))
            draw_circle(top,8+2*pulse,Color("#734636"))
            draw_line(top+Vector2(0,-5),top+Vector2(0,2),PAPER,2)
            draw_circle(top+Vector2(0,5),1.3,PAPER)
            if e.kind==3: draw_arc(Vector2(e.x,Model.GROUND),36+15*(1-e.timer),PI,TAU,23,AMBER,2)
        var frame:int=int(e.phase)%8
        if e.state=="tell":
            frame=8+clampi(int((1-e.timer/m.windup(e.kind))*6),0,5)
        elif e.state=="recover":
            frame=14 if e.timer>.28 else 15
        var p:=Vector2(e.x,Model.GROUND-e.h)
        if e.profile==52: frame=0 if reduced else int(local_time*12)%20
        if e.decoy>0: patrol_actor(e.profile,frame,Vector2(960-p.x,p.y),-e.face,sz,0,Color(1,1,1,.48))
        if e.ward: draw_arc(p-Vector2(0,42),51,0,TAU,18,TEAL,3)
        var tilt:float=-e.face*e.flash*1.4 if not reduced else 0
        patrol_actor(e.profile,frame,p,e.face,sz,e.flash,Color.WHITE,tilt)
        winter.enemy_gear(self,e)
        if e.chill>0:
            draw_arc(Vector2(e.x,Model.GROUND-46),34,-2.8,1.2,17,Color("#8af3ff"),2,true)
    var hero_frame=int(m.walk_phase) if absf(m.walk_input)>.05 else 0
    if not m.grounded(): hero_frame=1 if m.vy>0 else 5
    var blink:=1.0 if m.invuln>=0.28 and int(m.invuln*12)%2==1 else 0.0
    actor(2 if m.ducking else int(m.dash>0),hero_frame,m.x,m.height,m.facing,1,blink)
    held_gear()
    if m.shield>0:
        draw_arc(Vector2(m.x,Model.GROUND-m.height-47),54,0,TAU,44,Color("#9cdbea99"),2,true)
    for b in m.bolts:
        var p:=Vector2(b.x,402-b.h)
        var c:Color=winter.palette[b.slot%6] if b.slot!=32 else (AMBER if b.h>35 else Winter.VIOLET)
        draw_line(p,p-Vector2(signf(b.v)*35,0),c,6)
        if b.slot==35:
            for side in[-1,1]: draw_line(p,p+Vector2(-13*signf(b.v),side*7),PAPER,3)
        elif b.slot==27: winter.gear(self,27,p-Vector2(32,0),0,0.4,1,int(local_time*20))
        else: draw_circle(p,6,PAPER)
    arsenal_view.world(self)
    for egg in m.eggs:
        var center=Vector2(egg.x,Model.GROUND-egg.h)
        draw_set_transform(center,local_time*4,Vector2.ONE)
        draw_circle(Vector2.ZERO,12,Color("#412e55"))
        draw_circle(Vector2.ZERO,10,Color("#bbff76"))
        draw_circle(Vector2(-3,-4),3,Color("#faffdd"))
        draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    for shot in m.shots:
        if shot.delay>0: continue
        var p=Vector2(shot.x,Model.GROUND-shot.h)
        if shot.has("style"):
            winter.tracer(self,shot,p)
        elif shot.kind==1:
            var s=signf(shot.v)
            draw_colored_polygon(PackedVector2Array([p+Vector2(-21*s,8),p+Vector2(-7*s,-5),p+Vector2(6*s,-22),p+Vector2(10*s,7)]),AMBER)
        else:
            draw_line(p-Vector2(signf(shot.v)*17,0),p,Color("#df7348"),3)
            draw_circle(p,5,AMBER)
            draw_circle(p,2,PAPER)
    for part in dust:
        draw_line(part.p,part.p-part.v*.035,part.color,2)
    if shake>.10 and not reduced and effects>0: draw_rect(Rect2(0,0,960,540),Color(.83,.42,.18,.045))
    # One boss-finale flash over the whole frame; reduced motion never sets it.
    if knockout.glare>0 and not reduced: draw_rect(Rect2(0,0,960,540),Color(1,.97,.9,minf(.38,knockout.glare*2.4)))

func paint_gear(index:int,anchor:Vector2,angle:float,zoom:float,face:int=1,length_scale:float=1.0) -> void:
    if (index>=Model.Arsenal.FIRST and index<Armory.ITEMS.size()) or Model.Arsenal.is_outfit(index):
        arsenal_view.paint(self,index,anchor,angle,zoom,face,length_scale)
        return
    if index==6 or index>=20:
        winter.gear(self,index,anchor,angle,zoom,face,0)
        return
    draw_set_transform(anchor,angle*face,Vector2(face*length_scale,1)*zoom)
    draw_texture_rect_region(GEAR,Rect2(-16,-34,144,88),Rect2(0,176*index,288,176))
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

# The command post is a separate scene with its own retained ground artwork.
# Never carry its presentation into a mixed wave, even during a queued swap.
func cabinet_active() -> bool:
    if not m.command_post or knockout!=post_floor or m.boss_profile not in Boss.LEADERS: return false
    if not ShopView.ORIGINALS.has(inventory.item().key): return false
    for foe in m.enemies:
        if foe.profile not in Boss.LEADERS: return false
    return true

func held_gear() -> void:
    var hand:=Vector2(m.x+m.facing*(37 if m.dash>0 else 27),Model.GROUND-m.height-(42 if m.dash>0 else 50))
    if m.ducking: hand=Vector2(m.x+30*m.facing,Model.GROUND-m.height-11)
    var key:String=inventory.item().key
    var active:bool=m.slash>0
    var progress:float=1-m.slash/m.swing_time
    var angle:float=-.76
    var size:=1.0
    var extension:=1.0
    if m.switch_time>.16 and m.old_item>=0 and not active:
        paint_gear(m.old_item,hand,.75*(.28-m.switch_time)/.12,clampf((m.switch_time-.16)/.12,.1,1),m.facing)
        return
    if inventory.equipped>=Model.Arsenal.FIRST:
        arsenal_view.held(self,inventory.equipped,hand,active,progress)
        return
    if inventory.equipped==6 or inventory.equipped>=20:
        if inventory.equipped==6 and m.ducking: hand=Vector2(m.x+15*m.facing,Model.GROUND-m.height-47)
        winter.special(self,inventory.equipped,hand,m.facing,1.0,progress,active)
        return
    if cabinet_active():
        var sweep:float=progress if m.combo_step!=2 else 1.0-progress
        if key=="comet":
            angle=lerpf(-.67,.58,progress) if active else -.46
            if m.ducking: angle=-.14
            extension=(41.0+148.0*m.stretch())/90.0
            if active:
                var tip:=hand+Vector2(cos(angle)*m.facing,sin(angle))*90*extension
                draw_circle(tip,12,Color("#9efc763c"))
        elif active:
            angle=lerpf(-1.50,.47,sweep)
            if m.ducking: angle=lerpf(-.63,-.1,sweep)
        shop_view.paint_item(self,inventory.equipped,hand,angle,1.0,extension,m.facing)
        return
    if key=="comet":
        # A floating core travels on an arc of starlight. Its center follows the live reach.
        angle=lerpf(-.56,.36,progress) if active else -.35
        if m.ducking: angle=-.17
        var radius:float=41.0+148.0*m.stretch()
        var ray:=Vector2(m.facing*cos(angle),sin(angle))
        var tip:=hand+ray*radius
        for i in 10:
            var u:=i/10.0
            var p:=hand.lerp(tip,u)
            p.y+=sin(u*PI)*cos(local_time*8+u*7)*6
            draw_circle(p,2+u*4,Color(.65,.51,.98,.38+u*.48))
        var scale_factor:=.72+.28*m.stretch()
        paint_gear(inventory.equipped,tip-ray*60*scale_factor,angle,scale_factor,m.facing)
        return
    if key=="claw":
        angle=lerpf(-.67,.58,progress) if active else -.46
        if m.ducking: angle=-.14
        var reach:float=41.0+148.0*m.stretch()
        var jaw_scale:=minf(1.0,(reach-14.0)/76.0)
        var jaw:float=reach-90.0*jaw_scale
        draw_set_transform(hand,angle*m.facing,Vector2(m.facing,1))
        var tether:float=jaw+49*jaw_scale
        draw_line(Vector2(12,0),Vector2(tether,0),Color("#282448"),8)
        draw_line(Vector2(12,0),Vector2(tether,0),Color("#5bf2d8"),3)
        draw_texture_rect_region(GEAR,Rect2(-16,-34,40,88),Rect2(0,1760,80,176))
        draw_texture_rect_region(GEAR,Rect2(jaw+40*jaw_scale,-34*jaw_scale,88*jaw_scale,88*jaw_scale),Rect2(112,1760,176,176))
        draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
        return
    elif key=="sun" and active:
        var a:=progress*TAU
        hand=Vector2(m.x,Model.GROUND-m.height-53)+Vector2(cos(a)*m.facing*79,sin(a)*27)
        angle=a+PI/2
        hand-=Vector2(cos(angle)*m.facing,sin(angle))*42
    elif key=="hook":
        angle=-.08
        extension=.55+.8*m.stretch()
    elif key=="pike":
        angle=-.07
        size=.79+.24*sin(progress*PI) if active else .79
    elif active:
        if key=="spring": extension=.94+.14*sin(progress*TAU)
        var direction:=1 if m.combo_step!=2 else -1
        angle=lerpf(-1.53,.52,progress if direction==1 else 1-progress)
        if m.ducking: angle=lerpf(-.77,-.14,progress if direction==1 else 1-progress)
        var start:=angle-.73*direction
        if m.facing<0:
            start=PI-start
            angle=PI-angle
        var glow:=Color(.98,.82,.51,.65)
        if key=="prism": glow=Color("#ff85d5")
        if key in ["saber","storm"]:glow=Color(.36,.91,1,.85)
        draw_arc(hand,inventory.item().reach-20,start,angle,18,glow,3,true)
        if m.facing<0:angle=PI-angle
        if key=="scythe" or (key=="hammer" and m.combo_step==3):
            draw_arc(Vector2(m.x,hand.y),inventory.item().reach,-PI,0,28,glow,3,true)
        if key=="storm" and m.combo_step==3:
            var points=PackedVector2Array([hand])
            for i in range(1,13):
                points.append(hand+Vector2(m.facing*i*20,sin(i*17+local_time*52)*11))
            draw_polyline(points,glow,5,true)
    paint_gear(inventory.equipped,hand,angle,size,m.facing,extension)

func coin_mark(center:Vector2) -> void:
    draw_circle(center,11,Color("#8e5324"))
    draw_circle(center,9,Color("#ffce65"))
    draw_arc(center,6,0,TAU,16,Color("#c5802e"),1.5,true)
    draw_line(center-Vector2(0,3),center+Vector2(0,3),Color("#9a5a24"),2)

func stage_label() -> String:
    return "STAGE " if m.trip.route==Trip.Story.ROUTE else "ROUND "

func hud() -> void:
    for coin in pickups:
        var p:Vector2=coin.p
        coin_mark(p)
        var top_roll:bool=coin.amount>=Armory.MAX_BOUNTY
        if top_roll:
            draw_arc(p,14+(1-coin.life)*9,0,TAU,22,Color(1,.79,.29,coin.life),2)
        var amount:String="+%d"%coin.amount
        var size:=21 if top_roll else 19
        draw_string_outline(headline,p+Vector2(15,7),amount,HORIZONTAL_ALIGNMENT_LEFT,-1,size,6,INK)
        words(p.x+15,p.y+7,amount,size,AMBER if top_roll else PAPER,true)
    box(Rect2(518,15,144,73),Color("#13272bee"),Color("#526d69"))
    coin_mark(Vector2(541,37))
    guide.fit(self,561,44,str(inventory.coins),20,AMBER,true,93)
    var label:String=shop_view.title_for(inventory.equipped) if cabinet_active() else inventory.item().name
    guide.fit(self,527,72,label,15,PAPER,true,129)
    box(Rect2(20,15,277,73),Color("#13272bee"),Color("#526d69"))
    words(33,39,stage_label()+"%d" % (m.stage+1),15,TEAL,true)
    words(163,39,"PACE +%d%%"%floori(m.tempo*100+.0001),14,AMBER,true,120,HORIZONTAL_ALIGNMENT_RIGHT)
    guide.fit(self,33,69,m.location_name(),22,PAPER,true,251)
    box(Rect2(314,15,189,73),Color("#13272bee"),Color("#526d69"))
    words(327,40,"VITALITY    %d / %d" % [m.hp,m.max_hp],15,PAPER,true)
    draw_rect(Rect2(327,53,161,14),Color("#395054"))
    draw_rect(Rect2(327,53,161.0*m.hp/m.max_hp,14),AMBER)
    if m.max_hp<=24:
        for i in range(1,m.max_hp):
            draw_rect(Rect2(327+i*161.0/m.max_hp,53,2,14),INK)
    if m.trip.map_index>=Model.Endless.RIVER:
        draw_rect(Rect2(20,95,184,53 if m.revives>0 or m.shield>0 else 28),Color("#13272bdf"))
    if m.revives>0 or m.shield>0:
        words(27,140,"Shield %d  ·  Revive %d"%[m.shield,m.revives],15,TEAL,true)
    box(Rect2(677,15,189,73),Color("#13272bee"),Color("#526d69"))
    words(690,39,"SCORE",15,TEAL,true)
    guide.fit(self,690,69,"%06d"%m.score,23,PAPER,true,166)
    box(CONTROLS.pause,Color("#14292deb"),Color("#6b847a"))
    for xx in [899,910]:draw_rect(Rect2(xx,32,5,20),PAPER)
    if m.combo>=2:
        words(766,115,"%d HIT"%m.combo,23,AMBER,true)
        var streak:float=clampf(m.combo_time/1.65,0,1)
        draw_rect(Rect2(766,121,95,3),Color("#253e40"))
        draw_rect(Rect2(766,121,95*streak,3),AMBER)
    if m.finish_delay>0:
        box(Rect2(331,163,298,47),Color("#10262bf4"),AMBER)
        words(331,194,stage_label()+"%d CLEAR"%(m.stage+1),22,PAPER,true,298,HORIZONTAL_ALIGNMENT_CENTER)
    var boss=null
    for e in m.enemies:
        if e.kind==3:boss=e
    if boss:
        var legacy:bool=boss.profile<25
        var name_text:String=Boss.CARDS[boss.profile][Boss.NAME] if legacy else Trip.entry(boss.profile).name
        var hue:=Color(Boss.CARDS[boss.profile][Boss.COLOR]) if legacy else AMBER
        box(Rect2(255,96,450,55),Winter.BG,hue)
        words(265,118,name_text,16,PAPER,true,296)
        words(559,118,"PHASE %d"%(Trip.phase(boss)+1),15,hue,true,136,HORIZONTAL_ALIGNMENT_RIGHT)
        if boss.state=="special" and boss.art_age<.68:
            var art:Array=Model.Arts.ARTS[boss.profile]
            box(Rect2(337,154,286,36),Winter.BG,Color(art[Model.Arts.TONE]))
            Faceoff.center(self,480,179,276,art[Model.Arts.TITLE],19,PAPER)
        draw_rect(Rect2(265,131,430,7),Winter.EDGE)
        draw_rect(Rect2(265,131,430.0*boss.hp/boss.max_hp,7),hue)
    elif m.command_post:
        box(Rect2(313,96,335,38),Color("#17282de8"),Color("#a58162"))
        Faceoff.center(self,480,121,326,"LEADERS   /   COMMAND POST",15,AMBER)
    if m.stage_time<3.4 and not boss and not m.command_post and not m.in_court:
        box(Rect2(211,100,538,64),Color("#13272bf4"),Color("#829083"))
        var instruction:="Clear the patrol   ·   Hold CUT for a combo"
        if m.trip.route==Trip.Story.ROUTE:
            instruction=Trip.Story.CHAPTERS[Trip.Story.chapter(m.stage)]+"   /   Stage %d of %d"%[m.stage+1,Trip.Story.COUNT]
        elif m.trip.route>0: instruction=Trip.ROUTES[m.trip.route]
        elif m.arena==Model.Endless.FROSTFALL: instruction="Full patrol. Both leaders and all 15 scout uniforms."
        elif m.boss_profile==Trip.CHERUB: instruction="Clear the patrol, then race the clock for six seals."
        elif m.boss_profile>=0: instruction="Defeat the patrol to challenge %s."%Model.Endless.boss_name(m.boss_profile)
        elif m.stage>=3 or m.trip.offset>0: instruction="Endless watch   ·   %d maps   ·   No round limit"%Model.Endless.ORDER.size()
        words(219,127,stage_label()+"%d   /   %s"%[m.stage+1,m.stage_title(m.stage).to_upper()],18,AMBER,true,522,HORIZONTAL_ALIGNMENT_CENTER)
        words(219,151,instruction,16,PAPER,false,522,HORIZONTAL_ALIGNMENT_CENTER)
    else:
        words(27,114,"CLEARED   %d / %d"%[m.stage_kills+int(m.trip.raid_done),m.wave.size()],15,PAPER,true)
    if swap_hint>0:
        box(Rect2(291,164,378,40),Color("#10262bef"),AMBER)
        words(291,190,"Unlock more gear at the armory",18,PAPER,true,378,HORIZONTAL_ALIGNMENT_CENTER)
    draw_controls()

func draw_controls() -> void:
    for key in ["left","right","duck","swap","jump","dash","cut"]:
        var r:Rect2=CONTROLS[key]
        var c=r.get_center()
        var primary:bool=key=="cut"
        var cold=Color("#253e40ed") if not primary else Color("#bb7543ef")
        box(r,Color("#6b725aea") if held(key) else cold,AMBER if primary else Color("#86a093"))
        var col=PAPER if not primary else Color("#fff0ca")
        if key in ["left","right"]:
            var direction:int=-1 if key=="left" else 1
            draw_polyline(PackedVector2Array([c+Vector2(-6*direction,-12),c+Vector2(7*direction,0),c+Vector2(-6*direction,12)]),col,5,true)
        else:
            var p=c+Vector2(0,-10)
            if key=="duck":
                draw_polyline(PackedVector2Array([p+Vector2(-11,-5),p+Vector2(0,6),p+Vector2(11,-5)]),col,3,true)
                draw_line(p+Vector2(-13,12),p+Vector2(13,12),col,3,true)
            elif key=="swap":
                for d in [-1,1]:
                    var q:Vector2=p+Vector2(0,d*6)
                    draw_polyline(PackedVector2Array([q+Vector2(-12*d,0),q+Vector2(12*d,0),q+Vector2(5*d,6*d)]),col,3,true)
            elif key=="jump":
                draw_polyline(PackedVector2Array([p+Vector2(-11,4),p+Vector2(0,-9),p+Vector2(11,4)]),col,3,true)
                draw_line(p+Vector2(0,-6),p+Vector2(0,11),col,3)
            elif key=="dash":
                for dx in [-7,3]:
                    draw_polyline(PackedVector2Array([p+Vector2(dx-4,-8),p+Vector2(dx+3,0),p+Vector2(dx-4,8)]),col,3,true)
                if m.dash_cd>0:draw_rect(Rect2(r.position.x+3,r.end.y-5,(r.size.x-6)*(1-m.dash_cd/m.dash_delay),3),TEAL)
            else:
                var mower:bool=inventory.item().key=="mower"
                if cabinet_active(): shop_view.paint_item(self,inventory.equipped,p+Vector2(-18,6),-.54,.45)
                else: paint_gear(inventory.equipped,p+Vector2(-18,-16 if mower else 6),0 if mower else -.54,.45)
            words(r.position.x,c.y+25,key.to_upper(),17,col,true,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func overlay() -> void:
    draw_rect(Rect2(0,0,960,540),Color(.04,.10,.12,.90))
    var tag=""
    var title=""
    var note=""
    match m.mode:
        Model.Mode.PAUSE:
            tag="PAUSED";title="Camp journal";note="Move  A/D    ·    Jump  W    ·    Duck  S    ·    Cut  Space/J    ·    Dash  K    ·    Swap  Q/E"
        Model.Mode.SUPPLY:
            tag=stage_label()+"%d COMPLETE"%(m.stage+1);title="Open the supply chest"
            note="Recover two vitality and choose a buff for your run."
        Model.Mode.LOST:
            tag=stage_label()+"%d   ·   RUN ENDED"%(m.stage+1); title="The watch has fallen"
            if m.trip.route==Trip.Story.ROUTE:
                if m.stage>=Trip.Story.RELAY_START: title="The lantern went out"
                else: title="The river still runs backwards" if m.stage>=Trip.Story.RIVER_START else "The forest is still missing"
            note="Your coins and unlocked gear carry over to the next run."
    words(50,87,tag,19,AMBER,true,860,HORIZONTAL_ALIGNMENT_CENTER)
    words(40,150,title,48,PAPER,true,880,HORIZONTAL_ALIGNMENT_CENTER)
    words(35,192,note,19,TEAL,false,890,HORIZONTAL_ALIGNMENT_CENTER)
    if m.mode==Model.Mode.SUPPLY:
        var next:int=m.stage+1
        var pct:int=floori(Model.pace_bonus(next)*100+.0001)
        var coming:String="Next   ·   %s    /    Patrol pace +%d%%"%[m.stage_title(next),pct]
        words(50,421,coming,19,AMBER,true,860,HORIZONTAL_ALIGNMENT_CENTER)
        var choices=m.upgrade_choices()
        for i in 3:
            var r:Rect2=SUPPLIES[i]
            box(r,Color("#263d3e"),AMBER if overlay_choice==i else Color("#759184"))
            words(r.position.x+14,r.position.y+31,"0%d"%(i+1),17,AMBER,true)
            words(r.position.x+14,r.position.y+70,Model.BUFFS[choices[i]][0],22,PAPER,true)
            words(r.position.x+14,r.position.y+101,Model.BUFFS[choices[i]][1],15,TEAL)
    elif m.mode==Model.Mode.PAUSE:
        words(90,256,driver_line,25,AMBER,true,780,HORIZONTAL_ALIGNMENT_CENTER)
        var gpu=adapter_line.left(95)
        words(32,286,gpu,16,PAPER,false,896,HORIZONTAL_ALIGNMENT_CENTER)
        words(32,315,"%d FPS   ·   Best %06d"%[fps_sample,best],17,TEAL,false,896,HORIZONTAL_ALIGNMENT_CENTER)
        button(Winter.CHAPTER,"Campaigns",overlay_choice==5)
        button(Winter.FX,"FX  ·  "+["Off","Low","Full"][effects],overlay_choice==6)
        button(Winter.MOTION,"Motion  ·  "+("Low" if reduced else "Full"),overlay_choice==7)
        button(RESUME,"Resume",overlay_choice==0)
        button(SOUND,"Effects off" if muted else "Effects on",overlay_choice==1)
        button(CAMP,"Return to camp",overlay_choice==2)
        button(GUIDE,"Patrol field guide",overlay_choice==3)
        button(MUSIC,"Music off" if music_muted else "Music on",overlay_choice==4)
        var footer: String=Trip.ROUTES[m.trip.route]+"   ·   Round %d of 30   ·   "%(m.stage+1)+m.location_name()
        if m.trip.route==0:
            footer="Endless watch   ·   Map %d of %d   ·   Next up  %s"%[Model.Endless.position(m.stage,m.trip.offset)+1,Model.Endless.ORDER.size(),m.stage_title(m.stage+1)]
        elif m.trip.route==Trip.Story.ROUTE:
            footer=Trip.Story.TITLE+"   ·   "+Trip.Story.CHAPTERS[Trip.Story.chapter(m.stage)]+"   ·   Stage %d of %d"%[m.stage+1,Trip.Story.COUNT]
        words(100,517,footer,15,TEAL,false,760,HORIZONTAL_ALIGNMENT_CENTER)
    else:
        words(40,266,"%06d"%m.score,40,AMBER,true,880,HORIZONTAL_ALIGNMENT_CENTER)
        words(40,305,"%d scouts cleared     ·     +%d coins     ·     Best %06d"%[m.kills,m.earned,best],19,TEAL,false,880,HORIZONTAL_ALIGNMENT_CENTER)
        button(RETURN,"Return to camp",overlay_choice==0)
        button(AGAIN,"Retry stage" if m.trip.route==Trip.Story.ROUTE else "Play again",overlay_choice==1)
        button(OPEN_SHOP,"Armory",overlay_choice==2)

func _draw() -> void:
    if not font: return
    # Exclusive draw path: the collector cabinet has its own opaque background.
    if m.mode==Model.Mode.SHOP:
        shop_view.paint(self)
        return
    if m.mode==Model.Mode.GUIDE:
        guide.paint(self)
        return
    if m.mode==Model.Mode.ROUTES:
        winter.menu(self)
        return
    if m.trip.arrival>0 or (m.intro_left>0 and m.boss_profile>=25):
        winter.intro(self)
    elif m.intro_left>0:
        Faceoff.paint(self)
    else:
        game_world()
        hud()
    if m.mode!=Model.Mode.PLAY: overlay()

func return_to_camp() -> void:
    if leaving: return
    if pending_wallet: save_settings()
    leaving=true
    set_process_input(false)
    set_physics_process(false)
    release_inputs()
    # A boss cue can still be mixing when Return to camp is pressed. Keep
    # weak references only, and bound the wait if the OS suspends audio.
    var playing:Array[WeakRef]=[]
    for player in players+[music,engine,bells]:
        if player.has_stream_playback():
            playing.append(weakref(player.get_stream_playback()))
    stop_audio()
    var deadline:=Time.get_ticks_msec()+650
    while Time.get_ticks_msec()<deadline and playing.any(func(ref): return ref.get_ref()!=null):
        await get_tree().process_frame
    get_tree().quit()

func _exit_tree() -> void:
    if pending_wallet: save_settings()
    stop_audio()

func stop_audio() -> void:
    engine.stop()
    bells.stop()
    bells.stream=null
    engine.stream=null
    music.stop()
    music.stream=null
    for voice in players:
        if is_instance_valid(voice):
            voice.stop()
            voice.stream=null
