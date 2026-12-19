extends SceneTree
const M=preload("res://scripts/watch_model.gd")
const S=M.Trip.Story
const A=M.Arts
const Fx=preload("res://scripts/knockout.gd")
const DT=1.0/60
var failures:=0
var checks:=0

func check(ok:bool,msg:String) -> void:
    checks+=1
    if ok: return
    if failures<15: printerr("FAIL ",msg)
    failures+=1

func campaign() -> void:
    var m=M.new()
    check(S.LINES.size()==S.COUNT and S.STARTS.size()==S.CHAPTERS.size(),"chapter book")
    check(m.to_chapter(S.ROUTE,1) and m.to_chapter(S.ROUTE,0),"start without endless unlock")
    var maps:={}
    var actors:={}
    var bosses:={}
    var save:=ConfigFile.new()
    for n in S.COUNT:
        check(n==m.stage and m.mode==M.Mode.PLAY and m.trip.arrival>0,"arrival %d"%n)
        check(m.arena==S.ground(n) and not maps.has(m.arena),"unique stage")
        check(S.STARTS[S.chapter(n)]<=n and m.stage_title(n)!="","valid location")
        maps[m.arena]=true
        check((n>=9 and n<39)==(m.trip.map_index>=15 and m.trip.map_index<M.Endless.RIVER),"inside the castle")
        check(m.wave.size()==m.trip.lineup.size(),"formation")
        var title:String=m.stage_title(n)
        if n%2: m.trip.arrival=0
        else: m.step(5,0)
        var ticks:=0
        while m.mode==M.Mode.PLAY and ticks<2000:
            ticks+=1
            if m.intro_left>0:
                check(m.location_name()==title,"duel keeps home stage")
                check(not bosses.has(m.boss_profile),"unique boss")
                bosses[m.boss_profile]=true
                m.end_intro()
            var axis:=0.0
            if m.trip.clock>=0:
                actors[66]=true
                axis=signf(m.trip.seals[m.trip.seal]-m.x)
            for e in m.enemies:
                if m.command_post: check(e.profile in M.Captains.LEADERS,"isolated command post")
                actors[e.profile]=true
                m.deal_hit(e,e.hp)
            m.spawn_in=0
            m.step(DT,axis)
            m.events.clear()
        check(m.mode==M.Mode.SHOP and int(m.bag.records.get("7",-1))==n+1,"save stage %d"%(n+1))
        if m.mode!=M.Mode.SHOP: return
        m.bag.write_to(save)
        var retry=M.new()
        retry.bag.restore(save)
        check(retry.to_chapter(7,n) and retry.to_chapter(7,(n+2)%S.COUNT) and retry.to_chapter(7,n),"open replay and jump")
        check(retry.stage_title(n)==title and retry.bag.coins==m.bag.coins,"resumed stage")
        check(retry.max_hp<=21 and retry.shield_capacity<=3 and retry.power<=8,"retry ceilings")
        check(retry.bag.keep_record==clampi(n-8,0,30) and not retry.bag.records.has("5"),"Keep unlocks independent")
        check(m.campaign_complete()==(n==63),"completion")
        m.leave_shop()
        if n<63 and m.mode==M.Mode.SUPPLY: m.take_upgrade(0)
    check(maps.size()==64 and bosses.size()==40 and actors.size()==251,"campaign coverage")
    m.take_upgrade(0)
    check(m.stage==63 and m.mode==M.Mode.SUPPLY,"finished campaign cannot open another chest")
    check(not m.to_chapter(7,64) and m.stage==63,"no overflow")
    print("Story covered ",maps.size()," stages / ",actors.size()," profiles / ",bosses.size()," encounters")

func duels() -> void:
    var labels:={}
    var icons:={}
    var runs:=0
    for n in S.COUNT:
        var id:=S.boss(n)
        if id in [-1,66]: continue
        check(A.ARTS.has(id),"special for "+str(id))
        var row:Array=A.ARTS[id]
        labels[row[A.TITLE]]=true
        icons[row[A.SEAL]]=true
        for phase in 3:
            var m=M.new()
            m.trip.route=7
            m.start_stage(n)
            m.trip.arrival=0
            m.queue_index=m.wave.size()
            m.begin_intro()
            m.end_intro()
            var e=m.enemies[0]
            e.hp=[e.max_hp,int(e.max_hp*.55),1][phase]
            m.invuln=999
            check(e.max_hp>19+4*(n/2+maxi(n-15,0)/4),"increased boss health")
            m.step(DT,0)
            check(e.state=="special" and e.art_phase==phase,"special opens the duel")
            var active:=false
            var count:=0
            while e.state=="special" and count<140:
                count+=1
                m.step(DT,0)
                active=active or not m.shots.is_empty() or not m.trip.zones.is_empty()
                check(e.x>=0 and e.x<=960 and e.h>=-.01,"bounded special")
            check(active and e.state=="recover" and e.beat==0 and e.h==0,"effect and recovery "+str(id))
            var follow:=0
            while e.state!="special" and follow<1200:
                m.step(DT,0)
                follow+=1
            check(e.state=="special" and e.beat==(1 if phase==2 else 2),"original turns and enrage "+str(id))
            runs+=1
    check(runs==117 and labels.size()==39 and icons.size()==39 and A.ARTS.size()==39,"distinct specials")
    print("Duel patterns tested ",runs," across ",labels.size()," bosses")

func roster() -> void:
    var names:={}
    for id in range(155,170):
        var m=M.new()
        m.start_stage(44)
        m.spawn_in=99
        var e=m.spawn(2,1,id,true)
        names[M.Trip.entry(id).name]=true
        e.x=220
        m.advance_foe(e,DT)
        check(e.state=="tell" and e.gear<0,"ranged patrol keeps native gear")
        m.release_attack(e)
        check(m.shots.size()==[1,1,2,1,3][(id-155)%5]+int(id>=165),"volley size")
        for s in m.shots:
            check(s.style==M.Trip.entry(id).move and s.kind==int(s.style in ["pebble","cross"]),"native attack")
    check(names.size()==15,"named ranged units")
    var rng=RandomNumberGenerator.new()
    rng.seed=200
    var fx=Fx.new()
    for id in 251:
        if id==66: continue
        check(M.Trip.material(id)=="relic" if id==52 else M.Trip.material(id) in ["scout","adult"],"cast material "+str(id))
        fx.burst(460,id,-1,1,1,["slam","lift","sweep","low","burst"][id%5],0,rng,id%6)
        if M.Trip.intact(id):
            check(fx.pieces.is_empty() and fx.drops.is_empty(),"intact exit "+str(id))
            continue
        check(fx.pieces.size()==8 and fx.drops.size()>0 and fx.pieces[0].tones==Fx.REDS,"Full layers "+str(id))
        for tick in 180: fx.tick(DT)
        check(fx.moving==0 and fx.drops.is_empty(),"settled "+str(id))
        fx.clear()
    print("Verified 15 ranged profiles and 250 exit reactions")

func last_hit() -> void:
    var m=M.new()
    m.start_stage(0)
    m.hp=1
    m.invuln=0
    m.queue_index=m.wave.size()
    var e=m.spawn(2,1,2)
    m.launch(m.x,66,0,0)
    m.deal_hit(e,e.hp)
    m.step(DT,0)
    check(m.mode==M.Mode.PLAY and m.hp==1 and m.finish_delay>0 and m.shots.is_empty(),"last projectile disarmed")

func _initialize() -> void:
    last_hit()
    campaign()
    duels()
    roster()
    print("Story checks ",checks,", failures ",failures)
    quit(int(failures>0))
