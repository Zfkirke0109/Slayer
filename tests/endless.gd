extends SceneTree
## Play the actual queued spawns through the shop and supply chest. Only combat
## and the wait between arrivals are accelerated. The clock uses normal movement.
const Model=preload("res://scripts/watch_model.gd")
const Endless=Model.Endless
const D=Model.Trip.D
const DT=1.0/60.0
var checks:=0
var failures:=0

func expect(condition:bool,message:String) -> void:
    checks+=1
    if not condition:
        if failures<16: printerr("FAIL: ",message)
        failures+=1

func clear_round(m,seen:Dictionary,bosses:Dictionary,gear:Dictionary) -> void:
    var elapse:=0
    while m.mode==Model.Mode.PLAY and elapse<3600:
        elapse+=1
        if m.intro_left>0:
            expect(not bosses.has(m.boss_profile),"boss repeated before full rotation")
            bosses[m.boss_profile]=true
            m.end_intro()
        var direction:=0.0
        if m.trip.clock>=0:
            seen[Model.Trip.CHERUB]=true
            direction=signf(m.trip.seals[m.trip.seal]-m.x)
        for e in m.enemies:
            if e.hp<=0: continue
            seen[e.profile]=true
            if e.gear>=0: gear[e.gear]=true
            m.deal_hit(e,e.hp)
        m.spawn_in=0
        m.step(DT,direction)
        m.events.clear()
    expect(m.mode==Model.Mode.SHOP,"failed to finish round %d"%(m.stage+1))
    expect(m.stage_kills+int(m.trip.raid_done)==m.wave.size(),"clear count")
    if m.boss_profile==Model.Trip.CHERUB:
        expect(m.trip.raid_done,"actual movement completes all six seals")

func play_laps(start:int,laps:int) -> void:
    var m=Model.new()
    expect(m.to_chapter(0,0,start),"start an endless run without unlocks")
    var expected_maps:=Model.NAMES.duplicate()
    for map in D.LEVELS: expected_maps.append(map.name)
    var gear:={}
    for lap in laps:
        var maps:={}
        var seen:={}
        var bosses:={}
        for slot in 54:
            var n:int=lap*54+slot
            var title:String=m.stage_title(n)
            expect(not maps.has(title),"map repeated before lap end")
            maps[title]=true
            expect(m.stage==n and m.trip.route==0,"round number never resets")
            expect(m.wave.size()<=23 and m.wave.size()==m.trip.lineup.size(),"bounded formations")
            if m.trip.map_index<0:
                expect(m.arena>=0 and m.arena<9 and title==Model.NAMES[m.arena],"original map")
            else:
                expect(title==D.LEVELS[m.trip.map_index].name and m.arena>=9,"expansion map")
                if D.LEVELS[m.trip.map_index].boss!="":
                    expect(Model.Trip.entry(m.boss_profile).id==D.LEVELS[m.trip.map_index].boss,"Keep boss in its wing")
            var preview:String=m.stage_title(n+1)
            clear_round(m,seen,bosses,gear)
            expect(m.bag.endless_record==n+1,"endless record")
            expect(m.bag.keep_record==0,"separate Keep progression")
            m.leave_shop()
            var coins:int=m.bag.coins
            var power:int=m.power
            var score:int=m.score
            m.take_upgrade(0)
            expect(m.stage==n+1 and m.stage_title(m.stage)==preview,"preview and next stage agree")
            expect(m.mode==Model.Mode.PLAY and m.power>=power and m.score==score and m.bag.coins==coins,"continuous run")
            expect(m.tempo==Model.pace_bonus(n+1),"continuous difficulty")
        expect(maps.size()==54 and expected_maps.all(func(t):return maps.has(t)),"all 54 maps")
        expect(bosses.size()==28 and bosses.has(66),"27 combat bosses plus one clock challenge")
        expect(seen.size()==149 and range(149).all(func(id):return seen.has(id)),"all 149 profiles")
        print("Start ",start+1,", lap ",lap+1,": ",maps.size()," maps / ",seen.size()," profiles / ",bosses.size()," encounters / next round ",m.stage+1)
    if laps>=2:
        for group in Model.Gear.TIERS:
            for id in group: expect(gear.has(id),"armed patrols include item "+str(id))

func _initialize() -> void:
    expect(Endless.ORDER.size()==54,"itinerary length")
    play_laps(0,3)
    play_laps(49,2)
    # Exercise all 54 rotated starts plus the boundary from a very late round.
    for start in 54:
        var run=Model.new()
        expect(run.to_chapter(0,0,start),"manual selection")
        var first:String=run.stage_title(0)
        var registered:={}
        for n in 54:
            run.start_stage(n)
            for id in run.trip.lineup:
                if id>=25: registered[id]=true
        expect(registered.size()==124,"all expansion entries guaranteed from start "+str(start))
        expect(first==run.stage_title(54),"rotation closes")
        run.start_stage(999999)
        var maps:={}
        for n in range(999999,1000053):
            maps[run.stage_title(n)]=true
            run.queue_index=run.wave.size()
            for t in 96: run.step(DT,0)
            run.leave_shop()
            run.take_upgrade(0)
            if run.stage!=n+1: break
        expect(maps.size()==54 and run.stage==1000053 and run.mode==Model.Mode.PLAY,"millionth round continuation")
    print("Endless: %d checks, %d failures."%[checks,failures])
    quit(int(failures>0))
