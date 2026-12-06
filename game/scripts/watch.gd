extends Node2D
const Model = preload("res://scripts/watch_model.gd")
const GROUNDS = [preload("res://art/ground0.png"), preload("res://art/ground1.png"), preload("res://art/ground2.png")]
const CAST = preload("res://art/cast.png")
const SOUNDS = {"cut":preload("res://audio/cut.wav"),"hit":preload("res://audio/hit.wav"),
    "jump":preload("res://audio/jump.wav"),"hurt":preload("res://audio/hurt.wav"),"dash":preload("res://audio/dash.wav"),
    "chime":preload("res://audio/chime.wav"),"upgrade":preload("res://audio/upgrade.wav"),
    "warning":preload("res://audio/warning.wav"),"fall":preload("res://audio/fall.wav")}
const PAPER = Color("#f7e8c9")
const AMBER = Color("#ffb56b")
const INK = Color("#102328")
const TEAL = Color("#a2c9bc")
const CONTROLS = {
    "left":Rect2(24,430,80,91),"right":Rect2(111,430,80,91),
    "jump":Rect2(651,437,86,85),"dash":Rect2(744,437,86,85),"cut":Rect2(839,417,99,105),
    "pause":Rect2(875,13,64,58)}
const SUPPLIES = [Rect2(102,230,244,131),Rect2(358,230,244,131),Rect2(614,230,244,131)]
const RETURN = Rect2(208,368,250,56)
const AGAIN = Rect2(503,368,250,56)
const RESUME = Rect2(108,352,222,62)
const SOUND = Rect2(351,352,238,62)
const CAMP = Rect2(609,352,239,62)
var m=Model.new()
var fingers:Dictionary={}
var mouse_action:=""
var players:Array[AudioStreamPlayer]=[]
var sound_slot:=0
var muted:=false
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
var settings:=ConfigFile.new()
var rng:=RandomNumberGenerator.new()

func _ready() -> void:
    font=ThemeDB.fallback_font
    var bold=FontVariation.new()
    bold.base_font=font
    bold.variation_embolden=0.55
    headline=bold
    rng.seed=1093
    if settings.load("user://watch.cfg")==OK:
        best=int(settings.get_value("watch","best",0))
        muted=bool(settings.get_value("watch","muted",false))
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
    print("Timberwake renderer: ",driver," | ",vendor," | ",adapter)
    reset_watch()

func reset_watch() -> void:
    m=Model.new()
    m.start_stage(0)
    hitstop=0.0
    shake=0.0
    dust.clear()
    release_inputs()
    cue("chime")

func save_settings() -> void:
    settings.set_value("watch","best",best)
    settings.set_value("watch","muted",muted)
    settings.save("user://watch.cfg")

func commit_best() -> void:
    if m.score>best:
        best=m.score
        save_settings()

func cue(name:String) -> void:
    if muted or not SOUNDS.has(name) or players.is_empty(): return
    var player=players[sound_slot]
    sound_slot=(sound_slot+1)%players.size()
    player.stream=SOUNDS[name]
    player.pitch_scale=rng.randf_range(.94,1.06) if name in ["cut","hit","jump"] else 1.0
    player.play()

func sparks(px:float, h:float, count:int, color:Color) -> void:
    for i in range(count):
        if dust.size()>100: dust.pop_front()
        dust.append({"p":Vector2(px,Model.GROUND-h),"v":Vector2(rng.randf_range(-108,108),
            rng.randf_range(-148,5)),"life":rng.randf_range(.20,.55),"color":color})

func consume_events() -> void:
    for e in m.events:
        var name:String=e[0]
        if name=="down":
            sparks(e[1],e[2],10,TEAL)
        elif name=="slam":
            cue("warning")
            sparks(e[1],e[2],17,AMBER)
            shake=0.20
        else:
            cue(name)
            if name=="hit":
                hitstop=.036
                sparks(e[1],e[2],7,AMBER)
                shake=.08
            elif name=="hurt":
                sparks(e[1],e[2],10,Color("#fb9161"))
                shake=.16
            elif name=="dash": sparks(e[1],e[2],7,TEAL)
    m.events.clear()

func _physics_process(dt:float) -> void:
    if m.mode!=Model.Mode.PAUSE: local_time+=dt
    fps_time+=dt
    if fps_time>.55:
        fps_time=0.0
        fps_sample=Engine.get_frames_per_second()
    if m.mode==Model.Mode.PLAY:
        var left=held("left") or Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
        var right=held("right") or Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
        var axis=float(int(right)-int(left))
        if not Input.get_connected_joypads().is_empty():
            var pad:int=Input.get_connected_joypads()[0]
            if absf(Input.get_joy_axis(pad,JOY_AXIS_LEFT_X))>.25: axis=Input.get_joy_axis(pad,JOY_AXIS_LEFT_X)
            if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_LEFT): axis=-1
            if Input.is_joy_button_pressed(pad,JOY_BUTTON_DPAD_RIGHT): axis=1
        if hitstop>0:
            hitstop-=dt
        else:
            if held("cut") or Input.is_physical_key_pressed(KEY_J): m.attack()
            m.step(dt,axis)
        if m.mode!=Model.Mode.PLAY:
            release_inputs()
            overlay_choice=0
            commit_best()
    if m.mode!=Model.Mode.PAUSE:
        shake=maxf(0,shake-dt)
        for particle in dust:
            particle.p+=particle.v*dt
            particle.v.y+=290*dt
            particle.life-=dt
        dust=dust.filter(func(p):return p.life>0)
    consume_events()
    queue_redraw()

func release_inputs() -> void:
    fingers.clear()
    mouse_action=""

func held(action:String) -> bool:
    return mouse_action==action or action in fingers.values()

func toggle_pause() -> void:
    if m.mode==Model.Mode.PLAY:
        m.mode=Model.Mode.PAUSE
        overlay_choice=0
        release_inputs()
        commit_best()
    elif m.mode==Model.Mode.PAUSE: m.mode=Model.Mode.PLAY

func _notification(what:int) -> void:
    if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
        if m!=null and m.mode==Model.Mode.PLAY:
            toggle_pause()
    elif what==NOTIFICATION_WM_GO_BACK_REQUEST:
        if m.mode==Model.Mode.PLAY or m.mode==Model.Mode.PAUSE: toggle_pause()
        else: get_tree().quit()

func action_at(p:Vector2) -> String:
    for key in CONTROLS:
        if CONTROLS[key].has_point(p): return key
    return ""

func act(action:String) -> void:
    match action:
        "jump": m.jump()
        "cut": m.attack()
        "dash": m.evade()
        "pause": toggle_pause()

func overlay_action(i:int) -> void:
    match m.mode:
        Model.Mode.SUPPLY:
            m.take_upgrade(i)
            release_inputs()
        Model.Mode.PAUSE:
            if i==0: toggle_pause()
            elif i==1:
                muted=not muted
                if muted:
                    for p in players: p.stop()
                else: cue("chime")
                save_settings()
            elif i==2: get_tree().quit()
        Model.Mode.LOST,Model.Mode.WON:
            if i==0: get_tree().quit()
            elif i==1: reset_watch()

func overlay_tap(p:Vector2) -> void:
    var choices:Array=[]
    match m.mode:
        Model.Mode.SUPPLY: choices=SUPPLIES
        Model.Mode.PAUSE: choices=[RESUME,SOUND,CAMP]
        Model.Mode.LOST,Model.Mode.WON: choices=[RETURN,AGAIN]
    for i in choices.size():
        if choices[i].has_point(p):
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
    var action=action_at(p)
    if id==-1: mouse_action=action
    else: fingers[id]=action
    act(action)

func _input(e:InputEvent) -> void:
    if e is InputEventScreenTouch:
        pointer(e.index,e.position,e.pressed)
    elif e is InputEventScreenDrag and fingers.has(e.index):
        if fingers[e.index] in ["left","right",""] and e.position.x<230:
            fingers[e.index]=action_at(e.position)
    elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
        pointer(-1,e.position,e.pressed)
    elif e is InputEventKey and e.pressed and not e.echo:
        var key=e.keycode
        if key in [KEY_ESCAPE,KEY_P]:
            if m.mode in [Model.Mode.PLAY,Model.Mode.PAUSE]: toggle_pause()
        elif m.mode==Model.Mode.PLAY:
            if key in [KEY_SPACE,KEY_UP,KEY_W]: act("jump")
            elif key==KEY_K: act("dash")
            elif key==KEY_J: act("cut")
        else:
            if key in [KEY_1,KEY_2,KEY_3]: overlay_action(key-KEY_1)
            elif key in [KEY_LEFT,KEY_A,KEY_RIGHT,KEY_D]:
                var count=2 if m.mode in [Model.Mode.WON,Model.Mode.LOST] else 3
                overlay_choice=posmod(overlay_choice+(-1 if key in [KEY_LEFT,KEY_A] else 1),count)
            elif key in [KEY_ENTER,KEY_SPACE]: overlay_action(overlay_choice)
    elif e is InputEventJoypadButton and e.pressed:
        if e.button_index==JOY_BUTTON_START: toggle_pause()
        elif m.mode==Model.Mode.PLAY:
            if e.button_index==JOY_BUTTON_A: act("jump")
            elif e.button_index==JOY_BUTTON_X: act("cut")
            elif e.button_index in [JOY_BUTTON_B,JOY_BUTTON_RIGHT_SHOULDER]: act("dash")
        else:
            var count=2 if m.mode in [Model.Mode.WON,Model.Mode.LOST] else 3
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
    var tint=Color(1.65,1.55,1.25) if flash>0 else Color.WHITE
    draw_texture_rect_region(CAST,Rect2(-52,-91,116,102),Rect2(116*posmod(frame,6),102*row,116,102),tint)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func shadow_at(px:float,rad:float) -> void:
    draw_set_transform(Vector2(px,Model.GROUND+2),0,Vector2(1,.14))
    draw_circle(Vector2.ZERO,rad,Color(0.03,.07,.08,.50))
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

func game_world() -> void:
    draw_texture_rect(GROUNDS[m.stage],Rect2(0,0,960,540),false)
    for i in 12:
        var p=Vector2(fposmod(i*89+local_time*(4+i%3),954),255+sin(i*2.7+local_time*.65)*74)
        draw_circle(p,1.2,Color(1,.83,.47,.37+.16*sin(i+local_time)))
    shadow_at(m.x,26)
    for e in m.enemies:
        shadow_at(e.x,40 if e.kind==3 else 20)
        var sz:float=[1.04,1.14,1.02,1.78][e.kind]
        if e.state=="tell":
            var pulse=.6+.35*sin(local_time*19)
            var top=Vector2(e.x,Model.GROUND-e.h-(136 if e.kind==3 else 77))
            draw_circle(top,8+2*pulse,Color("#734636"))
            draw_line(top+Vector2(0,-5),top+Vector2(0,2),PAPER,2)
            draw_circle(top+Vector2(0,5),1.3,PAPER)
            if e.kind==3: draw_arc(Vector2(e.x,Model.GROUND),36+15*(1-e.timer),PI,TAU,23,AMBER,2)
        actor(4+e.kind,int(e.phase),e.x,e.h,e.face,sz,e.flash)
    var hero_row=0
    var hero_frame=int(m.walk_phase) if absf(m.walk_input)>.05 else 0
    if m.height>1: hero_frame=1 if m.vy>0 else 4
    if m.dash>0: hero_row=3; hero_frame=2
    elif m.slash>0:
        hero_row=2 if m.combo_step==3 else 1
        hero_frame=clampi(int((1-m.slash/(.32 if m.combo_step==3 else .25))*6),0,5)
    if m.invuln<.28 or int(m.invuln*12)%2==0:
        actor(hero_row,hero_frame,m.x,m.height,m.facing,1.15)
    if m.slash>.065:
        var hand=Vector2(m.x+m.facing*15,Model.GROUND-m.height-46)
        var off=0.0 if m.facing==1 else PI
        var sweep=clampf(1-m.slash/(.32 if m.combo_step==3 else .25),0,1)
        var a=off-1.7+sweep*1.6
        draw_arc(hand,81 if m.combo_step==3 else 64,a,a+1.32,20,Color(1,.85,.61,.84),3,true)
    for shot in m.shots:
        var p=Vector2(shot.x,Model.GROUND-shot.h)
        if shot.kind==1:
            var s=signf(shot.v)
            draw_colored_polygon(PackedVector2Array([p+Vector2(-21*s,8),p+Vector2(-7*s,-5),p+Vector2(6*s,-22),p+Vector2(10*s,7)]),AMBER)
        else:
            draw_line(p-Vector2(signf(shot.v)*17,0),p,Color("#df7348"),3)
            draw_circle(p,5,AMBER)
            draw_circle(p,2,PAPER)
    for part in dust:
        draw_line(part.p,part.p-part.v*.035,part.color,2)
    if shake>.10: draw_rect(Rect2(0,0,960,540),Color(.83,.42,.18,.045))

func hud() -> void:
    box(Rect2(20,15,277,73),Color("#13272bee"),Color("#526d69"))
    words(33,39,"WATCH  %02d / 03" % (m.stage+1),15,TEAL,true)
    words(33,69,Model.NAMES[m.stage],23,PAPER,true)
    box(Rect2(314,15,189,73),Color("#13272bee"),Color("#526d69"))
    words(327,40,"VITALITY    %d / %d" % [m.hp,m.max_hp],15,PAPER,true)
    var unit=161.0/m.max_hp
    for i in m.max_hp:
        draw_rect(Rect2(327+i*unit,53,unit-3,14),AMBER if i<m.hp else Color("#395054"))
    box(Rect2(677,15,189,73),Color("#13272bee"),Color("#526d69"))
    words(690,39,"SCORE",15,TEAL,true)
    words(690,69,"%06d"%m.score,23,PAPER,true)
    box(CONTROLS.pause,Color("#14292deb"),Color("#6b847a"))
    for xx in [899,910]:draw_rect(Rect2(xx,32,5,20),PAPER)
    if m.combo>=2:words(533,52,"%d HIT"%m.combo,23,AMBER,true)
    var boss=null
    for e in m.enemies:
        if e.kind==3:boss=e
    if boss:
        box(Rect2(313,96,335,44),Color("#17282de8"),Color("#a58162"))
        words(323,115,"THE HOLLOW BELL",14,PAPER,true)
        draw_rect(Rect2(324,123,311,6),Color("#4f5050"))
        draw_rect(Rect2(324,123,311.0*boss.hp/Model.HEALTH[3],6),AMBER)
    if m.stage_time<4.4:
        box(Rect2(211,100,538,64),Color("#13272bf4"),Color("#829083"))
        var instruction=["Hold CUT for a combo. JUMP or DASH through danger.","Chime moths fire at chest height. Jump their bolts.","Jump the bell's ground wave, then close in."][m.stage]
        words(219,127,"WATCH %d   /   %s"%[m.stage+1,Model.NAMES[m.stage].to_upper()],18,AMBER,true,522,HORIZONTAL_ALIGNMENT_CENTER)
        words(219,151,instruction,16,PAPER,false,522,HORIZONTAL_ALIGNMENT_CENTER)
    else:
        words(27,114,"CLEARED   %d / %d"%[m.stage_kills,Model.WAVES[m.stage].size()],15,PAPER,true)
    draw_controls()

func draw_controls() -> void:
    for key in ["left","right","jump","dash","cut"]:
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
            if key=="jump":
                draw_polyline(PackedVector2Array([p+Vector2(-11,4),p+Vector2(0,-9),p+Vector2(11,4)]),col,3,true)
                draw_line(p+Vector2(0,-6),p+Vector2(0,11),col,3)
            elif key=="dash":
                for dx in [-7,3]:
                    draw_polyline(PackedVector2Array([p+Vector2(dx-4,-8),p+Vector2(dx+3,0),p+Vector2(dx-4,8)]),col,3,true)
                if m.dash_cd>0:draw_rect(Rect2(r.position.x+3,r.end.y-5,(r.size.x-6)*(1-m.dash_cd/m.dash_delay),3),TEAL)
            else:
                draw_colored_polygon(PackedVector2Array([p+Vector2(-9,10),p+Vector2(11,-14),p+Vector2(14,-15),p+Vector2(10,-4),p+Vector2(-5,11)]),col)
                draw_line(p+Vector2(-11,4),p+Vector2(-3,13),col,3)
            words(r.position.x,c.y+25,key.to_upper(),17,col,true,r.size.x,HORIZONTAL_ALIGNMENT_CENTER)

func overlay() -> void:
    draw_rect(Rect2(0,0,960,540),Color(.04,.10,.12,.90))
    var tag=""
    var title=""
    var note=""
    match m.mode:
        Model.Mode.PAUSE:
            tag="PAUSED";title="Camp journal";note="Move  A/D or arrows     ·     Jump  Space     ·     Cut  J     ·     Dash  K"
        Model.Mode.SUPPLY:
            tag="WATCH %02d COMPLETE"%(m.stage+1);title="Open the supply chest"
            note="Recover two vitality and choose one upgrade for the next watch."
        Model.Mode.LOST:
            tag="WATCH ENDED";title="The bell still rings"
            note="The night watch can always muster again."
        Model.Mode.WON:
            tag="THREE WATCHES CLEARED";title="The forest falls quiet"
            note="The last bell cracks. Across the lake, the camp lights come back on."
    words(50,87,tag,19,AMBER,true,860,HORIZONTAL_ALIGNMENT_CENTER)
    words(40,150,title,48,PAPER,true,880,HORIZONTAL_ALIGNMENT_CENTER)
    words(35,192,note,19,TEAL,false,890,HORIZONTAL_ALIGNMENT_CENTER)
    if m.mode==Model.Mode.SUPPLY:
        var titles=["Tempered edge","Field dressing","Quickstep"]
        var descriptions=["+1 blade damage","Full heal · +2 max vitality","Shorter dash cooldown"]
        for i in 3:
            var r:Rect2=SUPPLIES[i]
            box(r,Color("#263d3e"),AMBER if overlay_choice==i else Color("#759184"))
            words(r.position.x+14,r.position.y+31,"0%d"%(i+1),17,AMBER,true)
            words(r.position.x+14,r.position.y+70,titles[i],23,PAPER,true)
            words(r.position.x+14,r.position.y+101,descriptions[i],16,TEAL)
    elif m.mode==Model.Mode.PAUSE:
        words(90,256,driver_line,25,AMBER,true,780,HORIZONTAL_ALIGNMENT_CENTER)
        var gpu=adapter_line.left(95)
        words(32,286,gpu,16,PAPER,false,896,HORIZONTAL_ALIGNMENT_CENTER)
        words(32,315,"%d FPS   ·   Best %06d"%[fps_sample,best],17,TEAL,false,896,HORIZONTAL_ALIGNMENT_CENTER)
        button(RESUME,"Resume",overlay_choice==0)
        button(SOUND,"Sound off" if muted else "Sound on",overlay_choice==1)
        button(CAMP,"Return to camp",overlay_choice==2)
    else:
        words(40,266,"%06d"%m.score,40,AMBER,true,880,HORIZONTAL_ALIGNMENT_CENTER)
        words(40,305,"%d machines cleared     ·     Best %06d"%[m.kills,best],19,TEAL,false,880,HORIZONTAL_ALIGNMENT_CENTER)
        button(RETURN,"Return to camp",overlay_choice==0)
        button(AGAIN,"Play again",overlay_choice==1)

func _draw() -> void:
    if not font: return
    game_world()
    hud()
    if m.mode!=Model.Mode.PLAY: overlay()

func _exit_tree() -> void:
    for voice in players:
        if is_instance_valid(voice):
            voice.stop()
            voice.stream=null
