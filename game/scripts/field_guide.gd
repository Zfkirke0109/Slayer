extends RefCounted
## Both the pause journal and campaign picker open this catalog. Actor IDs are
## disjoint from equipment slots. -1 is the player's portrait.
const M=preload("res://scripts/watch_model.gd")
const T=M.Trip
const G=M.Gear
const C=M.Captains
const E=M.Endless
const TABS=["Patrol","Bosses","Blackthorn","Holidays","Keep","Armory","Enemy gear","Ranged"]
const PAGE=6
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
var return_mode:=M.Mode.PAUSE
var groups:Array=[]
var positions:Dictionary={}

func _init() -> void:
    groups=[[-1]+M.PATROL_IDS,[],[],[],[],range(M.Armory.ITEMS.size()),range(33,33+G.TROPHIES.size()),[]]
    for i in E.ORDER.size():
        var id:=E.boss(i)
        if id<0: continue
        groups[1].append(id)
        positions[id]=i
    for id in range(T.FIRST,T.FIRST+T.D.ACTORS.size()):
        if T.entry(id).kind==3: continue
        if T.ranged(id):
            groups[7].append(id)
            continue
        groups[2 if id>=T.SCOUTS else (3 if id<T.KEEP else 4)].append(id)
    # Officers first, then the original four Blackthorn families.
    groups[2]=groups[2].filter(func(id): return id>=E.FIRST_OFFICER)+groups[2].filter(func(id): return id<E.FIRST_OFFICER)

func open(h) -> void:
    return_mode=h.m.mode
    h.m.mode=M.Mode.GUIDE
    section=0
    leaf=0
    h.release_inputs()

func pages() -> int:
    return (groups[section].size()+PAGE-1)/PAGE

func select(h,tab:int) -> void:
    section=posmod(tab,TABS.size())
    leaf=0
    h.cue("dash")

func turn(h,dir:int) -> void:
    leaf+=dir
    if leaf<0 or leaf>=pages():
        section=posmod(section+dir,TABS.size())
        leaf=pages()-1 if dir<0 else 0
    h.cue("dash")

func tab_rect(i:int) -> Rect2:
    return Rect2(24+115*i,73,109,47)

func tap(h,p:Vector2) -> void:
    if h.BACK.has_point(p): h.overlay_action(0)
    elif PREV.has_point(p): turn(h,-1)
    elif NEXT.has_point(p): turn(h,1)
    else:
        for i in TABS.size():
            if tab_rect(i).has_point(p): select(h,i)

func key(h,k:int) -> void:
    match k:
        KEY_LEFT,KEY_PAGEUP: turn(h,-1)
        KEY_RIGHT,KEY_PAGEDOWN,KEY_SPACE,KEY_ENTER: turn(h,1)
        KEY_Q,KEY_UP: select(h,section-1)
        KEY_E,KEY_DOWN,KEY_TAB: select(h,section+1)
        KEY_ESCAPE,KEY_P,KEY_G,KEY_BACKSPACE: h.overlay_action(0)

func fit(h,x:float,y:float,txt:String,sz:int,color:Color,bold:=false,width:=323) -> void:
    var face:Font=h.headline if bold else h.font
    while sz>11 and face.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>width: sz-=1
    h.words(x,y,txt,sz,color,bold,width)

func card(h,id:int,x:int,y:int) -> void:
    var tone:=GOLD if section in [1,5] else (VIOLET if section==6 else SEA)
    h.box(Rect2(x,y,450,102),CARD,EDGE)
    h.draw_rect(Rect2(x+1,y+1,104,100),Color("#102930"))
    h.draw_rect(Rect2(x,y,3,102),tone)
    var base:=Vector2(x+55,y+93)
    var frame:=0 if h.reduced else int(h.local_time*7+id*3)%8
    var title:String
    var detail:String
    var feature:String
    var note:String
    if section in [5,6]:
        title=G.label(id)
        if id>=39:
            var index:=160+id-39-T.FIRST
            var tile:=Vector2((index%4*8+7)*64,(index/4)*64)
            h.draw_texture_rect_region(LAYERS,Rect2(x+9,y+5,92,92),Rect2(tile+Vector2(22,7),Vector2(42,42)))
            detail="Enemy only   /   All three ranks"
        else:
            h.paint_gear(id,Vector2(x+17,y+59),0 if id==6 else -.37,.72)
        if section==5:
            var a:Dictionary=M.Armory.ITEMS[id]
            detail="Damage %d    Reach %d    %.2f s"%[h.m.power+a.bonus,a.reach,a.delay*h.m.interval_factor]
            feature=a.perk
            note="Clear Keep %02d"%a.unlock if a.get("unlock",0)>0 else ("%d coins"%a.price if a.price else "Starting weapon")
            if h.inventory.owned.has(a.key): note+="   /   "+("Equipped" if h.inventory.equipped==id else "Owned")
            if h.ShopView.ORIGINALS.has(a.key): title+="   ·   "+h.shop_view.title_for(id)
        else:
            for tier in G.TIERS.size():
                if id in G.TIERS[tier]: detail="Enemy only   /   From round %d"%G.START[tier]
            feature=TROPHY_EFFECTS[id-33]
            note="Patrol specialty" if id>=39 else "Rotating equipment"
    elif id==-1:
        h.actor(0,frame,base.x,M.GROUND-base.y,1,.78)
        title="The Slayer"
        detail="Player   /   Black Knight"
        feature="Cut   ·   Jump   ·   Duck   ·   Dash"
        note="Equipped   /   "+h.inventory.item().name
    else:
        h.patrol_actor(id,frame,base,1,.81 if id<T.FIRST else .94)
        if id>=T.FIRST:
            var a:=T.entry(id)
            title=a.name.trim_prefix("Baby New Year — ")
            detail="Timed challenge" if id==T.CHERUB else a.role.capitalize()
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
        elif section==4:
            note+="   /   Keep %02d"%((id-T.KEEP)/2+1)
    fit(h,x+117,y+26,title,20,h.PAPER,true)
    fit(h,x+117,y+47,detail,15,tone,true)
    fit(h,x+117,y+69,feature,15,h.PAPER)
    fit(h,x+117,y+90,note,14,SEA)

func paint(h) -> void:
    h.draw_rect(Rect2(0,0,960,540),INK)
    h.words(25,49,"Patrol field guide",30,h.PAPER,true)
    h.words(325,45,"%d characters   /   %d weapons"%[T.FIRST+T.D.ACTORS.size()+1,groups[5].size()+groups[6].size()],17,SEA)
    h.button(h.BACK,"‹   Journal" if return_mode==M.Mode.PAUSE else "‹   Campaigns")
    for i in TABS.size():
        var r:=tab_rect(i)
        h.box(r,GOLD if i==section else CARD,GOLD if i==section else EDGE)
        h.words(r.position.x,103,TABS[i],16,INK if i==section else h.PAPER,true,109,HORIZONTAL_ALIGNMENT_CENTER)
    for i in PAGE:
        var index:=PAGE*leaf+i
        if index>=groups[section].size(): break
        card(h,groups[section][index],24+462*(i%2),132+110*(i/2))
    h.button(PREV,"‹   Previous")
    h.button(NEXT,"Next   ›")
    var label:="%s    /    %d entries       ·       %d of %d"%[TABS[section],groups[section].size(),leaf+1,pages()]
    h.words(210,502,label,18,SEA,true,540,HORIZONTAL_ALIGNMENT_CENTER)
