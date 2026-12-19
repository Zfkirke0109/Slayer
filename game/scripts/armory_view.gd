extends RefCounted
## A self-contained shop, including a solo brass gong for trying equipment.
## The two collector sprites are also used in the separate adult command post.
const Armory=preload("res://scripts/armory.gd")
const Arsenal=preload("res://scripts/arsenal.gd")
const CABINET=preload("res://art/cabinet.png")
const ORIGINALS={"prism":["Silicone Dildo",0],"comet":["G'lorp",1]}
const PERKS={"prism":"Bouncy hits stun for longer","comet":"Stretches · drops burst eggs"}
const PAPER=Color("#f7e8c9")
const AMBER=Color("#ffb56b")
const TEAL=Color("#a2c9bc")
const INK=Color("#102328")
const TRY_RECT=Rect2(610,181,308,111)
const SPAN=[72,49,72,110,70,90,82,94,77,87,77,77,80,70,82,105,82,85,90,82,105,96,111,81,96,108,98,105,76,101,106,108,105,109,102,110,95,
    111,105,94,112,120,116,118,115,116,116,116,93]
var elapsed:=0.0
var period:=.4
var swinging:=false
var chain:=0
var impact:=0.0

func reset() -> void:
    elapsed=0
    swinging=false
    chain=0
    impact=0

func try_swing(host,slot:int) -> void:
    if swinging: return
    if Arsenal.is_outfit(slot):
        impact=.4
        host.cue("chime")
        return
    var item:Dictionary=Armory.ITEMS[slot]
    chain=1+chain%3
    period=clampf(item.delay*1.6,.36,.75)
    elapsed=0
    swinging=true
    impact=0
    host.cue("mower" if slot==6 else String(item.get("cue","dash")))

func tick(host,dt:float) -> void:
    impact=maxf(0,impact-dt)
    if not swinging: return
    var before:=elapsed
    elapsed+=dt
    if before<period*.5 and elapsed>=period*.5:
        impact=.4
        host.cue("chime")
    if elapsed>=period: swinging=false

# Long 2.1.5 names shrink to fit the card instead of being cut mid-word.
static func fit(host,text:String,size:int,width:float) -> int:
    while size>12 and host.headline.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width: size-=1
    return size

func title_for(slot:int) -> String:
    var gear:Dictionary=Armory.entry(slot)
    if ORIGINALS.has(gear.key): return ORIGINALS[gear.key][0]
    return gear.name

func paint_item(host,slot:int,anchor:Vector2,angle:float,scale_factor:float,length:=1.0,face:=1) -> void:
    var key:String=Armory.entry(slot).key
    if ORIGINALS.has(key):
        var row:int=ORIGINALS[key][1]
        host.draw_set_transform(anchor,angle*face,Vector2(face*length,1)*scale_factor)
        host.draw_texture_rect_region(CABINET,Rect2(-16,-34,144,88),Rect2(0,176*row,288,176))
        host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    else:
        host.paint_gear(slot,anchor,angle,scale_factor,face,length)

func practice(host,slot:int) -> void:
    if Arsenal.is_outfit(slot):
        host.box(TRY_RECT,Color("#091c22"),AMBER if impact>0 else Color("#426766"))
        host.arsenal_view.showcase(host,slot,TRY_RECT,impact/.4)
        host.words(783,201,"PERMANENT",12,AMBER,true,124,HORIZONTAL_ALIGNMENT_RIGHT)
        return
    var key:String=Armory.ITEMS[slot].key
    var t:float=elapsed/period if swinging else 0.0
    var arc:=sin(t*PI)
    var glow:=impact/.4
    var ground:=TRY_RECT.end.y-8
    host.box(TRY_RECT,Color("#091c22"),AMBER if swinging else Color("#426766"))
    for i in 5:
        var y:float=TRY_RECT.position.y+17+i*20
        host.draw_line(Vector2(612,y),Vector2(916,y),Color("#12282e"),1)
    host.draw_line(Vector2(611,ground),Vector2(916,ground),Color("#47615b"),2)
    var long_arm:=key in ["claw","comet","hook"]
    # Move the knight with the swing, keeping his glove on the handle.
    var lunge:float=16.0 if long_arm else clampf(105-SPAN[slot]*.87,8,58)
    var hero_x:=664.0+arc*lunge
    var hand:=Vector2(hero_x+22,ground-41)
    var center:=Vector2(866 if long_arm else 798,ground-41)
    if key=="mower": center.y=ground-18
    center.x+=glow*9
    var support:=Vector2(center.x,ground)
    host.draw_line(support,center,Color("#794b33"),8)
    host.draw_line(support-Vector2(13,0),support+Vector2(13,0),Color("#ce854b"),5)
    for i in 5:
        host.draw_circle(center,[19,17,14,9,6][i],[Color("#352025"),Color("#ffc376"),Color("#a2592c"),Color("#592e2c"),AMBER][i])
    host.draw_arc(center,16,3.2,5.1,12,PAPER,1.6,true)
    var angle:=lerpf(-.37 if key in ["pike","scythe","parasol"] else -.54,.04,arc)
    if swinging: angle-=sin(t*TAU)*.16
    var zoom:=.88
    var length:=1.0
    if long_arm:
        angle=-.31*(1.0-arc)
        length=lerpf(.79,2.02 if key!="hook" else 1.72,arc)
    elif key=="mower":
        angle=0
    host.actor(0,1 if arc>.6 else 0,hero_x,host.Model.GROUND-ground,1,.83)
    if slot==6 or (slot>=20 and slot<Arsenal.FIRST): host.winter.special(host,slot,hand,1,zoom,t,swinging,true)
    else: paint_item(host,slot,hand,angle,zoom,length)
    if glow>0:
        for ray in 8:
            var v:=Vector2.RIGHT.rotated(TAU*ray/8+.25)
            var start:Vector2=center+v*(22+14*(1-glow))
            host.draw_line(start,start+v*glow*11,Color(1,.79,.33,glow),2,true)
    if key=="comet" and chain==3 and glow>0:
        var egg:=center+Vector2(-42*(1-glow),35-glow*30-32*sin(glow*PI))
        host.draw_set_transform(egg,1.3*glow,Vector2(.74,1))
        host.draw_circle(Vector2.ZERO,9,Color("#abff70"))
        host.draw_circle(Vector2(-2,-4),2,PAPER)
        host.draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    var tag:="TAP TO TRY" if chain==0 else "HIT %d / 3"%chain
    host.words(783,201,tag,12,AMBER,true,124,HORIZONTAL_ALIGNMENT_RIGHT)

func paint(host) -> void:
    var inventory=host.inventory
    var selected:int=host.selection
    var page:int=host.page
    var model=host.m
    host.draw_rect(Rect2(0,0,960,540),Color("#0b1b20"))
    host.draw_rect(Rect2(590,99,347,414),Color("#10262b"))
    host.draw_line(Vector2(29,88),Vector2(935,88),Color("#456160"),1.5)
    host.words(29,47,"Camp armory",33,PAPER,true)
    host.words(31,73,host.stage_label()+"%d   ·   +%d coins"%[model.stage+1,model.round_coins],16,TEAL)
    host.button(host.PREVIOUS_PAGE,"‹")
    host.button(host.NEXT_PAGE,"›")
    host.words(420,58,"%d / %d"%[page+1,Armory.PAGES.size()],20,PAPER,true,92,HORIZONTAL_ALIGNMENT_CENTER)
    host.coin_mark(Vector2(731,51))
    host.guide.fit(host,751,59,"%d coins"%inventory.coins,23,AMBER,true,182)
    for slot in Armory.PAGES[page].size():
        var i:int=Armory.PAGES[page][slot]
        var item:Dictionary=Armory.entry(i)
        var r:Rect2=host.card_rect(slot)
        var owned:bool=inventory.has(i)
        var status:String="Equipped" if inventory.equipped==i else ("Owned" if owned else "%d coins"%item.price)
        if inventory.locked(i): status=inventory.lock_label(i).replace("Clear ","").replace("Reach r","R")
        host.box(r,Color("#304b48") if selected==i else Color("#182f34"),AMBER if selected==i else Color("#405c60"))
        if selected==i: host.draw_rect(Rect2(r.position,Vector2(4,r.size.y)),AMBER)
        if Arsenal.is_outfit(i):
            host.arsenal_view.icon(host,i,r.position+Vector2(52,39),.72)
            host.words(r.position.x+103,r.position.y+33,item.name,fit(host,item.name,17,159),PAPER,true,159)
            host.words(r.position.x+103,r.position.y+56,status,15,TEAL if owned else AMBER,true,159)
            if item.kind=="Rare": host.words(r.position.x+226,r.position.y+18,"RARE",11,AMBER,true,36,HORIZONTAL_ALIGNMENT_RIGHT)
            continue
        var zoom:=minf(.80,78.0/(SPAN[i]+12))
        var offset:=Vector2(52-SPAN[i]*.45*zoom,39 if i in [6,12] else 47)
        if i==5: offset.y=53
        if i==6: offset.y=16
        paint_item(host,i,r.position+offset,0 if i in [6,12] else -.28,zoom)
        host.words(r.position.x+103,r.position.y+33,title_for(i),14 if i==32 else fit(host,title_for(i),17,159),PAPER,true,159)
        host.words(r.position.x+103,r.position.y+56,status,15,TEAL if owned else AMBER,true,159)
    var gear:Dictionary=Armory.entry(selected)
    var mine:bool=inventory.has(selected)
    var piece:=Arsenal.is_outfit(selected)
    var using:bool=inventory.equipped==selected
    var affordable:bool=inventory.coins>=gear.price
    host.words(609,130,title_for(selected),23 if selected==32 else 26,PAPER,true)
    host.words(610,152,PERKS.get(gear.key,gear.perk),15,TEAL)
    if ORIGINALS.has(gear.key):
        var prefix:String="Alien silicone ovipositor" if gear.key=="comet" else "Silicone"
        host.words(610,172,prefix+"   ·   Patrol: "+gear.name,13,AMBER,true)
    if piece: host.words(610,172,gear.kind+"   ·   Outfitter",13,AMBER,true)
    practice(host,selected)
    var stats=["Damage","Reach","Interval"]
    var values=["","",""]
    if piece:
        stats=["Type","Unlock","Status"]
        values=[gear.kind,"Round %d"%gear.rank if gear.rank>0 else "Open","Owned" if mine else "%d"%gear.price]
    else:
        values=[str(model.power+gear.bonus),str(gear.reach),("%.2f s"%(gear.delay*model.interval_factor))]
    for i in 3:
        var x:=611+i*103
        host.words(x,314,stats[i],14,TEAL,false,100,HORIZONTAL_ALIGNMENT_CENTER)
        host.words(x,337,values[i],18,PAPER,true,100,HORIZONTAL_ALIGNMENT_CENTER)
        if i>0: host.draw_line(Vector2(x,304),Vector2(x,338),Color("#385451"),1)
    var caption:="Buy & equip · %d"%gear.price
    if piece: caption="Buy · %d"%gear.price
    if using: caption="Equipped"
    elif mine: caption="Owned" if piece else "Equip"
    elif not affordable: caption="Need %d more coins"%(gear.price-inventory.coins)
    if inventory.locked(selected): caption=inventory.lock_label(selected)
    var enabled:bool=not using and not inventory.locked(selected) and (mine or affordable) and not (piece and mine)
    host.box(host.BUY,AMBER if enabled else Color("#254144"),PAPER if host.overlay_choice==host.BUY_ACTION else Color("#69827c"))
    host.words(611,391,caption,19,INK if enabled else TEAL,true,306,HORIZONTAL_ALIGNMENT_CENTER)
    var action:="Back to results"
    if model.shop_return==host.Model.Mode.SUPPLY:
        action="Campaign complete  ›" if model.campaign_complete() else "Supply chest  ›"
        if model.skip_chest():
            action=host.stage_label()+"%d  ›"%(model.stage+2)
            var supply:int=model.stage+2
            while not model.chest_at(supply): supply+=1
            if model.trip.route==0 or supply<model.Trip.length(model.trip.route):
                host.words(610,431,"Next supply after "+host.stage_label().to_lower()+str(supply),15,TEAL,false,307,HORIZONTAL_ALIGNMENT_CENTER)
    host.button(host.CONTINUE,action,host.overlay_choice==host.CONTINUE_ACTION)
    if host.save_error: host.words(32,533,"Could not save progress on this device.",15,AMBER)
