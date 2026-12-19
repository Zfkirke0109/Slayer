extends RefCounted
## Both the pause journal and campaign picker open this catalog. Actor IDs are
## disjoint from equipment slots. -1 is the player's portrait.
const M=preload("res://scripts/watch_model.gd")
const T=M.Trip
const G=M.Gear
const C=M.Captains
const E=M.Endless
const TABS=["Patrol","Bosses","Blackthorn","Holidays","Keep","Armory","Enemy gear","Ranged","River","Camp"]
const PAGE=6
const STANCE=Rect2(436,373,211,54)
const TURN=Rect2(663,373,227,54)
const Crest=preload("res://scripts/boss_art_view.gd")
const PREV=Rect2(24,469,179,53)
const NEXT=Rect2(757,469,179,53)
const INK=Color("#0c2028")
const EDGE=Color("#395b60")
const CARD=Color("#16343e")
const GOLD=Color("#ffbc67")
const SEA=Color("#90dfce")
const VIOLET=Color("#ccafff")
const TROPHY_EFFECTS=["Sends a second wave","Marks a rift underfoot","Speeds up the patrol",
    "Three high notes","Marks two delayed rifts","Three high streaks",
    "Skipping acorns","A high arc","Paired low streaks","A quick flash","A fan of sparks"]
const ROLES=["Slinger","Bowman","Crossbowman","Rifleman","Thunder guard"]
const LAYERS=preload("res://art/havoc/layers.png")
var section:=0
var leaf:=0
var focus_index:=-1
var facing:=1
var action:=false
var return_mode:=M.Mode.PAUSE
var groups:Array=[]
var positions:Dictionary={}

func _init() -> void:
    var armory:Array=range(M.Armory.ITEMS.size())
    for i in M.Arsenal.OUTFIT.size(): armory.append(M.Arsenal.OUTFIT_BASE+i)
    groups=[[-1]+M.PATROL_IDS,[],[],[],[],armory,range(G.FIRST,G.FIRST+G.TROPHIES.size()),[],[],[]]
    for i in E.ORDER.size():
        var id:=E.boss(i)
        if id<0: continue
        groups[1].append(id)
        positions[id]=i
    for id in range(T.FIRST,T.FIRST+T.D.ACTORS.size()):
        if T.entry(id).kind==3: continue
        if id>=E.FESTIVE:
            groups[9 if id>=E.TRAIL else (4 if id>=E.HOUSE else 3)].append(id)
            continue
        if id>=E.CREWS:
            groups[8].append(id)
            continue
        if T.ranged(id):
            groups[7].append(id)
            continue
        groups[2 if id>=T.SCOUTS else (3 if id<T.KEEP else 4)].append(id)

    for tab in[3,4]:
        groups[tab]=groups[tab].filter(func(id): return id>=E.FESTIVE)+groups[tab].filter(func(id): return id<E.FESTIVE)
    # Officers first, then the original four Blackthorn families.
    groups[2]=groups[2].filter(func(id): return id>=E.FIRST_OFFICER)+groups[2].filter(func(id): return id<E.FIRST_OFFICER)

func open(h) -> void:
    return_mode=h.m.mode
    h.m.mode=M.Mode.GUIDE
    section=0
    leaf=0
    focus_index=-1
    h.release_inputs()

func pages() -> int:
    return (groups[section].size()+PAGE-1)/PAGE

func select(h,tab:int) -> void:
    focus_index=-1
    section=posmod(tab,TABS.size())
    leaf=0
    h.cue("dash")

func turn(h,dir:int) -> void:
    if focus_index>=0:
        focus_index=posmod(focus_index+dir,groups[section].size())
        leaf=focus_index/PAGE
        h.cue("dash")
        return
    leaf+=dir
    if leaf<0 or leaf>=pages():
        section=posmod(section+dir,TABS.size())
        leaf=pages()-1 if dir<0 else 0
    h.cue("dash")

func tab_rect(i:int) -> Rect2:
    return Rect2(24+92*i,73,85,47)

func card_rect(i: int) -> Rect2:
    return Rect2(24+462*(i%2),132+110*(i/2),450,102)

func inspect(h,index: int) -> void:
    if section==6 or index>=groups[section].size(): return
    action=false
    facing=1
    focus_index=index
    h.cue("dash")

func back(h) -> void:
    if focus_index>=0:
        focus_index=-1
        h.cue("dash")
    else: h.overlay_action(0)

func tap(h,p:Vector2) -> void:
    if h.BACK.has_point(p): back(h)
    elif PREV.has_point(p): turn(h,-1)
    elif NEXT.has_point(p): turn(h,1)
    elif focus_index>=0 and STANCE.has_point(p): action= not action
    elif focus_index>=0 and TURN.has_point(p): facing*=-1
    else:
        for i in TABS.size():
            if tab_rect(i).has_point(p):
                select(h,i)
                return
        if focus_index<0:
            for i in PAGE:
                if card_rect(i).has_point(p):
                    inspect(h,leaf*PAGE+i)
                    return

func key(h,k:int) -> void:
    match k:
        KEY_LEFT,KEY_PAGEUP: turn(h,-1)
        KEY_RIGHT,KEY_PAGEDOWN: turn(h,1)
        KEY_ENTER,KEY_SPACE:
            if focus_index>=0: action= not action
            elif section==6: turn(h,1)
            else: inspect(h,leaf*PAGE)
        KEY_T:
            if focus_index>=0: facing*=-1
        KEY_Q,KEY_UP: select(h,section-1)
        KEY_E,KEY_DOWN,KEY_TAB: select(h,section+1)
        KEY_ESCAPE,KEY_P,KEY_G,KEY_BACKSPACE: back(h)

func fit(h,x:float,y:float,txt:String,sz:int,color:Color,bold:=false,width:=323) -> void:
    var face:Font=h.headline if bold else h.font
    while sz>11 and face.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width: sz-=1
    h.words(x,y,txt,sz,color,bold,width)

const RANGED_ICONS:=[
    Rect2(24,17,28,28),Rect2(22,14,42,42),Rect2(25,16,36,36),
    Rect2(24,13,40,40),Rect2(24,14,40,40)
]

func card(h,id:int,x:int,y:int) -> void:
    var tone:=GOLD if section in [1,5] else (VIOLET if section==6 else SEA)
    var base:=Vector2(x+55,y+93)
    var frame:=0 if h.reduced else posmod(int(h.local_time*7)+id*3,8)
    var large:=focus_index>=0
    if large:
        var portrait:=Rect2(25,132,368,322)
        h.box(Rect2(24,132,912,322),CARD,EDGE)
        h.box(portrait,Color("#102930"),EDGE)
        var center:=portrait.get_center()
        for r in[126,138]:
            h.draw_arc(center,r,0,TAU,96,Color(tone,0.2),2)
        for i in 12:
            var arm:=Vector2.from_angle(i*PI/6)
            h.draw_line(center+arm*129,center+arm*135,tone,2)
        h.draw_rect(Rect2(411,156,4,184),tone)
        if section==1 and id!=T.CHERUB:
            Crest.stamp(h,id,Vector2(862,183),26,tone)
        base=Vector2(center.x,426)
        if id==52:
            frame=10 if action else 0
        elif action and id>=0:
            var count:=12 if id>=T.FIRST else 8
            frame=12 if h.reduced else 8+int(h.local_time*9)%count
        var stance:="Walk" if action else ("Dash" if id==-1 else "Action")
        if id==52: stance="Show Abraham" if action else "Show Moses"
        h.button(STANCE,stance)
        h.button(TURN,"Turn around")
    else:
        h.box(Rect2(x,y,450,102),CARD,EDGE)
        h.draw_rect(Rect2(x+1,y+1,104,100),Color("#102930"))
        h.draw_rect(Rect2(x,y,3,102),tone)
    var title:String
    var detail:String
    var feature:String
    var note:String
    if section in [5,6]:
        title=G.label(id) if section==6 else M.Armory.entry(id).name
        if section==6 and id>=G.RANGED:
            var index:=160+id-G.RANGED-T.FIRST
            var tile:=Vector2((index%4*8+7)*64,(index/4)*64)

            var region: Rect2=RANGED_ICONS[id-G.RANGED]
            h.draw_texture_rect_region(LAYERS,Rect2(x+9,y+5,92,92),Rect2(tile+region.position,region.size))
            detail="Enemy only   /   All three ranks"
        elif large:
            var outfit:=M.Arsenal.is_outfit(id)
            var span:float=56.0 if outfit else float(h.ShopView.SPAN[id])
            var zoom:=2.4 if outfit else minf(2.3,300.0/(span+12))
            h.paint_gear(id,Vector2(209-(56.0 if outfit else span*.45)*zoom,293),0 if outfit or id==6 else -.28,zoom)
        else:
            h.paint_gear(id,Vector2(x+17,y+59),0 if id==6 else -.37,.72)
        if section==5:
            var a:Dictionary=M.Armory.entry(id)
            if M.Arsenal.is_outfit(id):
                detail="Outfitter   /   "+a.kind
            else:
                detail="Damage %d    Reach %d    %.2f s"%[h.m.power+a.bonus,a.reach,a.delay*h.m.interval_factor]
            feature=a.perk
            note="%d coins"%a.price if a.price else ("Clear Keep %02d"%a.unlock if a.get("unlock",0)>0 else "Starting weapon")
            if a.get("rank",0)>0: note+="   /   Unlocks at round %d"%a.rank
            elif a.get("unlock",0)>0 and a.price: note="Clear Keep %02d"%a.unlock
            if h.inventory.has(id): note+="   /   "+("Equipped" if h.inventory.equipped==id else "Owned")
            if h.ShopView.ORIGINALS.has(a.key): title+="   ·   "+h.shop_view.title_for(id)
            if large and a.has("lore"):
                h.draw_multiline_string(h.font,Vector2(436,366),a.lore,HORIZONTAL_ALIGNMENT_LEFT,462,17,4,h.PAPER)
        else:
            for tier in G.TIERS.size():
                if id in G.TIERS[tier]: detail="Enemy only   /   From round %d"%G.START[tier]
            feature=TROPHY_EFFECTS[id-G.FIRST]
            note="Patrol specialty" if id>=G.RANGED else "Rotating equipment"
    elif id==-1:
        h.actor(int(large and action),frame,base.x,M.GROUND-base.y,facing if large else 1,2.28 if large else 0.78)
        title="The Slayer"
        detail="Player   /   Black Knight"
        feature="Cut   ·   Jump   ·   Duck   ·   Dash"
        note="Equipped   /   "+h.inventory.item().name
    else:
        if id==52 and not h.reduced and not large: frame=int(h.local_time*7)%20
        var scale:=0.81 if id<T.FIRST else 0.94
        if large: scale=2.28 if id<T.FIRST else 2.84
        h.patrol_actor(id,frame,base,facing if large else 1,scale)
        if id>=T.FIRST:
            var a:=T.entry(id)
            title=a.name.trim_prefix("Baby New Year — ")
            detail="Timed challenge" if id==T.CHERUB else (a.role if id>=E.CREWS else a.role.capitalize())
            feature="Golden hourglass staff" if id==T.CHERUB else a.weapon.capitalize()
            note=a.attack
            if T.ranged(id):
                detail=a.role+"   /   "+ROLES[(id-E.FIRST_RANGER)%5]
                note+="   /   "+["Cub patrol","Trail patrol","Eagle volley"][(id-E.FIRST_RANGER)/5]
        elif C.CARDS.has(id):
            var c:Array=C.CARDS[id]
            title=c[C.NAME]
            detail=c[C.RANK]
            feature=c[C.MOVE]
        else:
            title=M.RANK_NAMES[id]
            detail=["Trail Runner","Quartermaster","Signal Scout"][M.MUSTER_ROLES[M.MUSTER.find(id)]]
            feature=M.TRAITS[id]
            note="Adult leader" if id in C.LEADERS else ("Cub Scout" if id<3 else "Patrol member")
        if section==1:
            var offset:int=h.m.trip.offset if h.m.trip.route==0 else 0
            if return_mode==M.Mode.ROUTES and h.winter.route==0: offset=h.winter.pick
            var first:=posmod(positions[id]-offset,E.ORDER.size())+1
            if id==T.CHERUB: feature=note+"   ·   "+feature
            note="Watch %02d   /   "%first+("Collect six seals" if id==T.CHERUB else T.D.LEVELS[M.court_for(id)].name)
            if id!=T.CHERUB: feature="Special   /   "+M.Arts.ARTS[id][M.Arts.TITLE]
            var route:int=h.winter.route if return_mode==M.Mode.ROUTES else h.m.trip.route
            if route==T.Story.ROUTE:
                for stage in T.Story.COUNT:
                    if T.Story.boss(stage)==id:
                        note="Stage %02d   /   "%(stage+1)+T.Story.title(stage,M.NAMES)
                        break
        elif section==8:
            var landing:=(id-E.CREWS)/6
            note+="   /   Stage %02d"%(T.Story.RIVER_START+landing+1)
        elif section==9:
            note+="   /   Mic-o-ayye   /   Stage %02d"%(T.Story.RELAY_START+(id-E.TRAIL)/2+1)
        elif section==4:
            var room: int=5*((id-E.HOUSE)/2)+1 if id>=E.HOUSE else (id-T.KEEP)/2+1
            note+="   /   Keep %02d"%room
        elif section==3 and id>=E.FESTIVE:
            note+="   /   "+T.ROUTES[1+(id-E.FESTIVE)/6]
    if large:
        fit(h,436,193,title,33,h.PAPER,true,384 if section==1 else 460)
        fit(h,436,231,detail,21,tone,true,463)
        h.draw_line(Vector2(436,252),Vector2(890,252),EDGE,2)
        fit(h,436,289,feature,22,h.PAPER,true,462)
        fit(h,436,328,note,19,SEA,false,462)
        return
    fit(h,x+117,y+26,title,20,h.PAPER,true)
    fit(h,x+117,y+47,detail,15,tone,true)
    fit(h,x+117,y+69,feature,15,h.PAPER)
    fit(h,x+117,y+90,note,14,SEA)

func paint(h) -> void:
    h.draw_rect(Rect2(0,0,960,540),INK)
    h.words(25,49,"Patrol field guide",30,h.PAPER,true)
    h.words(325,45,"%d characters   /   %d weapons"%[T.FIRST+T.D.ACTORS.size()+1,groups[5].size()+groups[6].size()],17,SEA)
    var dest:="‹   Journal" if return_mode==M.Mode.PAUSE else "‹   Campaigns"
    h.button(h.BACK,"‹   All cards" if focus_index>=0 else dest)
    for i in TABS.size():
        var r:=tab_rect(i)
        h.box(r,GOLD if i==section else CARD,GOLD if i==section else EDGE)
        h.words(r.position.x,103,TABS[i],14,INK if i==section else h.PAPER,true,85,HORIZONTAL_ALIGNMENT_CENTER)
    h.button(PREV,"‹   Previous")
    h.button(NEXT,"Next   ›")
    if focus_index>=0:
        card(h,groups[section][focus_index],24,132)
        var position:="%s    /    %d of %d"%[TABS[section],focus_index+1,groups[section].size()]
        h.words(210,502,position,18,SEA,true,540,HORIZONTAL_ALIGNMENT_CENTER)
        return
    for i in PAGE:
        var index:=PAGE*leaf+i
        if index>=groups[section].size(): break
        var cell:=card_rect(i)
        card(h,groups[section][index],int(cell.position.x),int(cell.position.y))
    var label:="%s    /    %d entries       ·       %d of %d"%[TABS[section],groups[section].size(),leaf+1,pages()]
    var gear:=section==6
    h.words(210,502 if gear else 490,label,18,SEA,true,540,HORIZONTAL_ALIGNMENT_CENTER)
    if not gear: h.words(210,515,"Tap a card to inspect the equipment" if section==5 else "Tap a card to inspect the character",15,h.PAPER,false,540,HORIZONTAL_ALIGNMENT_CENTER)
