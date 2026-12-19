extends RefCounted
## One special per combat boss. The countdown uses attacks, not elapsed frames,
## so special turns never replace an entry in the boss's original move list.
const ARTS={
    # Name, tint, travel, lift, rotation in turns, sigil, windup in seconds
    17:["Cathedral Crash","#ffa161","leap",108,.0,0,1.12],
    8:["Fault Line","#ff7659","rush",15,.03,1,.96],
    20:["Foxfire Crossing","#ffba55","cross",54,.04,2,.88],
    18:["Briar Maze","#8ce5a6","rise",63,-.03,3,1.15],
    9:["Summit Break","#79c5ff","leap",143,1.,4,1.09],
    21:["Rolling Thunder","#f99865","rush",25,1.,5,1.02],
    19:["Undertow","#53e8f2","back",44,-.11,6,1.02],
    22:["Storm Relay","#bda3ff","cross",80,.0,7,.92],
    23:["Whiteout","#86f2ff","rise",117,-.06,8,1.14],
    24:["Solar Flare","#ffd15e","rise",125,1.,9,1.10],
    35:["Midwinter Snare","#ff6866","back",19,.04,10,1.03],
    36:["Glacier Fall","#94e3ff","leap",126,.04,11,1.22],
    37:["Hushed Choir","#b7ebdb","rise",70,.0,12,1.02],
    38:["Express Delivery","#ff7884","cross",138,.01,13,1.22],
    49:["Procession of Light","#ffcd6c","rise",95,.03,14,1.23],
    50:["Royal Spin","#7adbff","rush",41,2.,15,1.03],
    51:["Black Wick","#ec9478","back",49,-.07,16,1.07],
    52: ["Gilded Orbit","#77dcff","cross",64,0.0,17,1.14],
    63:["Minute Hand","#ca9cff","rise",92,-1.,18,1.16],
    64:["Meteor Shower","#ff6866","leap",158,.13,19,1.06],
    65:["Overflow","#ffe07c","back",71,-.14,20,.96],
    127:["Falling Gate","#d8e2ed","rush",26,.0,21,.98],
    128:["Table for Two","#ff875d","back",12,-.03,22,1.14],
    129:["Lost Meridian","#67efdc","rise",102,.08,23,1.17],
    130:["Molten Spokes","#ff8245","leap",112,.98,24,1.14],
    131:["Totality","#b895ff","rise",134,-.08,25,1.15],
    132:["Crown of Echoes","#ffe080","cross",98,-1.,26,1.16],
    154:["Redaction","#ff7b94","back",34,.06,27,1.10],
    170: ["Closing Canopy","#a5e18e","leap",146,-.03,28,1.18],
    201: ["Firefly Canon","#eaff72","rise",89,-.035,29,1.17],
    202: ["Semaphore Storm","#ff9556","cross",77,0.04,30,1.06],
    203: ["Copper Whirlpool","#72f2d6","leap",131,0.96,31,1.23],
    204: ["Breaker Line","#ff82b1","rush",24,-.03,32,1.08],
    205: ["Open the Floodgates","#96cfff","back",65,-.07,33,1.27],
    246: ["Firefly Chase","#eeff86","cross",61,-.09,34,1.18],
    247: ["Split Wake","#6feaff","rush",20,0.04,35,1.13],
    248: ["Three Sisters","#f3c65b","rise",94,-.03,36,1.25],
    249: ["Star Trail","#b7c2ff","leap",133,1.0,37,1.17],
    250: ["Pass the Flame","#ff9554","back",52,-.08,38,1.31]
}
const TITLE=0
const TONE=1
const FORM=2
const HEIGHT=3
const SPIN=4
const SEAL=5
const WINDUP=6

static func begin(m,e:Dictionary) -> void:
    var spec:Array=ARTS[e.profile]
    e.state="special"
    e.art_age=0.0
    e.art_phase=m.Trip.phase(e)
    e.art_span=spec[WINDUP]-.09*e.art_phase
    e.art_from=e.x
    e.art_mark=m.x
    e.face=1 if m.x>=e.x else -1
    e.art_to=e.x
    match spec[FORM]:
        "leap": e.art_to=m.x
        "rush": e.art_to=e.x+e.face*clampf(absf(m.x-e.x)+48,168,485)
        "cross": e.art_to=m.x+e.face*154
        "back": e.art_to=e.x-e.face*124
    e.art_to=clampf(e.art_to,52,908)
    m.emit_cue("warning",e.x,73)

static func step(m,e:Dictionary,dt:float) -> void:
    var spec:Array=ARTS[e.profile]
    var before:float=e.art_age
    e.art_age+=dt
    var u:float=minf(1,e.art_age/e.art_span)
    var travel:=smoothstep(.33,1,u) if spec[FORM]!="rush" else smoothstep(.52,.99,u)
    var last_x:float=e.x
    e.x=lerpf(e.art_from,e.art_to,travel)
    e.h=spec[HEIGHT]*sin(PI*travel)
    if spec[FORM]=="rush" and u>.52 and m.height<47 and m.x>=minf(last_x,e.x)-34 and m.x<=maxf(last_x,e.x)+34:
        m.damage(2,e.x)
    if before<e.art_span and e.art_age>=e.art_span:
        e.h=0
        e.face=1 if m.x>=e.x else -1
        release(m,e)
        m.emit_cue("slam",e.x,3)
    if e.art_age>=e.art_span+.48:
        e.state="recover"
        e.timer=.44-.07*e.art_phase
        e.art_in=1 if e.art_phase==2 else 2
        e.h=0

static func marks(m,positions:Array,style:String,delay:float,gap:float,radius:=43.0) -> void:
    for i in positions.size():
        m.trip.mark(positions[i],radius,delay+gap*i,style)

static func flanks(m,n:int,high:bool,gap:float,speed:float) -> void:
    for i in n:
        var side:=1 if i%2==0 else -1
        m.launch(8 if side==1 else 952,65 if high else 11,speed*side,0 if high else 1,.32+gap*i)

static func release(m,e:Dictionary) -> void:
    var p:int=e.art_phase
    var x:float=e.art_mark
    var dir:int=1 if x<480 else -1
    var t=m.trip
    if ARTS[e.profile][FORM]=="leap" and absf(e.x-m.x)<66 and m.height<53: m.damage(2,e.x)
    match e.profile:
        17:
            t.wave(m,e,2+p,205)
            t.mark(x,78,1.07,"toll")
        8:
            marks(m,[x,x+dir*111,x+dir*222,x+dir*333],"ridge",.51,.18,54)
            if p: t.wave(m,e,p,245)
        20:
            e.decoy=1.4
            t.volley(m,e,2+p,.16)
            t.mark(e.art_from,86,.74,"fox")
        18:
            marks(m,[x-142,x+142,x,x+dir*284],"briar",.6,.22,60)
            if p: t.volley(m,e,p,.15)
        9:
            t.wave(m,e,1,316)
            flanks(m,2+p,false,.31,247)
        21:
            for i in 3+p: m.launch(e.x,11,(180+i*42)*e.face,1,i*.31)
            t.mark(x,52,1.44,"drum")
        19:
            flanks(m,4+p,true,.26,281)
            t.mark(x,90,1.41,"tide")
        22:
            marks(m,[e.art_from,x,e.art_to,m.x],"bolt",.57,.2)
            t.volley(m,e,1+p,.13)
        23:
            marks(m,[160,480,800],"ice",.76,.19,93)
            flanks(m,2+p,false,.37,198)
        24:
            t.volley(m,e,4+p,.18)
            marks(m,[x-191,x+191,x],"sun",.78,.31,59)
        35:
            t.slow=.8+.2*p
            marks(m,[x+169,x-169,x],"chain",.73,.24,72)
            t.wave(m,e,1,175)
        36:
            for i in 6:
                if i!=(e.beat+2)%6: t.mark(80+160*i,69,1.16-.09*p,"ice")
            t.wave(m,e,1+p,153)
        37:
            t.dark=1.35
            flanks(m,3+p,true,.33,218)
            t.mark(x,77,1.1,"hush")
        38:
            for i in 4+p:
                t.mark(lerpf(e.art_from,e.art_to,float(i)/(3+p)),46,.51+i*.23,"gift")
            if p: t.summon(m,e,33)
        49:
            for i in 8:
                t.mark(60+120*i,47,.64+(i if dir>0 else 7-i)*(.17-.02*p),"lamp")
        50:
            t.wave(m,e,1+p,241)
            for j in range(m.shots.size()-2*(1+p),m.shots.size()): m.shots[j].bounce=1
        51:
            t.dark=1.55
            marks(m,[x-126,x+126,x],"coal",.75,.32,69)
            if p: t.summon(m,e,48)
        52:
            e.decoy=2.1
            for i in 3+p:
                m.launch(e.x,66,245*e.face,0,i*.3)
                m.launch(960-e.x,66,-245*e.face,0,.15+i*.3)
        63:
            for i in 6+p:
                var angle:float=i*TAU/(6+p)
                t.mark(480+398*cos(angle),47,.67+.18*i,"midnight")
        64:
            marks(m,[x,x+dir*273,x-dir*119,x+dir*136,x+dir*410],"sky",.51,.19,62)
            if p: t.volley(m,e,p,.18)
        65:
            e.decoy=1.9
            marks(m,[x+196,x-196,x],"foam",.75,.14,86)
            flanks(m,3+p,true,.24,207)
        127:
            e.ward=1
            marks(m,[74,886,236,724,398,562],"gate",.53,.14,65)
            if p: t.wave(m,e,p,190)
        128:
            marks(m,[x-136,x+136],"chair",.65,.22,76)
            t.summon(m,e,83)
            t.volley(m,e,2+p,.23)
        129:
            t.mark(960-x,56,3.2,"star")
            marks(m,[x,x+dir*163,x+dir*326],"atlas",.72,.21)
            flanks(m,1+p,false,.21,204)
        130:
            t.wave(m,e,2+p,187)
            for j in 4: t.mark(124+238*j,70,.75+absf(1.5-j)*.38,"forge")
        131:
            t.dark=1.73
            t.mark(480,203,1.18,"eclipse")
            flanks(m,3+p,true,.19,250)
        132:
            e.ward=1
            e.decoy=2.28
            marks(m,[e.x,960-e.x,x],"crown",.51,.29,79)
            flanks(m,2+p,false,.28,213)
        154:
            for i in 7: t.mark(480+(i%2*2-1)*((i+1)/2)*134,52,.52+.16*i,"ink")
            t.volley(m,e,2+p,.22)
        170:
            # Three descending peals. The safe space moves from edge to centre.
            for i in 3:
                var radius:float=373-145*i
                for side in[-1,1]: t.mark(480+radius*side,65,0.65+i*0.43,"roots")
            t.wave(m,e,1+p,231)
            if p==2: e.ward=1
        201:

            for j in 6+p:
                t.mark(80+160*((j*5+e.beat)%6),57,0.72+j*0.23,"lamp")
            t.volley(m,e,2+p,0.31)
        202:
            e.decoy=1.75
            marks(m,[e.art_from,x,e.art_to,960-x],"bolt",0.76,0.28,59)
            flanks(m,2+p,true,0.35,243)
        203:
            for j in 3+p:
                var r:=145+117*j
                for side in[-1,1]:
                    var px: float=x+r*side
                    if px>0 and px<960: t.mark(px,50,0.57+j*0.22,"tide")
            t.wave(m,e,2+p,184)
        204:

            for j in 3+p:
                t.mark(lerpf(e.art_to,e.art_from,float(j)/(2+p)),51,0.85+j*0.29,"foam")
            flanks(m,2+p,false,0.46,209)
        205:
            e.ward=1
            var gap:=clampi(int(x/120)+dir,0,7)
            for j in 8:
                if j!=gap: t.mark(60+j*120,53,1.25+0.11*absi(j-gap),"tide")
            flanks(m,3+p,true,0.38,226)
        246:

            for j in 4+p:
                t.mark(lerpf(e.art_to,e.art_from,float(j)/(3+p)),46,0.56+0.23*j,"lamp")
            t.volley(m,e,2,0.39)
        247:
            for j in 2+p:
                m.launch(e.x,11,(209+j*27)*e.face,1,0.44*j)
            t.mark(e.art_from,86,1.21,"foam")
            flanks(m,2,false,0.7,178)
        248:
            for root in[155,480,805]:
                t.mark(root,62,0.78,"bloom")
                t.mark(root+dir*91,48,1.27,"roots")
                if p: t.mark(root-dir*91,49,1.81,"bloom")
            if p==2: t.volley(m,e,2,0.34)
        249:
            var order:=[2,0,4,1,5,3]
            for j in 4+p:
                t.mark(80+order[j]*160,61,0.76+0.24*j,"sky")
            e.decoy=1.6
            if p: t.wave(m,e,1,218)
        250:
            e.ward=1
            for j in 5:
                var offset: float=dir*(j*174-348)
                t.mark(480+offset,59,0.74+0.24*j,"lamp")
            flanks(m,2+p,true,0.41,237)
            if p==2: t.wave(m,e,1,187)
