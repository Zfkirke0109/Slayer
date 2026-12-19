extends SceneTree
## Use real attack windows and all their secondary effects, including layered bolts.
const M=preload("res://scripts/watch_model.gd")
const Guide=preload("res://scripts/field_guide.gd")
const Fx=preload("res://scripts/knockout.gd")
const DT=1.0/60
var checks:=0
var failed:=0

func expect(condition:bool,message:String) -> void:
    checks+=1
    if condition: return
    failed+=1
    if failed<12: printerr("FAIL ",message)

func rewards() -> void:
    var m=M.new()
    m.start_stage(0)
    var count:=0
    for round_no in range(1,501):
        var due:bool=round_no in [1,2,3,4,5,6,8,10,12,14,16,18,20,23,26,29,32,35,38] or (round_no>=40 and round_no%5==0)
        m.hp=1
        m.mode=M.Mode.SUPPLY
        m.shop()
        m.leave_shop()
        expect((m.mode==M.Mode.SUPPLY)==due,"chest schedule %d"%round_no)
        if due:
            count+=1
            var choices=m.upgrade_choices()
            expect(choices[0]!=choices[1] and choices[0]!=choices[2] and choices[1]!=choices[2],"unique late choices")
            m.take_upgrade(count%3)
        else:
            expect(m.hp==1,"no free healing %d"%round_no)
        expect(m.stage==round_no and m.mode==M.Mode.PLAY,"continuous play")
        expect(m.power<=8 and m.max_hp<=21 and m.finisher_bonus<=7 and m.shield_capacity<=3,"bounded growth")
        if round_no==100: expect(count==32,"32 chests in first 100 rounds")
    expect(m.power==8 and m.max_hp==21 and m.finisher_bonus==7,"caps reachable")
    expect(M.Armory.ITEMS[6].price==7500,"lawn mower exception")

func finisher(slot:int) -> int:
    var m=M.new()
    m.start_stage(100)
    m.power=8
    m.finisher_bonus=7
    m.interval_factor=.6
    m.bag.equipped=slot
    m.invuln=10
    m.spawn_in=10
    var e=m.spawn(0,-1,3)
    e.x=m.x+45
    e.stun=10
    m.combo_step=2
    m.chain_time=1
    m.attack()
    for j in 90: m.step(DT,0)
    expect(e.hp>0 and e.hp<e.max_hp,"full finisher against a basic round 101 foe, slot %d"%slot)
    return e.max_hp-e.hp

func challenge() -> void:
    var max_damage:=0
    for slot in M.Armory.ITEMS.size():
        max_damage=maxi(max_damage,finisher(slot))
    var m=M.new()
    m.start_stage(100)
    var e=m.spawn(0,-1,3)
    print("Round 101: basic HP ",e.max_hp,", strongest complete finisher ",max_damage,", boss HP ",m.spawn(3,-1,20).max_hp)
    expect(e.max_hp==73 and max_damage==51,"round 101 damage budget")
    m.enemies=[e]
    e.x=m.x+32
    m.spawn_in=8
    m.invuln=0
    m.bag.equipped=6
    for tick in 78:
        m.attack()
        m.step(DT,0)
    expect(m.hp==3 and e.hp>0,"held mower cannot interrupt every counterattack")
    var courts:={}
    for pos in M.Endless.ORDER.size():
        m.start_stage(pos)
        var id:int=m.boss_profile
        if id<0: continue
        var upcoming:String=m.stage_title(m.stage+1)
        m.begin_intro()
        if id==66:
            expect(not m.in_court,"clock puzzle retains its stage")
            continue
        expect(m.in_court and ((m.trip.map_index>=15 and m.trip.ledges().is_empty()) or (id==52 and m.trip.map_index==5 and m.trip.ledges().size()==2)),"boss arena layout")
        courts[m.trip.map_index]=true
        m.end_intro()
        expect(m.enemies.front().profile==id and upcoming==m.stage_title(m.stage+1),"duel preserves rotation")
        if id==M.Endless.SCRIBE:
            var s=m.enemies.front()
            m.release_attack(s)
            expect(m.trip.zones.size()==3 and M.Trip.hint(s)=="DUCK","ink marks and next signal")
            m.release_attack(s)
            expect(m.shots.size()==2,"ledger volley")
    expect(courts.size()==17,"seventeen distinct boss arenas")

func catalog() -> void:
    var book=Guide.new()
    var roster:Array=[]
    var arsenal:Array=[]
    for tab in book.TABS.size():
        if tab not in [5,6]: roster.append_array(book.groups[tab])
        else: arsenal.append_array(book.groups[tab])
    roster.sort()
    arsenal.sort()
    expect(roster==range(-1,251),"the player and every profile exactly once")
    # Armory slots 0-48, outfitter pieces 200+, then the eleven enemy-only items.
    var expected_gear:Array=range(M.Armory.ITEMS.size())
    for i in M.Arsenal.OUTFIT.size(): expected_gear.append(M.Arsenal.OUTFIT_BASE+i)
    expected_gear.append_array(range(M.Gear.FIRST,M.Gear.FIRST+M.Gear.TROPHIES.size()))
    expected_gear.sort()
    expect(arsenal==expected_gear,"armory and enemy gear exactly once")
    expect(M.Armory.ITEMS.size()==49 and M.Gear.FIRST>=M.Armory.ITEMS.size(),"enemy gear IDs never overlap armory slots")
    for slot in [9,19,29]:
        var m=M.new()
        m.trip.route=6
        m.start_stage(slot)
        expect(m.boss_profile==[20,21,154][slot/10] and m.wave.back()==3,"Blackthorn boss")
    # River and relay rounds draw expansion maps, so they must own an expansion floor strip
    # instead of archiving marks onto the classic arena that shares stage%9.
    for n in 30:
        var m=M.new()
        m.trip.route=6
        m.start_stage(n)
        if n in M.Trip.RIVER_ROUNDS or n in M.Trip.RELAY_ROUNDS:
            expect(m.trip.map_index>=0 and m.arena==M.Endless.CLASSIC_COUNT+m.trip.map_index,"Blackthorn expansion floor %d"%n)
        else:
            expect(m.trip.map_index<0 and m.arena==n%9,"Blackthorn classic floor %d"%n)
    expect(M.Captains.CARDS[20][1]=="Senior Patrol Leader" and M.Captains.CARDS[21][1]=="Assistant Senior Patrol Leader","patrol ranks")
    expect(M.Trip.entry(151).role=="Assistant Patrol Leader" and M.Trip.entry(152).role=="Assistant Patrol Leader","two assistants")

func reactions() -> void:
    var rng=RandomNumberGenerator.new()
    rng.seed=190
    var fx=Fx.new()
    for i in 6: fx.burst(305+60*i,67+i,1,1.0,1,"burst",0,rng,i)
    expect(fx.pieces.size()==48,"all eight layers per actor")
    var peak:int=fx.drops.size()
    for i in 210:
        fx.tick(DT)
        peak=maxi(peak,fx.drops.size())
    var brown:Array=fx.splashes.filter(func(d):return d.tones==Fx.MUD)
    var gold:Array=fx.splashes.filter(func(d):return d.tones==Fx.AMBER)
    expect(brown.size()==6 and gold.size()==6,"different reactions across the six landings")
    expect(peak<=Fx.MAX_DROPS+12 and fx.splashes.size()<=Fx.MAX_MARKS+12,"bounded group effect")
    expect(fx.drops.is_empty() and fx.moving==0,"settled")
    for intensity in [0,1,2]:
        fx.clear()
        fx.intensity=intensity
        for id in [15,66,67,37,52]: fx.burst(480,id,1,1.0,1,"burst",0,rng)
        if intensity<2: fx.burst(480,141,1,1.0,1,"burst",0,rng)
        for i in 180: fx.tick(DT)
        expect(fx.splashes.filter(func(d): return d.tones==Fx.MUD).size()==(6 if intensity==2 else 0),"comic landing for Full only")

func _initialize() -> void:
    rewards()
    challenge()
    catalog()
    reactions()
    print("Balance: %d checks, %d failures"%[checks,failed])
    quit(int(failed>0))
