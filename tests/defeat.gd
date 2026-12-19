extends SceneTree
const M=preload("res://scripts/watch_model.gd")
const Fall=preload("res://scripts/knockdown.gd")
const DT=1.0/60
const MOTIONS=["low","sweep","lift","slam","burst"]
const Fx=preload("res://scripts/knockout.gd")
# Armory finishers: greatsword, flail/cudgel, thunder hammer, halberd, frost scythe, lance/crossbow, cannon.
const FINISHERS=["behead","crush","shock","rend","shatter","skewer","burn"]
const ALL_MOTIONS=MOTIONS+FINISHERS
var failures:=0
var checks:=0
var target:=""
var g

func _initialize() -> void:
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with("--screens="): target=arg.trim_prefix("--screens=")
    call_deferred("run")

func check(ok:bool,message:String) -> void:
    checks+=1
    if ok: return
    failures+=1
    if failures<12: printerr("FAIL ",message)

func snap(label:String) -> void:
    if target=="": return
    g.queue_redraw()
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    check(img!=null and img.save_png(target+"/"+label+".png")==OK,label)

func defeat(id:int,x:float,altitude:float,style:String) -> void:
    var face:int=-1 if x>g.m.x else 1
    var kind:int=M.Trip.entry(id).kind if id>=25 else (3 if id in M.Captains.ORDER else 0)
    var foe=g.m.spawn(kind,face,id)
    foe.x=x
    foe.h=altitude
    var kills:int=g.m.kills
    var coins:int=g.inventory.coins
    g.m.deal_hit(foe,foe.hp,style)
    g.m.deal_hit(foe,100,style)
    g.consume_events()
    check(g.m.kills==kills+1 and g.inventory.coins>coins and g.pickups.size()==1,"one hit credit")
    g.pickups.clear()
    g.dust.clear()
    g.m.enemies.clear()

func adult_profiles() -> void:
    var fx=g.knockout
    var total:=0
    for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
        if M.Trip.material(id)!="adult": continue
        total+=1
        for mode in [2,1,0]:
            g.effects=mode
            fx.intensity=mode
            for reduced in [false,true]:
                g.reduced=reduced
                g.winter.clear_reactions()
                fx.reset_motion()
                defeat(id,-18 if id%2 else 980,float((id%4)*32),ALL_MOTIONS[id%ALL_MOTIONS.size()])
                if mode==0:
                    check(fx.pieces.is_empty() and fx.drops.is_empty() and fx.splashes.is_empty(),"FX Off")
                    check(g.winter.knockdowns.size()==1 and g.winter.knockdowns[0].still,"static pose with FX Off")
                    continue
                check(fx.pieces.size()==8 and g.winter.knockdowns.is_empty(),"all layers for adult %d / FX %d"%[id,mode])
                check(not fx.drops.is_empty() and not fx.splashes.is_empty(),"visible impact %d"%id)
                if mode==1 or reduced: check(fx.ribbons.is_empty(),"simplified effects")
                # Boss finales run longer by design: a held pose, a fountain and a slow-motion beat.
                for tick in (240 if Fx.is_boss(id) else 180): fx.tick(DT)
                check(fx.moving==0 and fx.drops.is_empty() and fx.settled(),"settled %d"%id)
                for part in fx.pieces:
                    check(part.rest and part.p.is_finite() and part.p.x>=18 and part.p.x<=942,"rest in bounds")
    check(total==129,"all adult profiles")
    finishers()
    boss_finales()
    saturation()
    fx.reset_motion()
    g.effects=2
    fx.intensity=2
    g.reduced=false
    g.winter.clear_reactions()
    # A new event must still be visible after earlier attacks have filled the pools.
    fx.palette=fx.REDS
    for n in fx.MAX_MARKS: fx.pool(55,408,3,0)
    fx.palette=fx.AMBER
    for n in fx.COMIC_LIMIT: fx.pool(55,410,2,0)
    for i in 16:
        defeat(15+i%5,120+i*44,0,"burst")
        var x:=120+i*44
        check(fx.drops.any(func(d): return d.p.x==x),"fresh spray during group attack")
        check(fx.ribbons.any(func(r): return r.p.x==x),"fresh trail during group attack")
        check(fx.splashes.any(func(d): return d.p.x==x and d.r>=12),"fresh primary mark during group attack")
        check(fx.splashes.size()<=fx.MAX_MARKS+fx.COMIC_LIMIT,"bounded ground marks")
        check(fx.drops.size()<=fx.MAX_DROPS and fx.ribbons.size()<=fx.MAX_RIBBONS,"bounded group attack")
    fx.reset_motion()
    defeat(52,640,0,"sweep")
    g.m.mode=M.Mode.LOST
    for tick in 80: g._physics_process(DT)
    g.m.mode=M.Mode.PLAY
    check(g.winter.knockdowns.size()==1 and g.winter.knockdowns[0].profile==52,"relic remains on ground")
    check(not g.winter.knockdowns.is_empty() and g.winter.knockdowns[0].age==Fall.DURATION,"last impact settles after player defeat")
    check(fx.pieces.is_empty() and fx.drops.is_empty(),"relic is not a combatant with blood")
    relic_explosion()
    check(g.m.spawn(3,1,M.Trip.CHERUB).is_empty(),"timed challenge stays noncombat")
    g.winter.clear_reactions()
    # The room transition must not clear the final hit while it is still airborne.
    g.m.start_stage(2)
    g.m.queue_index=g.m.wave.size()-3
    g.m.spawn_in=0
    defeat(15,640,80,"lift")
    for tick in floori(M.FINISH_HOLD/DT):
        g.m.step(DT,0)
        fx.tick(DT)
    check(not g.m.command_post and g.m.spawn_in>0,"hold the room until the last tick")
    check(fx.pieces.size()==8 and fx.pieces.all(func(p): return p.bounces>0),"land before command post")
    g.m.step(DT,0)
    g.consume_events()
    check(g.m.command_post and g.knockout==g.post_floor,"command post still starts")
    g.clear_round()
    g.m.start_stage(0)
    g.m.spawn_in=100

func reset_fx(mode:int,reduced:bool) -> void:
    g.effects=mode
    g.knockout.intensity=mode
    g.reduced=reduced
    g.shake=0.0
    g.winter.clear_reactions()
    g.knockout.reset_motion()

# Six ordinary adults spread across the patrol rig and the layered roster.
func adult_sample() -> Array:
    var pool:=[]
    for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
        if M.Trip.valid(id) and M.Trip.material(id)=="adult" and not Fx.is_boss(id): pool.append(id)
    var n:=pool.size()
    return [pool[0],pool[n/5],pool[2*n/5],pool[3*n/5],pool[4*n/5],pool[n-1]]

func body(fx) -> Array:
    return fx.pieces.slice(fx.pieces.size()-8)

func settle(fx,limit:int) -> int:
    for tick in limit:
        if fx.settled(): return tick
        fx.tick(DT)
    return limit if not fx.settled() else limit

# Each armory finisher keeps its own silhouette, fluids and remains on adults.
func finishers() -> void:
    var fx=g.knockout
    var sample:=adult_sample()
    for id in sample:
        for motion in FINISHERS:
            for setup in [[2,false],[1,false],[2,true]]:
                var mode:int=setup[0]
                var reduced:bool=setup[1]
                reset_fx(mode,reduced)
                defeat(id,480,float(id%3)*30.0,motion)
                var label:="%s %d FX %d%s"%[motion,id,mode," reduced" if reduced else ""]
                check(fx.pieces.size()==8 and not fx.splashes.is_empty(),"layers and pool "+label)
                var parts:Array=body(fx)
                var full:bool=mode==2 and not reduced
                if not full:
                    check(fx.fountains.is_empty() and fx.flashes.is_empty() and fx.smoke.is_empty() and fx.ribbons.is_empty(),"simplified "+label)
                if reduced: check(parts.all(func(p): return p.hold<=fx.elapsed) and fx.glare==0.0,"no hold or flash "+label)
                match motion:
                    "behead":
                        check(parts[0].v.y<-400 or reduced,"head launched "+label)
                        if full: check(fx.fountains.size()==1,"neck fountain "+label)
                    "shock":
                        check(parts.all(func(p): return p.tint==Fx.CHAR),"charred "+label)
                        if full: check(fx.flashes.size()==1 and parts.all(func(p): return p.hold>fx.elapsed),"x-ray beat "+label)
                    "burn":
                        check(parts.all(func(p): return p.tint==Fx.CHAR),"burnt "+label)
                        if full: check(not fx.smoke.is_empty() and fx.splashes.any(func(m): return m.tones==Fx.SCORCH),"smoke and scorch "+label)
                    "shatter":
                        check(parts.all(func(p): return p.tint==Fx.ICE) and fx.ribbons.is_empty(),"frozen "+label)
                        if full: check(fx.drops.any(func(d): return d.tones==Fx.FROST),"ice shards "+label)
                    "crush":
                        check(fx.splashes.any(func(m): return m.r>=29*M.Trip.size(id)*1.4 if id>=25 else m.r>=29*M.SCALE[id]*1.4),"wide pool "+label)
                        if full: check(fx.drops.any(func(d): return d.tones==Fx.BONE),"bone shards "+label)
                    "skewer":
                        if full:
                            var forward:int=fx.drops.filter(func(d): return d.v.x>0).size()
                            check(forward*3>=fx.drops.size()*2,"exit spray "+label)
                    "rend":
                        check(parts[2].guts,"entrails "+label)
                        if full: check(fx.ribbons.size()>=4,"long arcs "+label)
                var ticks:int=settle(fx,240)
                check(fx.settled() and ticks<240,"finisher settles "+label)
                check(fx.pieces.all(func(p): return p.rest and p.p.x>=18 and p.p.x<=942 and is_equal_approx(p.p.y,p.floor)),"rests in bounds "+label)
                check(fx.drops.size()<=fx.MAX_DROPS+fx.COMIC_LIMIT and fx.splashes.size()<=fx.MAX_MARKS+fx.COMIC_LIMIT,"bounded "+label)
    # Edges and airborne kills with every finisher.
    for motion in FINISHERS:
        reset_fx(2,false)
        defeat(sample[0],-18,96,motion)
        defeat(sample[5],980,96,motion)
        settle(fx,300)
        check(fx.settled() and fx.pieces.all(func(p): return p.rest and p.p.x>=18 and p.p.x<=942),"edge and airborne "+motion)

# Adult bosses get one of four distinct finales on top of the weapon finisher.
func boss_finales() -> void:
    var fx=g.knockout
    var seen:={}
    var bosses:=0
    for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
        if M.Trip.material(id)!="adult" or not Fx.is_boss(id): continue
        bosses+=1
        var pattern:int=Fx.finale_for(id)
        seen[pattern]=true
        for setup in [[2,false],[1,false],[2,true]]:
            var mode:int=setup[0]
            var reduced:bool=setup[1]
            reset_fx(mode,reduced)
            defeat(id,480,0,MOTIONS[id%5])
            var label:="boss %d %s FX %d%s"%[id,Fx.FINALES[pattern],mode," reduced" if reduced else ""]
            var parts:Array=body(fx)
            check(fx.finale==pattern and parts.size()==8,"finale chosen "+label)
            if reduced:
                check(fx.glare==0.0 and fx.slowmo==0.0 and g.shake<.2 and parts.all(func(p): return p.hold<=fx.elapsed),"calm finale "+label)
            elif mode==1:
                check(fx.glare==0.0 and fx.fountains.is_empty() and g.shake>0.2,"light finale "+label)
            else:
                check(fx.glare>0 and fx.slowmo>0 and g.shake>=.4,"flash and slow motion "+label)
                match pattern:
                    0: check(fx.fountains.size()==1 and parts[0].v.y<=-500,"geyser "+label)
                    1: check(fx.ribbons.size()>=2 and parts.filter(func(p): return p.v.x<0).size()==4,"cleave "+label)
                    2: check(fx.due.size()==1 and parts.all(func(p): return p.hold>fx.elapsed),"implode "+label)
                    3: check(fx.fountains.size()==1 and parts.slice(2).all(func(p): return p.hold>fx.elapsed) and parts[0].hold<=fx.elapsed,"topple "+label)
            var ticks:int=settle(fx,240)
            check(fx.settled() and ticks<240,"finale settles "+label)
            check(fx.glare==0.0 and fx.pieces.all(func(p): return p.rest and p.p.x>=18 and p.p.x<=942),"finale rests "+label)
    check(bosses==27,"all adult bosses")
    check(seen.size()==4,"all four finales in use")
    reset_fx(2,false)

# Saturation: a full group of finishers and four boss finales land on the same frame.
func saturation() -> void:
    var fx=g.knockout
    reset_fx(2,false)
    var peak:={"drops":0,"smoke":0,"fountains":0,"flashes":0,"ribbons":0}
    var sample:=adult_sample()
    for i in 16:
        defeat(sample[i%6],60+i*55,float(i%3)*40.0,FINISHERS[i%FINISHERS.size()])
    for id in [17,35,127,250]:
        defeat(id,200+(id%5)*120,0,"burst")
    for tick in 400:
        fx.tick(DT)
        peak.drops=maxi(peak.drops,fx.drops.size())
        peak.smoke=maxi(peak.smoke,fx.smoke.size())
        peak.fountains=maxi(peak.fountains,fx.fountains.size())
        peak.flashes=maxi(peak.flashes,fx.flashes.size())
        peak.ribbons=maxi(peak.ribbons,fx.ribbons.size())
    check(peak.drops<=fx.MAX_DROPS+fx.COMIC_LIMIT and peak.smoke<=fx.MAX_SMOKE and peak.fountains<=fx.MAX_FOUNTAINS,"saturated pools bounded %s"%peak)
    check(peak.flashes<=fx.MAX_FLASHES and peak.ribbons<=fx.MAX_RIBBONS,"saturated flashes bounded")
    check(fx.settled() and fx.pieces.size()==160 and fx.pieces.all(func(p): return p.rest),"saturated scene settles")
    check(fx.splashes.size()<=fx.MAX_MARKS+fx.COMIC_LIMIT,"saturated marks bounded")
    reset_fx(2,false)

# The Dreidel keeps its intact knockdown and adds an explosion that respects FX and motion.
func relic_explosion() -> void:
    var blast=g.relic_blast
    for setup in [[2,false],[1,false],[0,false],[2,true]]:
        var mode:int=setup[0]
        var reduced:bool=setup[1]
        reset_fx(mode,reduced)
        blast.clear()
        defeat(52,480,0,"slam")
        var label:="relic FX %d%s"%[mode," reduced" if reduced else ""]
        check(g.winter.knockdowns.size()==1 and g.winter.knockdowns[0].relic,"intact relic fall "+label)
        check(g.knockout.pieces.is_empty() and g.knockout.drops.is_empty(),"no blood on relic "+label)
        if mode==0:
            check(not blast.active(),"no explosion with FX Off")
            continue
        check(blast.bursts.size()==1 and not blast.sparks.is_empty(),"explosion "+label)
        check(blast.coins.is_empty()==(mode==1 or reduced),"gelt only at full effects "+label)
        check(blast.bursts[0].still==reduced,"still glow with reduced motion "+label)
        for tick in 200: blast.tick(DT)
        check(not blast.active(),"explosion finishes "+label)
    for i in 5: blast.start(Vector2(480,360),2,false)
    check(blast.bursts.size()<=blast.MAX_BURSTS and blast.sparks.size()<=blast.MAX_SPARKS and blast.coins.size()<=blast.MAX_COINS,"relic bursts bounded")
    blast.clear()
    reset_fx(2,false)

func frame() -> Image:
    g.queue_redraw()
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    img.convert(Image.FORMAT_RGBA8)
    return img

# Sampled pixel difference against the empty arena, every third pixel in both directions.
func changed(a:Image,b:Image,area:Rect2i) -> int:
    var w:int=a.get_width()
    var clip:=area.intersection(Rect2i(0,0,w,a.get_height()))
    var da:=a.get_data()
    var db:=b.get_data()
    var n:=0
    for y in range(clip.position.y,clip.end.y,3):
        var row:=y*w*4
        for x in range(clip.position.x,clip.end.x,3):
            var i:=row+x*4
            if absi(da[i]-db[i])+absi(da[i+1]-db[i+1])+absi(da[i+2]-db[i+2])>60: n+=1
    return n

# Share of the live silhouette that the settled frame still shows unchanged in place.
# A body that never fell, or a sprite that kept drawing after defeat, scores near 1.
func standing(live:Image,rest:Image,base:Image,area:Rect2i) -> float:
    var w:int=live.get_width()
    var dl:=live.get_data()
    var dr:=rest.get_data()
    var db:=base.get_data()
    var total:=0
    var same:=0
    for y in range(area.position.y,area.end.y,3):
        for x in range(maxi(0,area.position.x),mini(w,area.end.x),3):
            var i:=(y*w+x)*4
            if absi(dl[i]-db[i])+absi(dl[i+1]-db[i+1])+absi(dl[i+2]-db[i+2])<=60: continue
            total+=1
            if absi(dr[i]-dl[i])+absi(dr[i+1]-dl[i+1])+absi(dr[i+2]-dl[i+2])<=30: same+=1
    return float(same)/maxf(1.0,total)

func save(img:Image,label:String) -> void:
    if target!="": check(img.save_png(target+"/"+label+".png")==OK,label)

# Render every valid profile in groups of six: alive, at impact, mid-animation and settled.
# Pixel checks compare each frame with the empty arena, so a missing sprite, a body that
# vanishes or one left standing after the fall fails even without looking at the images.
func render_roster() -> void:
    if DisplayServer.get_name()=="headless": return
    var ground:int=int(M.GROUND)
    var rendered:=0
    g.m.x=-160
    for mode in [1,2]:
        g.effects=mode
        g.knockout.intensity=mode
        g.reduced=false
        g.knockout.reset_motion()
        g.winter.clear_reactions()
        g.relic_blast.clear()
        var base:Image=await frame()
        var batch:=[]
        var last:int=M.Trip.FIRST+M.Trip.D.ACTORS.size()-1
        for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
            if M.Trip.valid(id): batch.append(id)
            if batch.size()<6 and id!=last: continue
            if batch.is_empty(): continue
            var foes:=[]
            for slot in batch.size():
                var pid:int=batch[slot]
                var kind:int=M.Trip.entry(pid).kind if pid>=25 else (3 if pid in M.Captains.ORDER else 0)
                var foe=g.m.spawn(kind,-1,pid)
                foe.x=80+slot*160
                foe.h=0
                foe.stun=1.0
                foes.append(foe)
            var live:Image=await frame()
            if rendered==0:
                # Negative control: an unchanged upright frame must read as standing.
                check(standing(live,live,base,Rect2i(20,ground-175,120,115))>.9,"upright detector sees a standing body")
            for slot in batch.size():
                var cx:int=80+slot*160
                check(changed(live,base,Rect2i(cx-60,ground-150,120,160))>=30,"visible live sprite %d FX %d"%[batch[slot],mode])
            for slot in batch.size():
                var motion:String=ALL_MOTIONS[(batch[slot]+mode)%ALL_MOTIONS.size()]
                g.m.deal_hit(foes[slot],foes[slot].hp,motion)
                g.m.deal_hit(foes[slot],100,motion)
            g.consume_events()
            g.pickups.clear()
            g.dust.clear()
            g.m.enemies.clear()
            var tag:="roster%d_%03d"%[mode,batch[0]]
            var impact:Image=await frame()
            save(live,tag+"_live")
            save(impact,tag+"_impact")
            for slot in batch.size():
                var cx:int=80+slot*160
                check(changed(impact,base,Rect2i(cx-80,ground-170,160,190))>=20,"visible impact %d FX %d"%[batch[slot],mode])
            for tick in 200:
                g.winter.tick(g,DT)
                g.knockout.tick(DT)
                g.relic_blast.tick(DT)
                if tick==11:
                    var moving:Image=await frame()
                    save(moving,tag+"_motion")
                    check(changed(moving,base,Rect2i(0,ground-200,960,230))>=batch.size()*20,"visible animation from %d FX %d"%[batch[0],mode])
            var rest:Image=await frame()
            save(rest,tag+"_settled")
            # Nothing may remain upright where it stood, and no full-height figure anywhere.
            for slot in batch.size():
                var cx:int=80+slot*160
                var kept:=standing(live,rest,base,Rect2i(cx-60,ground-175,120,115))
                check(kept<.35,"no standing body %d FX %d (%.2f)"%[batch[slot],mode,kept])
            check(changed(rest,base,Rect2i(0,ground-200,960,48))<=24,"no full-height figure after %d FX %d"%[batch[0],mode])
            # Every body must still be visible where it came to rest.
            for fall in g.winter.knockdowns:
                var spot:=Vector2i(fall.landing)
                check(changed(rest,base,Rect2i(spot.x-55,spot.y-50,110,62))>=12,"resting pose visible %d FX %d"%[fall.profile,mode])
            for k in g.knockout.pieces.size()/8:
                var torso:Dictionary=g.knockout.pieces[k*8+2]
                check(torso.rest and changed(rest,base,Rect2i(int(torso.p.x)-24,int(torso.p.y)-24,48,40))>=4,"resting remains visible near x %d FX %d"%[int(torso.p.x),mode])
            check(g.winter.knockdowns.size()+g.knockout.pieces.size()/8==batch.size(),"one resting body per profile from %d"%batch[0])
            rendered+=batch.size()
            g.knockout.reset_motion()
            g.winter.clear_reactions()
            g.relic_blast.clear()
            batch.clear()
    check(rendered==2*(129+120+1),"rendered every combat profile in both effect levels")
    print("Rendered ",rendered/2," profiles at FX Low and Full on ",RenderingServer.get_current_rendering_driver_name()," | ",RenderingServer.get_video_adapter_name())
    g.m.x=475

func run() -> void:
    g=load("res://scenes/watch.tscn").instantiate()
    g.save_path="user://defeat-%d.cfg"%OS.get_process_id()
    root.add_child(g)
    g.set_physics_process(false)
    g.m.x=475
    g.m.stage_time=8
    g.m.spawn_in=100
    adult_profiles()
    await render_roster()
    g.winter.clear()
    var total:=0
    for id in M.Trip.FIRST+M.Trip.D.ACTORS.size():
        if M.Trip.material(id)!="scout": continue
        total+=1
        for mode in [2,1,0]:
            g.effects=mode
            g.knockout.intensity=mode
            for reduced in [false,true]:
                g.reduced=reduced
                g.winter.clear_reactions()
                var height:=float(id%3)*38.0
                var x:=4.0 if id%2 else 957.0
                defeat(id,x,height,["low","sweep","lift","slam","burst"][id%5])
                check(g.knockout.drops.is_empty() and g.knockout.pieces.is_empty(),"intact scout")
                check(g.winter.knockdowns.size()==1,"one pose for each Scout")
                if g.winter.knockdowns.is_empty(): continue
                var fall:Fall=g.winter.knockdowns[0]
                if reduced or mode==0: check(fall.center==fall.landing,"reduced pose")
                else: check(is_equal_approx(fall.center.y+fall.pivot,M.GROUND-height),"start at hit height")
                for i in 80:
                    g.winter.tick(g,DT)
                    if i in [0,9,18]: check(fall.center.x>=60*fall.size and fall.center.x<=960-60*fall.size,"arc in bounds")
                check(fall.center==fall.landing and is_equal_approx(absf(fall.rotation),PI/2),"resting on ground")
                check(fall.center.x>=60*fall.size and fall.center.x<=960-60*fall.size,"edges")
                g.winter.tick(g,15)
                check(g.winter.knockdowns.has(fall) and fall.center==fall.landing,"no walk cycle or timeout")
    check(total==120,"all scout profiles")
    g.winter.clear_reactions()
    g.effects=2
    g.knockout.intensity=2
    g.reduced=false
    var i:=0
    for id in [0,140,206,171,240,249]:
        defeat(id,[24,193,339,615,766,931][i],float(i%2)*43.0,["sweep","slam","lift"][i%3])
        i+=1
    await snap("start")
    for tick in 80:
        g.winter.tick(g,DT)
        if tick in [9,24,37,79]: await snap("fall%d"%tick)
    for j in 24:
        defeat(206,300,0,"low")
        g.winter.tick(g,1.2)
    check(g.winter.knockdowns.size()<=7,"overlapping groups bounded")
    g.clear_round()
    check(g.winter.knockdowns.is_empty(),"clear after stage")
    defeat(247,380,0,"lift")
    g.winter.tick(g,.10)
    g.reduced=true
    g.winter.tick(g,.02)
    var fixed:Fall=g.winter.knockdowns[0]
    check(fixed.still and fixed.center==fixed.landing,"motion toggle settles immediately")
    g.m.events.append(["post"])
    g.consume_events()
    check(g.winter.knockdowns.is_empty(),"command post clears the previous encounter")
    # Require stable instance IDs on every draw through a seven-atlas set.
    var ids:={}
    for frame in [10,11,12,13,65,66]:
        for key in 7:
            var rid:int=g.winter.sheet(key,frame).get_instance_id()
            if frame==10: ids[key]=rid
            check(ids[key]==rid,"visible atlas was evicted")
    if target!="":
        g.guide.open(g)
        for section in [2,3,7,8,9]:
            g.guide.select(g,section)
            g.queue_redraw()
            await RenderingServer.frame_post_draw
        g.guide.back(g)
        for key in 7:
            check(g.winter.sheet(key,200).get_instance_id()==ids[key],"guide displaced combat atlas")
    g.winter.sheet(1,201)
    g.winter.sheet(1,202)
    check(g.winter.sheets.size()==6,"trim idle atlases")
    g.commit_best()
    DirAccess.remove_absolute(g.save_path)
    print("Defeat ",total," Scouts, 129 adults, 1 relic and 1 timed challenge, ",checks," checks, ",failures," failures")
    if failures==0: g.return_to_camp()
    else: quit(1)
