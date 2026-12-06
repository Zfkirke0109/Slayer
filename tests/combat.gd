extends SceneTree
const M=preload("res://scripts/watch_model.gd")
var passed:=0
var failed:=0

func check(ok:bool, lesson:String) -> void:
    if ok: passed+=1
    else:
        failed+=1
        printerr("FAIL: ",lesson)

func ticks(m, n:int, direction:float=0.0) -> void:
    for i in n: m.step(1.0/60.0,direction)

func _initialize() -> void:
    var m=M.new()
    m.start_stage(0)
    check(m.hp==7 and m.stage_kills==0,"new watch")
    m.spawn_in=200
    ticks(m,200,-1)
    check(m.x==32,"left boundary")
    m.jump()
    ticks(m,12)
    var before=m.vy
    m.jump()
    check(m.height>60 and m.vy==before,"jump arc and double-jump guard")
    ticks(m,65)
    check(m.height==0.0,"landing")
    var health=m.hp
    m.evade()
    m.damage(2,300)
    check(m.hp==health and m.dash_cd>0,"dash invulnerability")
    var cd=m.dash_cd
    m.evade()
    check(m.dash_cd==cd,"dash cooldown")
    ticks(m,90)
    m.damage(1,100)
    m.damage(1,100)
    check(m.hp==health-1,"contact damage grace")
    m.x=400
    m.walk_input=0
    var e=m.spawn(1,1)
    e.x=346.0
    m.attack()
    check(m.facing==-1,"auto-face a nearby enemy")
    m.strike()
    m.strike()
    check(e.hp==2,"one hit per swing")
    m.slash_cd=0
    m.attack()
    m.strike()
    m.slash_cd=0
    m.attack()
    m.strike()
    check(m.combo_step==3 and e.hp<=0 and m.kills==1,"chain finisher")
    m.mode=M.Mode.PAUSE
    var frozen=m.stage_time
    ticks(m,60,1)
    m.jump()
    check(m.stage_time==frozen and m.height==0,"pause freezes simulation")
    m.mode=M.Mode.PLAY
    m.queue_index=M.WAVES[0].size()
    m.enemies.clear()
    ticks(m,1)
    check(m.mode==M.Mode.SUPPLY,"open supply on wave clear")
    m.take_upgrade(0)
    check(m.stage==1 and m.power==2 and m.shots.is_empty(),"edge upgrade and next watch")
    m.mode=M.Mode.SUPPLY
    m.take_upgrade(1)
    check(m.stage==2 and m.max_hp==9 and m.hp==9,"field dressing")
    e=m.spawn(3,1)
    e.x=m.x-100
    m.release_attack(e)
    check(m.shots.size()==2 and m.shots[0].v<0 and m.shots[1].v>0,"boss emits both ground waves")
    m.invuln=0
    m.shots.clear()
    m.launch(m.x,8,0,1)
    m.height=52
    m.step(1.0/60,0)
    check(m.hp==9,"jump avoids the ground wave")
    m.height=0
    m.step(1.0/60,0)
    check(m.hp==7,"ground wave damage")
    m.queue_index=M.WAVES[2].size();m.enemies.clear()
    ticks(m,1)
    check(m.mode==M.Mode.WON,"ending is reachable")
    var lost=M.new()
    lost.damage(20,100)
    check(lost.mode==M.Mode.LOST and lost.hp==0,"defeat and health clamp")
    var fast=M.new()
    fast.mode=M.Mode.SUPPLY
    fast.take_upgrade(2)
    check(fast.dash_delay<1.05 and fast.stage==1,"quickstep")
    # Play an entire watch using real move, jump, dash and strike inputs.
    var run=M.new()
    run.start_stage(0)
    for frame in 30000:
        if run.mode==M.Mode.SUPPLY:run.take_upgrade(0)
        if run.mode!=M.Mode.PLAY:break
        var nearest=null
        for foe in run.enemies:
            if nearest==null or absf(foe.x-run.x)<absf(nearest.x-run.x):nearest=foe
        var move:=0.0
        if nearest!=null:
            var dist:float=nearest.x-run.x
            if absf(dist)>53:move=signf(dist)
            if absf(dist)<100:run.attack()
            if nearest.kind==3 and nearest.state=="tell" and nearest.timer<.52:run.jump()
        for shot in run.shots:
            if absf(shot.x-run.x)<78:run.jump()
        run.step(1.0/60,move)
        run.events.clear()
    check(run.mode==M.Mode.WON and run.kills==20,"complete all three watches with normal inputs")
    print("Combat checks: %d passed, %d failed. Campaign score %d, vitality %d."%[passed,failed,run.score,run.hp])
    quit(1 if failed else 0)
