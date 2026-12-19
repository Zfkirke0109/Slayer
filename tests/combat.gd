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
    ticks(m,100)
    check(m.mode==M.Mode.SHOP,"open shop on wave clear")
    var roll:int=m.bag.coins
    check(roll>=30 and roll<=100 and m.earned==roll and m.round_coins==roll,"one quartermaster bounty")
    m.deal_hit(e,999)
    check(m.bag.coins==roll and m.kills==1,"a second hit on a defeated target never pays")
    check(not m.buy(8) and m.bag.coins==roll,"reject unaffordable item")
    var sampler=M.Armory.new()
    sampler.bounty_rng.seed=198302
    for kind in 3:
        var values:Dictionary={}
        for trial in 1200: values[sampler.bounty(kind)]=true
        check(values.size()==71 and values.keys().min()==30 and values.keys().max()==100,"full inclusive coin range")
    var captains=M.new()
    captains.start_stage(2)
    captains.deal_hit(captains.spawn(3,1),999)
    check(captains.bag.coins==100 and captains.events.back()[3]==100,"full captain reward and pickup")
    m.bag.coins=7510
    check(m.buy(6) and m.bag.coins==10,"mower costs 7500")
    check(m.buy(0) and m.buy(6) and m.bag.coins==10,"switching costs nothing")
    var config=ConfigFile.new()
    m.bag.write_to(config)
    var restored=M.Armory.new()
    restored.restore(config)
    check(restored.equipped==6 and restored.coins==10,"save owned gear and wallet")
    m.leave_shop()
    check(m.mode==M.Mode.SUPPLY,"free upgrade remains after shopping")
    m.take_upgrade(0)
    check(not m.buy(1),"no purchases in combat")
    check(m.stage==1 and m.power==2 and m.shots.is_empty(),"edge upgrade and next watch")
    m.mode=M.Mode.SUPPLY
    m.take_upgrade(1)
    check(m.stage==2 and m.shield==1,"aegis refresh")
    m.invuln=0
    m.damage(1,200)
    check(m.shield==0,"aegis absorbs damage")
    m.hp=7
    e=m.spawn(3,1)
    e.x=m.x-100
    m.release_attack(e)
    check(m.shots.size()==2 and m.shots[0].v<0 and m.shots[1].v>0,"boss emits both ground waves")
    m.invuln=0
    m.shots.clear()
    m.launch(m.x,8,0,1)
    m.height=52
    m.step(1.0/60,0)
    check(m.hp==7,"jump avoids the ground wave")
    m.height=0
    m.step(1.0/60,0)
    check(m.hp==5,"ground wave damage")
    m.queue_index=M.WAVES[2].size();m.enemies.clear()
    ticks(m,100)
    check(m.mode==M.Mode.SHOP,"third round opens shop")
    m.leave_shop()
    m.take_upgrade(0)
    check(m.stage==3 and m.revives==1,"advance past original ending")
    m.invuln=0
    m.shield=0
    m.damage(999,30)
    check(m.revives==0 and m.hp==5 and m.mode==M.Mode.PLAY,"automatic revive")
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
        if run.mode==M.Mode.SHOP:
            if run.stage==0:check(run.bag.coins>=210 and run.bag.coins<=700 and run.round_coins==run.bag.coins,"first stage wallet")
            if run.stage==2: break
            run.leave_shop()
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
    check(run.mode==M.Mode.SHOP and run.kills==20,"complete all three watches with normal inputs")
    check(run.earned>=670 and run.earned<=2000 and run.bag.coins==run.earned,"all bounties including captain")
    for i in 20:
        var demo=M.new()
        demo.mode=M.Mode.SUPPLY
        demo.shop()
        demo.bag.coins=20000
        check(demo.buy(i),"buy catalog item %d"%i)
        demo.leave_shop()
        demo.take_upgrade(2)
        var dummy=demo.spawn(3,-1)
        dummy.x=demo.x+55
        var back=demo.spawn(3,1)
        back.x=demo.x-55
        var distant=demo.spawn(3,-1)
        distant.x=demo.x+240
        demo.launch(demo.x+45,44,-1,0)
        demo.attack()
        demo.strike()
        var hp=dummy.hp
        demo.strike()
        check(hp==dummy.max_hp-demo.power-demo.bag.item().bonus and dummy.hp==hp,"single strike damage %d"%i)
        check((back.hp<back.max_hp)==(i in [5,12]),"rear sweep %d"%i)
        check(demo.shots.is_empty()==(i in [7,16]),"flare parry %d"%i)
        demo.slash_cd=0
        demo.combo_step=2
        demo.attack()
        demo.strike()
        check((distant.hp<distant.max_hp)==(i==8),"storm finisher %d"%i)
        check((back.hp<back.max_hp)==(i in [4,5,12]),"rear finisher %d"%i)
    # Check crowd control and perks that depend on the target surviving a hit.
    for slot in [9,11,13,14,15,16]:
        var gear_test=M.new()
        gear_test.start_stage(0)
        gear_test.bag.coins=20000
        gear_test.bag.purchase(slot)
        gear_test.hp=4
        var scout=gear_test.spawn(1,-1)
        scout.x=gear_test.x+79
        gear_test.launch(gear_test.x+50,10,-1,1)
        gear_test.combo_step=2 if slot in [13,14] else 0
        gear_test.chain_time=1
        gear_test.attack()
        gear_test.strike()
        match slot:
            9: check(scout.hp==1,"spring hammer leaves heavy patrols standing")
            11: check(scout.chill==2.0,"bell slow")
            13: check(gear_test.hp==5,"fang finisher heals")
            14: check(scout.hp==-11,"starfall doubles final damage")
            15: check(scout.x==gear_test.x+32,"hook pulls without crossing the player")
            16: check(gear_test.shots.is_empty(),"parasol clears waves")
    var perks=M.new()
    perks.dash_delay=.43
    perks.speed_factor=1.6
    perks.interval_factor=.6
    perks.shield_capacity=4
    perks.revives=2
    perks.lifesteal=true
    perks.icy=true
    for n in M.DRAFTS.size():
        perks.start_stage(n)
        var cards=perks.upgrade_choices()
        cards.sort()
        check(cards==[0,1,9],"capped abilities are replaced with repeatable buffs")
    perks.hp=2
    for k in 5: perks.deal_hit(perks.spawn(0,-1),99)
    check(perks.hp==3,"blood pact on every fifth knockout")
    var prices=[0,38,54,68,98,104,75,140,172,39,112,69,99,113,178,85,154,196,46,146]
    for index in prices.size():
        check(M.Armory.ITEMS[index].price==100*prices[index],"rebalanced price %d"%index)
    var legacy=ConfigFile.new()
    legacy.set_value("shop","coins",85)
    legacy.set_value("shop","owned",["sword","mower"])
    legacy.set_value("shop","equipped","mower")
    restored.restore(legacy)
    check(restored.coins==85 and restored.equipped==6 and restored.purchase(6) and restored.coins==85,"legacy unlocks remain free")
    # Both former releases kept the same key for each pair. Owned gear upgrades
    # without changing unrelated balances, keys or future per-item purchases.
    for old in ["silicone","glorp"]:
        var expected:Array=["spring","prism"] if old=="silicone" else ["claw","comet"]
        legacy.set_value("shop","owned",["sword",old,"mower"])
        legacy.set_value("shop","equipped",old)
        restored.restore(legacy)
        check(restored.owned.size()==4 and restored.owned.has("mower"),"only one pair migrates")
        check(restored.coins==85 and restored.item().key==expected[0],"keep equipped redesign and balance")
        check(legacy.get_value("shop","owned").size()==3,"upgrade leaves source untouched")
        for key in expected: check(restored.owned.has(key),"grant original and redesign")
        var roundtrip=ConfigFile.new()
        restored.write_to(roundtrip)
        restored.restore(roundtrip)
        check(restored.owned.size()==4 and not restored.owned.has(old),"reloading a migrated wallet is idempotent")
    var catalog:Array=[]
    for group in M.Armory.PAGES:
        check(group.size()>0 and group.size()<=10,"valid shop page")
        catalog.append_array(group)
    catalog.sort()
    var slots:Array=range(M.Armory.ITEMS.size())
    for i in M.Arsenal.OUTFIT.size(): slots.append(M.Arsenal.OUTFIT_BASE+i)
    check(catalog==slots,"every slot displayed exactly once")
    for slot in [9,10,18,19]:
        var single=M.Armory.new()
        single.coins=M.Armory.ITEMS[slot].price
        check(single.purchase(slot) and single.coins==0,"independent item purchase")
        var fresh=ConfigFile.new()
        single.write_to(fresh)
        single.restore(fresh)
        check(single.owned.size()==2 and single.equipped==slot and single.coins==0,"new slot stays independent")
        var special=M.new()
        special.start_stage(0)
        special.bag=single
        var unit=special.spawn(1,-1)
        unit.x=special.x+87
        unit.hp=99
        special.combo_step=2
        special.chain_time=1
        special.attack()
        special.slash=special.swing_time*.5
        special.strike()
        match slot:
            9: check(unit.x>special.x+170,"hammer finisher launches")
            10: check(unit.x<special.x+87 and special.eggs.size()==1 and not special.eggs[0].wide,"claw pull and plasma")
            18: check(unit.stun>.6,"fan stun")
            19: check(special.eggs.size()==1 and special.eggs[0].wide,"wide comet burst")
        if slot in [10,19]:
            var neighbor=special.spawn(1,1)
            neighbor.x=special.eggs[0].x+125
            special.eggs[0].h=.01
            special.eggs[0].vy=-100
            special.advance_specials(1.0/60)
            check((neighbor.hp<=0)==(slot==19),"wide burst reaches additional targets")
    var curve=M.new()
    var last_speed:=0.0
    var last_gap:=2.0
    var last_windup:=2.0
    var last_recovery:=2.0
    var last_projectile:=0.0
    for number in range(200):
        curve.start_stage(number)
        var runner=curve.spawn(0,1)
        runner.profile=3
        runner.x=100
        curve.advance_foe(runner,1.0/60)
        var signal_scout=curve.spawn(2,1)
        signal_scout.profile=2
        curve.release_attack(signal_scout)
        check(runner.x>last_speed and curve.entry_interval()<last_gap,"patrol movement and spacing ramp")
        check(curve.windup(0)<last_windup and signal_scout.timer<last_recovery and curve.shots[0].v>last_projectile,"enemy timings track the ramp")
        last_speed=runner.x
        last_gap=curve.entry_interval()
        last_windup=curve.windup(0)
        last_recovery=signal_scout.timer
        last_projectile=curve.shots[0].v
    check(M.pace_bonus(0)==0 and is_equal_approx(M.pace_bonus(10),.20) and is_equal_approx(M.pace_bonus(30),.60),"pace landmarks")
    curve.start_stage(999999)
    check(curve.tempo<.85 and curve.windup(0)>.44 and curve.entry_interval()>.63,"late rounds remain readable")
    curve.start_stage(0)
    check(curve.tempo==0 and curve.entry_interval()==1.75,"fresh run returns to base pace")
    var infinite=M.new()
    for number in range(160):
        infinite.start_stage(number)
        check(infinite.arena==M.Endless.arena(number%64) and not infinite.wave.is_empty(),"arena rotation")
        check((infinite.wave.back()==3)==(infinite.boss_profile>=0),"boss schedule")
        infinite.queue_index=infinite.wave.size()
        ticks(infinite,100)
        var options=infinite.upgrade_choices()
        check(options.size()==3 and options[0]!=options[1] and options[1]!=options[2] and options[2]!=options[0],"unique buffs")
        infinite.leave_shop()
        infinite.take_upgrade(number%3)
        check(infinite.stage==number+1 and infinite.mode==M.Mode.PLAY,"endless transition")
    infinite.start_stage(999999)
    check(infinite.wave.size()<=23 and infinite.arena==M.Endless.arena(999999%64),"millionth round bounded")
    var alien=M.new()
    alien.bag.coins=11200
    alien.bag.purchase(10)
    alien.start_stage(0)
    alien.spawn_in=100
    var target=alien.spawn(3,-1)
    target.x=alien.x+193
    alien.combo_step=2
    alien.chain_time=1
    alien.attack()
    alien.strike()
    check(target.hp==target.max_hp and alien.eggs.is_empty(),"retracted reach")
    ticks(alien,11)
    check(target.hp==target.max_hp-4 and alien.eggs.size()==1,"one egg and one hit at extension")
    ticks(alien,41)
    check(target.hp==target.max_hp-7 and alien.eggs.is_empty(),"egg bursts on the ground")
    var dash_run=M.new()
    dash_run.bag.coins=19600
    dash_run.bag.purchase(17)
    var ram_target=dash_run.spawn(3,-1)
    ram_target.x=dash_run.x+60
    dash_run.evade()
    ticks(dash_run,11)
    check(ram_target.hp==ram_target.max_hp-4,"ram dash deals damage once")
    var seen:Dictionary={}
    var cycle:Array=[]
    for number in range(128):
        var patrol=M.new()
        patrol.start_stage(number)
        var mixed:Dictionary={}
        var clips:=0
        var count:=0
        for tick in 9000:
            if patrol.mode==M.Mode.SHOP: break
            if patrol.intro_left>0:
                clips+=1
                var before_intro:float=patrol.stage_time
                var at_hp:int=patrol.hp
                patrol.attack()
                patrol.jump()
                patrol.evade()
                ticks(patrol,24)
                check(patrol.intro_left>0 and patrol.stage_time==before_intro and patrol.hp==at_hp and patrol.slash<=0,"cinematic freezes combat")
                if number<64: patrol.end_intro()
                else: ticks(patrol,211)
                if patrol.boss_profile==M.Trip.CHERUB:
                    check(patrol.enemies.is_empty() and patrol.trip.clock>0,"clock after skip or timeout")
                    for px in patrol.trip.seals:
                        patrol.x=px
                        ticks(patrol,1)
                    check(patrol.trip.raid_done and patrol.trip.clock<0,"complete objective")
                    seen[patrol.boss_profile]=true
                    count+=1
                else:
                    check(patrol.intro_left==0 and patrol.enemies.size()==1,"one boss after skip or timeout")
            for scout in patrol.enemies:
                if scout.hp<=0: continue
                count+=1
                seen[scout.profile]=true
                if scout.kind==3:
                    check(scout.profile==patrol.boss_profile,"boss schedule")
                    if scout.profile<25:
                        cycle.append(scout.profile)
                        check(scout.profile==M.Captains.profile(number%64),"original captain schedule")
                elif not patrol.command_post:
                    mixed[scout.profile]=true
                if patrol.command_post:
                    check(scout.profile in M.Captains.LEADERS,"command post only admits adult leaders")
                var coins_before:int=patrol.bag.coins
                patrol.deal_hit(scout,999)
                if scout.kind==3: check(patrol.bag.coins==coins_before+100,"boss pays 100 once")
            patrol.step(1.0/60,0)
            patrol.events.clear()
        check(count==patrol.wave.size() and patrol.mode==M.Mode.SHOP,"every roster reaches armory")
        check(clips==int(patrol.boss_profile>=0),"one face-off per boss")
        if number%64==4:
            for member in 17: check(mixed.has(member),"full roster muster")
        check(patrol.command_post==(patrol.boss_profile in M.Captains.LEADERS),"post only in adult encounters")
    check(seen.size()==251 and seen.size()==M.RANK_NAMES.size()+M.Trip.D.ACTORS.size(),"all models occur in live waves")
    check(cycle==M.Captains.ORDER+M.Captains.ORDER,"two rotations of ten unique bosses")
    check(M.Captains.CARDS.size()==10 and cycle.slice(0,10).filter(func(id):return id in M.Captains.LEADERS).size()==3,"three adult and seven scout bosses")
    for id in M.Captains.ORDER:
        var duel=M.new()
        var leader=duel.spawn(3,-1,id)
        for move in M.Captains.CARDS[id][M.Captains.PATTERN]:
            var starting_x:float=duel.x
            leader.x=starting_x+121
            duel.shots.clear()
            var signal_text=M.Captains.signal_for(leader)
            duel.release_attack(leader)
            if move=="rush": check(leader.x==starting_x+9 and signal_text=="EVADE","rush moves the boss")
            elif move in ["flare","twin","roll"]:
                check(duel.shots.size()=={"flare":1,"twin":2,"roll":3}[move] and signal_text=="DUCK","high volley size")
                for shot in duel.shots: check(shot.h>48,"volley is duckable")
            else:
                check(duel.shots.size()>=2 and signal_text=="JUMP","ground wave cue")
                for shot in duel.shots: check(shot.kind==1,"low wave pattern")
    for role in M.ROSTER.size():
        for profile in M.ROSTER[role]:
            var trial=M.new()
            trial.start_stage(0)
            var enemy=trial.spawn(role,1)
            enemy.x=trial.x-42
            enemy.profile=profile
            trial.advance_foe(enemy,1.0/60)
            check(enemy.state=="tell","every profile signals its attack")
            trial.advance_foe(enemy,trial.windup(role)*.5)
            if profile==11: check(enemy.h>40,"alpine vault")
            trial.advance_foe(enemy,trial.windup(role)*.51)
            check(enemy.state=="recover" and enemy.h==0,"every profile completes an attack")
            if profile==12: check(enemy.x==trial.x+6,"river charge")
            if profile==13: check(trial.shots[0].v==296,"lookout flare velocity")
            if profile==14:
                check(trial.shots.size()==2 and trial.shots[0].v>trial.shots[1].v,"staggered flares")
                trial.invuln=0
                trial.spawn_in=20
                trial.crouch(true)
                ticks(trial,27)
                check(trial.hp==7,"both beekeeper flares can be ducked")
    var guard=M.new()
    guard.start_stage(0)
    guard.invuln=0
    guard.spawn_in=90
    guard.crouch(true)
    guard.launch(guard.x,64,0,0)
    ticks(guard,1)
    check(guard.hp==7,"crouch clears the high flare")
    guard.crouch(false)
    ticks(guard,1)
    check(guard.hp==6,"standing in the flare deals damage")
    guard.invuln=0
    guard.crouch(true)
    guard.launch(guard.x,8,0,1)
    ticks(guard,1)
    check(guard.hp==4,"ground wave still lands while crouching")
    guard.jump()
    guard.crouch(true)
    check(not guard.ducking and guard.vy>0,"jump cancels crouch")
    var quick=M.new()
    quick.start_stage(0)
    check(not quick.cycle_owned(1),"single item swap is a no-op")
    check(not quick.select_owned(2) and not quick.select_owned(-1),"switch respects locked items")
    quick.bag.owned=["sword","mower","spring","claw"]
    quick.bag.coins=24
    quick.attack()
    var lockout:float=quick.slash_cd
    check(quick.cycle_owned(1) and quick.pending_slot==6 and quick.bag.equipped==0,"switch during swing is queued")
    check(quick.slash_cd==lockout,"switch preserves recovery")
    ticks(quick,17)
    check(quick.pending_slot<0 and quick.bag.equipped==6 and quick.bag.coins==24,"switch commits after attack for free")
    check(quick.cycle_owned(-1) and quick.bag.equipped==0,"reverse cycle")
    check(quick.cycle_owned(-1) and quick.bag.equipped==10,"wrap across pages")
    quick.evade()
    check(quick.select_owned(9) and quick.bag.equipped==10,"dash cannot be converted to a different move")
    ticks(quick,13)
    check(quick.bag.equipped==9 and quick.bag.item().name=="Spring Hammer","queued spring hammer")
    quick.mode=M.Mode.PAUSE
    check(not quick.cycle_owned(1),"no swap while paused")
    for motion in ["sweep","lift","low","slam","burst"]:
        var action=M.new()
        action.start_stage(0)
        var target_scout=action.spawn(0,-1)
        target_scout.hp=1
        target_scout.x=action.x+55
        if motion=="lift": action.combo_step=1
        if motion=="burst": action.combo_step=2
        if motion=="slam": action.height=16
        action.crouch(motion=="low")
        action.chain_time=1
        action.attack()
        action.strike()
        var down=action.events.back()
        check(down[0]=="down" and down[7]==motion and down[6]==1,"impact follows attack: "+motion)
    var fx=preload("res://scripts/knockout.gd").new()
    var seeded=RandomNumberGenerator.new()
    seeded.seed=145
    fx.burst(450,15,1,M.SCALE[15],1,"lift",0,seeded)
    var initial:int=fx.drops.size()
    for i in 6: fx.tick(1.0/60)
    check(initial>=54 and fx.drops.size()>initial,"moving pieces shed fresh droplets")
    var landed:=false
    for i in 120:
        var stains_before:int=fx.splashes.size()
        fx.tick(1.0/60)
        if fx.splashes.size()>stains_before and fx.pieces[2].bounces>0:
            landed=true
    check(landed and fx.splashes.size()>30,"landing adds stains after the first burst")
    fx.clear()
    for i in range(23):
        var id:int=15+i%5
        fx.burst(5 if i%2 else 955,id,1,M.SCALE[id],-1 if i%2 else 1,"burst",25,seeded)
    for i in 480: fx.tick(1.0/60)
    check(fx.pieces.size()==23*8 and fx.moving==0 and fx.drops.is_empty(),"whole maximum wave remains after timers")
    for part in fx.pieces:
        check(part.rest and is_equal_approx(part.p.y,part.floor) and part.p.x>=18 and part.p.x<=942,"settles in bounds")
    var first=fx.pieces[0].p
    var stains=fx.splashes.size()
    for i in 3600: fx.tick(1.0/60)
    check(fx.pieces[0].p==first and fx.splashes.size()==stains and stains>0,"inactive floor remains intact for another minute")
    fx.clear()
    check(fx.pieces.is_empty() and fx.splashes.is_empty(),"attempt reset")
    print("Combat checks: %d passed, %d failed. Campaign score %d, vitality %d."%[passed,failed,run.score,run.hp])
    quit(1 if failed else 0)
