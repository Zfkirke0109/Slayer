extends RefCounted
## The Stolen Bell. The only persistent cursor is the number of cleared stages.
const E=preload("res://scripts/endless.gd")
const ROUTE=7
const FOREST=[0,8,1,5,3,6,2,4,7]
const OUTSIDE=[12,0,2,3,1,13,4,6,5,7,8,9,10,11,14]
const COUNT=54
const STARTS=[0,4,9,14,19,24,29,34,39,44,49]
const CHAPTERS=["Smoke in the trees","The road home","Breach the gate","A feast for thieves",
    "The missing page","Fire below","The false sky","An empty crown","Tracks in the snow",
    "Under eight lights","The last toll"]
const CAPTAINS={3:20,5:18,7:21,9:8,12:17,17:19,22:154,27:9,32:22,37:24,40:23,54:E.VESPER}
const LINES=[
    "That’s my bell in their camp. And those are my boots.",
    "Flour on the trail. Someone rolled the bell through the mill.",
    "Quickfox has the ferry. He can keep the hat.",
    "The abbey walls echo with a bell that isn’t here.",
    "Briar’s patrol set the gorge alight. Cross before it spreads.",
    "A copper wheel lies in the dust. The cart won’t get far.",
    "Copperbeat is covering the trail with a drum march.",
    "Snow hides the road. Follow the sparks on the ridge.",
    "My castle, at last. Why is Red Ridge flying his own flag?",
    "There’s a light in every window. I live alone.",
    "The bridge is down. They were expecting company.",
    "Flint has my keys on a string around his neck.",
    "From the wall you can see the bell cart in the courtyard.",
    "An iron gate and one very stubborn old friend.",
    "They’ve turned my portraits to face the wall.",
    "Fifty places set. One invitation signed with a black feather.",
    "Cut across the stairs before the sentries reach the hall.",
    "A half-burnt order reads ‘Move the bell before midnight.’",
    "The throne is sealed. The steward points west.",
    "Every page that mentions the bell has been torn out.",
    "A red line runs from the vault to the winter fair.",
    "The Scribe knows whose hand drew that line.",
    "One black feather marks the page on counterfeit crowns.",
    "Take the foundry plans from the keeper of the stacks.",
    "Someone’s casting a copy of my bell.",
    "Fresh footprints lead over the cooling pipes.",
    "Blue Peak is guarding the mould. It’s still warm.",
    "In the glass I see a purple cloak running upstairs.",
    "Silence the forge. Listen for the real bell.",
    "A narrow stair winds above the smoke.",
    "A sleigh waits in the snow below the east tower.",
    "The painted stars are moving. Someone is behind the sky.",
    "Cross the bridge while the stars line up.",
    "From the dome I can see the lights of the winter fair.",
    "The vault is open. The guards are facing in.",
    "Only one of those reflections has muddy boots.",
    "They left all the gold and took a single brass clapper.",
    "A purple thread on the latch. A cold draft from the throne.",
    "A hollow crown on my throne. The thief is already outside.",
    "The lodge guests saw a bell ringer take the north trail.",
    "Three sets of tracks. Only one sinks deep into the snow.",
    "The pines are shaking. That sound is getting closer.",
    "A broken sleigh runner points back down the ridge.",
    "The stolen bell is wrapped and tagged ‘Do not shake.’",
    "Too late. A purple cloak slips under the northern lights.",
    "The crowd splits around a cart piled high with lanterns.",
    "A brass coin buys a name. Vesper, my old bell ringer.",
    "The dancers turn as one to block the pavilion doors.",
    "Eight flames lean towards the midnight camp.",
    "Vesper plans to ring the whole valley awake at midnight.",
    "The clock has lost a hand. We’re down to minutes.",
    "Through the smoke I can just make out the parade route.",
    "Light six seals in order to stop the countdown.",
    "There’s Vesper. One last toll, then I’m taking my bell home."
]

static func chapter(n:int) -> int:
    return (n+1)/5

static func map_index(n:int) -> int:
    if n<9: return -1
    if n<39: return 15+n-9
    return OUTSIDE[n-39]

static func ground(n:int) -> int:
    return FOREST[n] if n<9 else E.CLASSIC_COUNT+map_index(n)

static func title(n:int,names:Array) -> String:
    return names[FOREST[n]] if n<9 else E.Data.LEVELS[map_index(n)].name

static func boss(n:int) -> int:
    if CAPTAINS.has(n+1): return CAPTAINS[n+1]
    if n>=9 and n<39 and (n-9)%5==4: return E.FIRST_WING_BOSS+(n-9)/5
    var area:=map_index(n)
    if area>=0 and area<12: return E.FIRST_HOLIDAY+14*(area/4)+10+area%4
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
    else:
        var area:=map_index(n)
        for i in 11:
            var season:int=area/4 if area<12 else (n+i)%3
            ids.append(E.FIRST_HOLIDAY+season*14+(area*3+i)%10)
    if n>0: ids.insert(2,E.FIRST_RANGER+(n-1)%15)
    if n>=14: ids.insert(7,E.FIRST_RANGER+(n+6)%15)
    if m.boss_profile in E.Captains.LEADERS: ids.append_array([15,16])
    if m.boss_profile>=0: ids.append(m.boss_profile)
    m.wave=[]
    for id in ids:
        if id==m.boss_profile: m.wave.append(3)
        elif id<E.FIRST_HOLIDAY: m.wave.append(m.MUSTER_ROLES[m.MUSTER.find(id)])
        else: m.wave.append(E.Data.ACTORS[id-E.FIRST_HOLIDAY].kind)
