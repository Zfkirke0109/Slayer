extends RefCounted
## Only the itinerary wraps. Health, rewards, pace, upgrades and gear use the true round.
const Data=preload("res://scripts/havoc_data.gd")
const Captains=preload("res://scripts/captains.gd")
# Integers are the original ground slots. Strings are the expansion's stable IDs.
# Keep each original captain at its first-round position, with the command posts
# on the original grounds. Every other boss occupies its own themed stage.
const ORDER=[
    0, 1, 2, "mix_01", 4, "castle_stage_01", "xmas_01", "castle_stage_02", "castle_stage_03",
    "castle_stage_04", "castle_stage_05", 3, "castle_stage_06", "hanukkah_01", "castle_stage_07",
    "castle_stage_08", "ny_01", "castle_stage_09",
    "mix_02", "castle_stage_10", 5, "castle_stage_11", "xmas_02", "castle_stage_12",
    "castle_stage_13", "hanukkah_02", "castle_stage_14",
    "castle_stage_15", "castle_stage_16", 6, "ny_02", "castle_stage_17", "xmas_03",
    "castle_stage_18", "hanukkah_03", "castle_stage_19",
    "castle_stage_20", "castle_stage_21", "ny_03", 7, "xmas_04", "castle_stage_22",
    "castle_stage_23", "castle_stage_24", "castle_stage_25",
    "castle_stage_26", "hanukkah_04", 8, "castle_stage_27", "ny_04", "castle_stage_28",
    "mix_03","castle_stage_29","castle_stage_30",
    "river_01","river_02","river_03","river_04","river_05",
    "relay_01","relay_02","relay_03","relay_04","relay_05"
]
const FROSTFALL=4
const CLASSIC_COUNT=9
const FIRST_HOLIDAY=25
const FIRST_KEEP=67
const FIRST_WING_BOSS=127
const FIRST_BLACKTHORN=133
const FIRST_OFFICER=149
const SCRIBE=154
const FIRST_RANGER=155
const VESPER=170
const RIVER=45
const CREWS=171
const MASTERS=201
const RELAY=50
const FESTIVE=206
const HOUSE=224
const TRAIL=236
const CHIEFS=246


static func local_pair(area: int,round_index: int) -> Array:
    var first: int
    if area<0 or area>=RIVER: return[]
    if area>=15:
        first=HOUSE+2*((area-15)/5)
    else:
        var season:=area/4 if area<12 else (area-12+round_index)%3
        first=FESTIVE+season*6+2*posmod(area%4+round_index,3)
    return[first,first+1]

static func trail_crew(area: int) -> Array:
    var index:=area-RELAY
    var first:=TRAIL+2*index
    var other:=TRAIL+2*((index+2)%5)
    return[first,first+1,other,other+1,183+index,195+index]

static func crew(area: int) -> Array:
    var first:=CREWS+6*(area-RIVER)
    return range(first,first+6)

static var by_id:=index_maps()

static func index_maps() -> Dictionary:
    var indices:={}
    for i in Data.LEVELS.size(): indices[Data.LEVELS[i].id]=i
    return indices

static func position(number:int,offset:int) -> int:
    return posmod(number+offset,ORDER.size())

static func expansion(pos:int) -> int:
    return by_id.get(ORDER[pos],-1)

static func arena(pos:int) -> int:
    var index:=expansion(pos)
    return CLASSIC_COUNT+index if index>=0 else int(ORDER[pos])

static func title(pos:int,names:Array) -> String:
    var index:=expansion(pos)
    return Data.LEVELS[index].name if index>=0 else names[ORDER[pos]]

static func festival_boss(area: int) -> int:

    if area==5: return 52
    if area==7: return 50
    return FIRST_HOLIDAY+14*(area/4)+10+area%4

static func boss(pos:int) -> int:
    if ORDER[pos] is int and ORDER[pos]==7: return SCRIBE
    if pos<3*Captains.ORDER.size() and pos%3==2:
        return Captains.profile(pos)
    var area:=expansion(pos)
    if area<0: return -1
    if area>=RELAY: return CHIEFS+area-RELAY
    if area>=RIVER: return MASTERS+area-RIVER
    if area==14: return VESPER
    if area<12: return festival_boss(area)
    if area>=15 and (area-15)%5==4: return FIRST_WING_BOSS+(area-15)/5
    return -1

static func boss_name(id:int) -> String:
    if id<0: return ""
    if id<FIRST_HOLIDAY: return Captains.CARDS[id][Captains.NAME]
    return Data.ACTORS[id-FIRST_HOLIDAY].name.trim_prefix("Baby New Year — ")

# Reserve each map's signature patrols first. The remaining formation uses the
# original seeded role generator. Coverage doesn't depend on a lucky random roll.
static func visitors(pos:int,lap:int) -> Array:
    var area:=expansion(pos)
    var ids:Array=[]
    if area>=RELAY:
        ids=trail_crew(area)
    elif area>=RIVER:
        ids=crew(area)
    elif area>=15:
        var room:=area-15
        var wing:=FIRST_KEEP+10*(room/5)
        ids=[FIRST_KEEP+2*room,FIRST_KEEP+2*room+1]
        for j in 2: ids.append(wing+(room*2+3+lap*2+j)%10)
    elif area>=0 and area<12:
        var base:=FIRST_HOLIDAY+(area/4)*14
        for j in 5: ids.append(base+(area%4*3+j)%10)
    elif area>=12:
        for season in 3:
            ids.append(FIRST_HOLIDAY+season*14+(area+lap+season*3)%10)
    if area>=0 and area<RIVER:
        ids=local_pair(area,lap)+ids
    # Two distinct Blackthorn guests on each mixed patrol. Advance their pair
    # from lap to lap, but do not change the scripted tutorial or Frostfall.
    var pair:=(pos+lap)%8
    ids.append(FIRST_BLACKTHORN+pair*2)
    ids.append(FIRST_BLACKTHORN+pair*2+1)
    # Five rotating patrol officers, in addition to the two Blackthorn guests.
    if pos%2: ids.append(FIRST_OFFICER+(pos/2+lap)%(SCRIBE-FIRST_OFFICER))
    ids.append(FIRST_RANGER+posmod(pos-3+lap,15))
    return ids

static func prepare(m) -> void:
    var pos:=position(m.stage,m.trip.offset)
    m.arena=arena(pos)
    m.boss_profile=boss(pos)
    var roles:Array=[]
    var profiles:Array=m.trip.lineup
    profiles.clear()
    if m.trip.offset==0 and m.stage<m.WAVES.size():
        roles=m.WAVES[m.stage].duplicate()
        profiles.resize(roles.size())
        profiles.fill(-1)
    else:
        var rng:=RandomNumberGenerator.new()
        rng.seed=m.stage*7919+pos*41+17
        var count:=mini(22,8+m.stage/2)
        var guards:=2 if m.boss_profile in Captains.LEADERS else 0
        if m.arena==FROSTFALL:
            roles=m.MUSTER_ROLES.duplicate()
            profiles.append_array(m.MUSTER)
        else:
            var guests:=visitors(pos,m.stage/ORDER.size())
            for id in guests:
                profiles.append(id)
                roles.append(Data.ACTORS[id-FIRST_HOLIDAY].kind)
        while roles.size()<count-guards:
            var kind:=rng.randi_range(0,2)
            if not roles.is_empty() and roles.back()==2 and kind==2: kind=rng.randi_range(0,1)
            profiles.append(-1)
            roles.append(kind)
        if guards:
            profiles.append_array([15,16])
            roles.append_array([0,1])
        if m.boss_profile>=0:
            profiles.append(m.boss_profile)
            roles.append(3)
    if m.boss_profile in Captains.LEADERS:
        profiles[-3]=15
        profiles[-2]=16
    if m.boss_profile>=0: profiles[-1]=m.boss_profile
    m.wave=roles
