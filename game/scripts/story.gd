extends RefCounted

const E=preload("res://scripts/endless.gd")
const ROUTE=7
const TITLE="The Stolen Forest"
const CHIP="Whittling Chip"
const FOREST=[0,8,1,5,3,6,2,4,7]
const OUTSIDE=[12,0,2,3,1,13,4,6,5,7,8,9,10,11,14]
const RIVER_START=54
const RELAY_START=59
const COUNT=64
const STARTS=[0,4,9,14,19,24,29,34,39,44,49,54,59]
const CHAPTERS=["Smoke in the trees","The road home","Breach the gate","A feast for thieves",
    "The missing page","Fire below","The false sky","An empty crown","Tracks in the snow",
    "Under eight lights","The midnight auction","The river runs backwards","The lantern relay"]
const CAPTAINS={3:20,5:18,7:21,9:8,12:17,17:19,22:154,27:9,32:22,37:24,40:23,54:E.VESPER}
const LINES=[
    "They stole my Whittling Chip. It still had all four corners!",
    "The mill’s still turning. Where did the whole pine grove go?",
    "Quickfox has the ferry. He can keep the hat.",
    "The abbey mural shows a forest folded into a little green card.",
    "Briar’s patrol set the gorge alight. Cross before it spreads.",
    "My missing pines are printed on this scrap of paper.",
    "Copperbeat’s marching band is drowning out the sawmill.",
    "Snow hides the road. Follow the green sparks up the ridge.",
    "My castle, at last. Why is Red Ridge flying his own flag?",
    "There’s a light in every window. I live alone.",
    "The bridge is down. They were expecting company.",
    "Flint has my keys on a string around his neck.",
    "From the wall I can see a bare hillside where my cedars stood.",
    "An iron gate and one very stubborn old friend.",
    "They’ve turned my portraits to face the wall.",
    "Fifty places set. One invitation signed with a black feather.",
    "Cut across the stairs before the sentries reach the hall.",
    "A half-burnt order reads ‘Bring the Chip to the vault.’",
    "The throne is sealed. The steward points west.",
    "Someone tore out every page about the Whittling Chip.",
    "A red line runs from the vault to the winter fair.",
    "The Scribe knows whose hand drew that line.",
    "Fold a corner of the Chip and a grove folds up inside it.",
    "The Atlas shows a second vault under the foundry.",
    "Somebody’s casting a thousand little brass pine trees.",
    "Fresh footprints lead over the cooling pipes.",
    "Blue Peak is guarding the mould. It’s still warm.",
    "In the glass I see a purple cloak running upstairs.",
    "They’re stamping auction tickets. Each one buys a grove.",
    "A narrow stair winds above the smoke.",
    "A sleigh waits in the snow below the east tower.",
    "The painted stars are moving. Someone is behind the sky.",
    "Cross the bridge while the stars line up.",
    "From the dome I can see the lights of the winter fair.",
    "The vault is open. The guards are facing in.",
    "Only one of those reflections has muddy boots.",
    "They left the gold. The Chip’s case is full of pine needles.",
    "A purple thread on the latch. A cold draft from the throne.",
    "A hollow crown on my throne. The thief is already outside.",
    "The lodge guests saw a purple cloak on the north trail.",
    "Three sets of tracks. One leaves a trail of acorns.",
    "That’s the last pine in the hollow. It’s getting smaller.",
    "A broken sleigh runner points back down the ridge.",
    "A parcel marked ‘One forest.’ Empty. Nice try.",
    "A green card flashes under the northern lights.",
    "The crowd splits around a cart piled high with lanterns.",
    "A brass coin buys a name. Vesper, my old forest warden.",
    "Two faces turn in the light. One points to the auction.",
    "Eight flames lean towards the midnight camp.",
    "Vesper’s selling my forest at midnight. Squirrels included.",
    "The clock has lost a hand. We’re down to minutes.",
    "Through the smoke I can just make out the parade route.",
    "Light six seals in order to stop the auction clock.",
    "There’s Vesper. Time to take back my Whittling Chip.",
    "The Chip unfolded my trees. Why is the river flowing uphill?",
    "Two flags on the ridge. Someone’s signalling the dam.",
    "That ferry is tied to a treetop. We’re running out of time.",
    "The lifeguards hauled a brass key out of the deep end.",
    "The last corner of my Whittling Chip fits the lock. Here goes.",
    "The river’s back. The Mic-o-ayye Scouts sent me a race bib.",
    "Ellis brought a canoe. I brought fifty pounds of armour.",
    "Mara’s lantern is somewhere between the beans and the corn.",
    "Jesse says to follow the stars. The one on my left just moved.",
    "One last handoff. Arlen wants the lantern and my Whittling Chip!"
]

static func chapter(n:int) -> int:
    return (n+1)/5

static func map_index(n:int) -> int:
    if n<9: return -1
    if n<39: return 15+n-9
    if n>=RIVER_START: return E.RIVER+n-RIVER_START
    return OUTSIDE[n-39]

static func ground(n:int) -> int:
    return FOREST[n] if n<9 else E.CLASSIC_COUNT+map_index(n)

static func title(n:int,names:Array) -> String:
    return names[FOREST[n]] if n<9 else E.Data.LEVELS[map_index(n)].name

static func boss(n:int) -> int:
    if n>=RELAY_START: return E.CHIEFS+n-RELAY_START
    if n>=RIVER_START: return E.MASTERS+n-RIVER_START
    if CAPTAINS.has(n+1): return CAPTAINS[n+1]
    if n>=9 and n<39 and (n-9)%5==4: return E.FIRST_WING_BOSS+(n-9)/5
    var area:=map_index(n)
    if area>=0 and area<12: return E.festival_boss(area)
    return -1

static func prepare(m) -> void:
    var n:int=m.stage
    m.arena=ground(n)
    m.boss_profile=boss(n)
    var ids:Array=m.trip.lineup
    ids.clear()
    if n<9:
        for i in 3:
            ids.append(m.PATROL_IDS[(n*2+i)%m.PATROL_IDS.size()])
            ids.append(E.FIRST_BLACKTHORN+(n*3+i)%21)
    elif n<39:
        var room:=n-9
        var wing:=E.FIRST_KEEP+room/5*10
        for i in 7+room/10:
            ids.append(wing+(room*2+i)%10)
        ids.insert(3,E.FIRST_OFFICER+room%5)
    elif n>=RELAY_START:
        var area:=map_index(n)
        ids.append_array(E.trail_crew(area))
        ids.append_array(E.trail_crew(E.RELAY+(n-RELAY_START+1)%5).slice(0,4))
    elif n>=RIVER_START:
        var area:=map_index(n)
        ids.append_array(E.crew(area))
        var guests:=E.crew(E.RIVER+(n-RIVER_START+4)%5)
        ids.append_array(guests.slice(0,3))
        ids.append(E.FIRST_OFFICER+n%5)
    else:
        var area:=map_index(n)
        for i in 11:
            var season:int=area/4 if area<12 else (n+i)%3
            ids.append(E.FIRST_HOLIDAY+season*14+(area*3+i)%10)
    if n>=9 and n<RIVER_START:

        var pair:=E.local_pair(map_index(n),0)
        ids.push_front(pair[1])
        ids.push_front(pair[0])

    if n in[1,3,5,6,7,8,39,40,41,42,43,44]:
        ids.insert(1,E.CREWS+(n%6)+(6 if n>=6 and n<39 else 0))
    if n>0: ids.insert(2,E.FIRST_RANGER+(n-1)%15)
    if n>=14: ids.insert(7,E.FIRST_RANGER+(n+6)%15)
    if m.boss_profile in E.Captains.LEADERS: ids.append_array([15,16])
    if m.boss_profile>=0: ids.append(m.boss_profile)
    m.wave=[]
    for id in ids:
        if id==m.boss_profile: m.wave.append(3)
        elif id<E.FIRST_HOLIDAY: m.wave.append(m.MUSTER_ROLES[m.MUSTER.find(id)])
        else: m.wave.append(E.Data.ACTORS[id-E.FIRST_HOLIDAY].kind)
