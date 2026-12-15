"""Original illustrations for the opening and the forest watch."""
import ctypes as C
import math, random
from PIL import Image

def setup(name, signatures):
    lib=C.CDLL(name)
    for fn, output, inputs in signatures:
        f=getattr(lib,fn); f.restype=output; f.argtypes=inputs
    return lib
ptr=C.c_void_p; fl=C.c_double; ui=C.c_int
svg=setup('librsvg-2.so.2',[('rsvg_handle_new_from_data',ptr,[C.c_char_p,C.c_size_t,ptr]),('rsvg_handle_render_cairo',ui,[ptr,ptr])])
ca=setup('libcairo.so.2',[('cairo_image_surface_create',ptr,[ui,ui,ui]),('cairo_create',ptr,[ptr]),('cairo_scale',None,[ptr,fl,fl]),('cairo_surface_flush',None,[ptr]),('cairo_image_surface_get_data',ptr,[ptr]),('cairo_destroy',None,[ptr]),('cairo_surface_destroy',None,[ptr])])
obj=setup('libgobject-2.0.so.0',[('g_object_unref',None,[ptr])])
def raster(body, w, h, scale=1):
    data=f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{body}</svg>'.encode()
    rw,rh=round(w*scale),round(h*scale)
    surf=ca.cairo_image_surface_create(0,rw,rh); cr=ca.cairo_create(surf)
    handle=svg.rsvg_handle_new_from_data(data,len(data),None)
    ca.cairo_scale(cr,rw/w,rh/h); svg.rsvg_handle_render_cairo(handle,cr);ca.cairo_surface_flush(surf)
    raw=C.string_at(ca.cairo_image_surface_get_data(surf),rw*rh*4)
    im=Image.frombytes('RGBa',(rw,rh),raw,'raw','BGRa').convert('RGBA')
    obj.g_object_unref(handle);ca.cairo_destroy(cr);ca.cairo_surface_destroy(surf)
    return im
def path(d,fill,stroke='none',sw=1):
    return f'<path d="{d}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}" stroke-linecap="round" stroke-linejoin="round"/>'
def circle(x,y,r,c):
    return f'<circle cx="{x:.2f}" cy="{y:.2f}" r="{r:.2f}" fill="{c}"/>'
def ellipse(x,y,a,b,c):
    return f'<ellipse cx="{x:.2f}" cy="{y:.2f}" rx="{a}" ry="{b}" fill="{c}"/>'
def group(body,tr):
    return f'<g transform="{tr}">{body}</g>'
def grad(name,colors,x2=1,y2=1):
    stops=''.join(f'<stop offset="{n}" stop-color="{c}"/>' for n,c in colors)
    return f'<linearGradient id="{name}" x1="0" y1="0" x2="{x2}" y2="{y2}" gradientUnits="objectBoundingBox">{stops}</linearGradient>'
def forest():
    rng=random.Random(80415); W,H=1280,720
    defs=grad('sky',[(0,'#142432'),(.48,'#46656a'),(.83,'#c3a874'),(1,'#ebc386')],0,1)
    defs+=grad('land',[(0,'#45645a'),(1,'#192f32')],0,1)
    defs+='<radialGradient id="halo"><stop offset="0" stop-color="#f1d3a0" stop-opacity=".42"/><stop offset="1" stop-color="#eee2ad" stop-opacity="0"/></radialGradient>'
    s=[f'<defs>{defs}</defs>',path('M0 0H1280V720H0Z','url(#sky)')]
    for i in range(76):
        x,y=rng.uniform(82,1240),rng.uniform(19,310)
        s.append(circle(x,y,rng.uniform(.6,1.25),rng.choice(['#9aaea3','#9bb3b2','#b0bca8'])))
    s.extend([circle(918,204,235,'url(#halo)'),circle(918,204,94,'#ded2a2'),circle(918,204,88,'#e9dfb4')])
    # Broken woodcut lines contour the paper moon.
    for i in range(29):
        y=120+i*5.7;half=(max(0,88**2-(y-204)**2))**.5
        if half<7:continue
        x=918-half+2
        s.append(path(f'M{x} {y} q{half*.29} 1 {half*rng.uniform(.24,.72)} -1','none','#c9bf96',.8))
    for x,y in [(862,264),(936,154),(964,173),(892,137)]:
        s.append(path(f'M{x} {y} q8 -2 15 -1 m5 4 7 -1','none','#c9bf96',1))
    # Distant atmospheric ridges.
    s+= [path('M0 350 Q150 280 285 333 T554 313 Q700 241 823 293 T1070 278 Q1198 242 1280 294V720H0Z','#657d77'),
         path('M0 377 Q144 281 284 356 T561 345 Q644 314 744 334 Q843 356 1003 291 Q1113 260 1280 335V720H0Z','#516f69')]
    def pine(x,y,h,w,c,detail=False):
        pts=[(x,y-h)];ls=[];rs=[]
        for k in range(1,10):
            f=k/10; half=w*f*(.78+rng.random()*.22)
            yy=y-h+h*f
            ls.extend([(x-half*.62,yy-h*.034),(x-half,yy+h*.04),(x-half*.49,yy+h*.014)])
            rs.extend([(x+half*.64,yy-h*.031),(x+half,yy+h*.039),(x+half*.50,yy+h*.012)])
        pts+=ls+[(x-w*.12,y-h*.02),(x-w*.08,y+h*.065),(x+w*.09,y+h*.065),(x+w*.14,y-h*.02)]+rs[::-1]
        z=path('M'+' L'.join(f'{a:.1f} {b:.1f}' for a,b in pts)+'Z',c)
        if detail:
            z+=path(f'M{x+1} {y-h*.72} l-1 {h*.68} M{x} {y-h*.4} l{-w*.36} {h*.06} M{x} {y-h*.55} l{w*.22} {h*.04}','none','#4b6b60',1.4)
        return z
    for layer,(step,hlo,hhi,base,col) in enumerate([(23,30,92,337,'#5b7770'),(32,65,141,389,'#45665f'),(50,91,208,453,'#304f4b')]):
        for x in range(-55,1360,step):
            xx=x+rng.randint(-10,10); yy=base+17*math.sin(x/95+.2*layer)+17*math.sin(x/231)
            h=rng.randint(hlo,hhi)
            s.append(pine(xx,yy,h,h*rng.uniform(.15,.25),col))
        s.append(path(f'M0 {base} q220 28 407 4 t470 0 t403 2 V720H0Z',col))
    s.append(path('M0 500 Q194 416 408 491 Q568 528 679 489 Q865 413 1005 448 Q1142 478 1280 421V720H0Z','#688473'))
    s.append(path('M0 482 Q177 463 339 504 Q510 554 697 515 Q904 457 1047 472 Q1208 488 1280 448V720H0Z','url(#land)'))
    # Luminous glade and track, with marks that follow the ground.
    s+= [path('M431 720 Q507 637 681 578 Q834 527 969 505 Q1040 494 1111 478 Q1028 505 974 518 Q790 564 741 594 Q641 654 650 720Z','#547664'),
         path('M462 720 Q570 622 738 572 Q861 535 976 516 Q817 554 742 581 Q615 629 566 720Z','#70907a')]
    for _ in range(410):
        x=rng.randrange(1280);y=rng.randrange(504,720);ln=rng.uniform(3,16)
        col=rng.choice(['#4c6d5b','#537461','#376052','#66826b'])
        s.append(path(f'M{x} {y} q{ln*.5:.1f} -2 {ln:.1f} -2','none',col,rng.uniform(.7,1.4)))
    for x,y,h,w in [(75,506,502,93),(179,451,256,63),(-31,563,443,124),(1242,526,431,82),(1164,430,232,42),(1328,548,506,130)]:
        s.append(pine(x,y,h,w,'#223e3d',True))
    # Crooked foreground trunks and etched bark.
    s.append(path('M0 0H105Q101 77 78 149L58 247 Q82 222 131 188L190 169L144 195L116 215L53 278Q34 367 42 468Q36 518 72 560L0 588Z','#192f32'))
    s.append(path('M1280 0H1212Q1214 91 1239 173L1194 133L1136 102L1182 139L1247 206Q1273 354 1248 435L1210 502L1280 495Z','#213837'))
    for n in range(31):
        y=rng.randrange(3,495);x=rng.uniform(3,max(9,72-y*.12))
        s.append(path(f'M{x} {y} q-3 9 -6 19','none','#38514a',1.1))
    # Bottom ferns have individually curved paired fronds.
    def fern(x,y,size,angle,col):
        a=math.radians(angle);vx,vy=math.sin(a),-math.cos(a);dx,dy=-vy,vx
        z=path(f'M{x} {y} q{vx*size*.45} {vy*size*.44} {vx*size} {vy*size}','none',col,2)
        for j in range(1,10):
            f=j/11;px=x+vx*size*f;py=y+vy*size*f;span=math.sin(f*math.pi)*size*.16
            for side in (-1,1):
                ex=px+side*span*dx+vx*size*.12;ey=py+side*span*dy+vy*size*.12
                z+=path(f'M{px:.1f} {py:.1f} Q{px+side*span*dx:.1f} {py+side*span*dy:.1f} {ex:.1f} {ey:.1f} Q{px+vx*8:.1f} {py+vy*8:.1f} {px:.1f} {py:.1f}',col)
        return z
    s.append(path('M0 641Q69 592 156 624T303 667Q470 656 547 720H0Z M933 720Q1077 638 1156 638Q1233 623 1280 589V720Z','#1b3533'))
    for x in [18,72,123,210,307,1138,1199,1248,1290]:
        for ang in [-60,-22,20,55]:
            s.append(fern(x,680+rng.randint(-25,34),rng.randint(45,105),ang+rng.randint(-8,8),rng.choice(['#38594b','#2c493f','#4c6b53'])))
    return raster(''.join(s),W,H)

ink='#070c15'; deep='#121824'; mid='#253144'; light='#8597ac'; gold='#e6bf73'; ochre='#a77540'
def knight(t,talk=0,question=0,extend=0,turn=0,combat=False,stride=0):
    """Blackened plate, split crimson mantle and a hinged, peaked visor. The hilt moves along the sheath axis until clear."""
    s=[]
    def P(d,f,st=ink,w=3):return path(d,f,st,w)
    def riv(x,y,r=3):
        return circle(x,y,r+1,ink)+circle(x,y,r,gold)+circle(x-.7,y-.8,.8,'#f8df98')
    swing=math.sin(t*2.5); lean=math.sin(t*1.7)*.9
    s.append('<defs>'+grad('plate',[(0,'#92abc0'),(.28,'#344355'),(.53,'#141d2a'),(.77,'#090f19'),(1,'#29374b')])+grad('edge',[(0,'#d0b16d'),(.45,'#f4d891'),(1,'#9b733f')])+grad('cloak',[(0,'#a02537'),(.48,'#641c32'),(1,'#320e24')])+'</defs>')
    # Boots, greaves, flared knee cops and articulated thighs.
    legs=''
    for tx,dy,back in [(43,7,True),(-25,1,False)]:
        bone=P('M261 298 Q275 293 290 300 L290 353 277 366 253 352Z',deep)
        bone+=P('M252 316Q266 322 285 316L283 342Q269 350 253 342Z',mid)
        bone+=P('M248 348Q265 337 287 345L291 357 275 372 249 366 241 359Z','#384456' if not back else mid)
        bone+=P('M252 368Q265 373 281 366L277 407 266 425 247 420Z','url(#plate)')
        bone+=path('M260 373L251 414M274 373L270 396','none',light,2)
        bone+=P('M248 411L271 414 281 429 279 439 229 439 215 433 233 426Z',deep)
        bone+=P('M240 423L258 428 259 436 219 436 211 431 230 427Z','#384654',ink,2)
        bone+=path('M233 426l8 8m3-11l11 11','none',deep,2)
        bone+=riv(278,354,2)
        angle=stride*(26 if back else -26)
        legs+=group(bone,f'translate({tx} {dy}) rotate({angle} 270 306)')
    s.append(legs)
    body=''
    # Crimson split mantle, segmented collar and brigandine.
    body+=P(f'M279 181Q310 169 335 196Q345 242 363 296Q374 {322+swing*3:.1f} 387 352Q366 340 343 348L324 337L298 350L293 278Z','url(#cloak)')
    body+=path('M323 205Q328 264 345 318M332 230Q347 291 361 322','none','#cd4652',2)
    body+=P('M259 181L299 184L320 227 310 268 319 319 285 341 249 327 218 316 231 269 224 216Z','#192334')
    # Overlapping coat scales.
    for y in (275,284,293,302,311):
        for x in range(234+(y%2)*3,301,8):
            body+=path(f'M{x} {y}q2.5 4 5 0','none','#677381',1.6)
    body+=P('M234 205Q246 185 268 184L298 189 319 213 309 257 287 281 249 267 234 238Z','url(#plate)')
    body+=P('M239 211L269 197 296 205 303 217 269 208 247 223Z',light,'none')
    body+=path('M261 218Q249 244 257 255L285 267M287 213L278 244L287 261','none','#708397',2)
    body+=P('M237 259Q267 280 308 260L307 270Q272 288 235 269Z','#4c5e76',ink,2.5)
    body+=P('M235 272Q269 290 310 271L311 284Q268 302 232 285Z','#735441')
    body+=P('M263 281L278 283 278 294 261 293Z','url(#edge)',ink,2)
    body+=P('M230 290L258 302 253 331 226 326 218 315Z','#2c394a')
    body+=P('M288 298L313 287 326 313 306 331 286 330Z',mid)
    body+=path('M230 302l22 6m-24 4l22 5m44-6l20-10m-18 17l20-10','none',deep,2)
    body+=P('M252 222L262 227 269 217 277 227 288 221 283 244 270 254 256 244Z','#111927','#d5a158',2.3)
    body+=path('M261 230H265V234H269V230H273V234H277V230H280V239H277L279 244H263L265 239H261Z',gold)
    body+=P('M305 200L334 184 344 202 353 215 349 220 320 221Z','url(#plate)')
    # Rear arm rests on the hip.
    body+=P('M310 205Q329 198 339 220L348 251 337 275 317 270 325 247 310 232Z',deep)
    body+=P('M311 200Q337 192 347 213L345 226 318 231 306 220Z','url(#plate)')
    body+=path('M313 214Q330 218 344 207','none',light,2)
    body+=P('M332 246L349 250 342 275 324 285 317 275Z',mid)
    body+=P('M328 275L339 279 331 294 315 295 311 289 318 279Z',deep)
    body+=path('M319 284l12 3m-13 3l10 2','none',light,1.8)
    body+=riv(337,217,2)
    # Gorget, separate tilting helmet and an ornate, slightly droopy plume.
    body+=P('M238 187Q267 178 294 183L310 199 276 210 242 202 229 196Z','#2f3a4f')
    body+=path('M239 193Q270 204 298 191','none',light,2)
    head=''
    plume=P('M279 104Q279 78 299 59Q313 45 330 44Q313 54 313 65Q342 42 356 54Q370 63 379 59Q361 82 336 74Q354 85 369 80Q351 93 327 80Q309 74 298 83L286 105Z','#98233c')
    plume+=path('M286 95Q310 57 341 60Q355 64 363 64 M308 72L321 65','none','#fe7760',2.7)
    head+=group(plume,f'rotate({swing*2.1+question*3:.2f} 282 102)')
    head+=P('M272 108L271 99 282 92 292 100 289 110Z','url(#edge)')
    head+=P('M216 145Q218 115 242 104Q265 92 282 104Q304 114 308 138L303 166 288 182 257 188 235 177 224 158Z','url(#plate)')
    head+=path('M229 134Q238 110 261 106L272 105 M277 111Q294 119 298 136','none','#a7c8df',2.8)
    head+=P('M221 144L245 132 298 135 305 147 294 159 256 156 217 157 205 150Z','#36485a')
    head+=P('M205 151L242 143 291 145 287 153 249 154 215 159Z',ink,ink,2)
    head+=path('M230 151l17 -3 23 1','none','#ffac34',2.8)
    visor=P('M206 157L245 154 290 154 287 169 271 186 244 195 227 183Z','url(#plate)')
    visor+=path('M214 159L242 160 247 184','none','#b5ccde',2.2)
    for x in (252,259,266,273,280):
        visor+=path(f'M{x} 161l-2 7','none',deep,2.2)
    visor+=riv(291,149,3.1)
    head+=group(visor,f'rotate({-talk*2.6:.2f} 291 151)')
    head+=path('M242 133Q252 109 280 99L285 103Q256 115 250 135Z','#526479','#0c111a',1.4)
    head+=path('M212 152L244 146 274 148 244 151Z','#ffca65')
    body+=group(head,f'rotate({lean-question*8.5+talk*1.2:.2f} 271 187)')
    # Burgundy scabbard: mouth at (238,308), aligned with extraction.
    sx,sy=236,310
    sheath=P('M0 -5L98 -5 105 0 97 5 0 5Z','#653f33')
    sheath+=P('M0 -7H8V7H0Z','url(#edge)',ink,1.7)
    sheath+=P('M86 -5H98L105 0 97 5H87Z','url(#edge)',ink,1.5)
    sheath+=path('M13 -1H84','none','#bc875a',1.5)
    body+=group(sheath,f'translate({sx} {sy}) rotate(50)')
    a=math.radians(50)
    hx=sx-math.cos(a)*(8+102*extend);hy=sy-math.sin(a)*(8+102*extend)
    hx+=turn*24;hy+=turn*6
    angle=50+193*turn
    rot=math.radians(angle); wx=hx-12*math.cos(rot);wy=hy-12*math.sin(rot)
    if combat:
        wx,wy=164,245
    ex=195-8*extend+turn*3;ey=254-18*extend+turn*5
    body+=P(f'M227 208 Q210 208 {ex-7:.1f} {ey-5:.1f} L{ex+3:.1f} {ey+10:.1f} Q231 244 244 219Z',deep)
    body+=P(f'M{ex-5:.1f} {ey-8:.1f} L{ex+6:.1f} {ey-9:.1f} L{wx+7:.1f} {wy-5:.1f} L{wx+5:.1f} {wy+6:.1f} L{ex-6:.1f} {ey+10:.1f}Z','url(#plate)')
    body+=P(f'M{ex-12:.1f} {ey-5:.1f} q6 -9 15 -4l8 10 -11 10 -12 -4Z',mid,ink,2)
    body+=riv(ex,ey,2)
    body+=P('M216 198Q231 187 247 197L253 211 249 226 228 233 208 223 207 211Z','url(#plate)')
    body+=path('M212 215Q227 220 248 212M213 221Q230 228 247 220','none',light,2.2)
    body+=riv(218,215,2)
    visible=min(98,8+102*extend)
    sword=''
    if visible>9:
        if visible>=97:
            sword+=P('M0 -5L83 -4 98 0 83 4 0 5Z','#cbdacb',ink,2.2)
            sword+=path('M2 0L94 0 81 3 2 4Z','#7e9c98')
        else:
            sword+=P(f'M0 -4L{visible:.2f} -4v8L0 5Z','#bccdc3',ink,1.8)
    sword+=P('M-4 -15Q1 -12 3 -7L3 7 0 15 -4 15 -2 6 -2 -6 -7 -13Z','url(#edge)',ink,2)
    sword+=P('M-26 -3L-3 -3 -3 3 -26 3Z','#7c4f3d',ink,1.5)
    sword+=P('M-31 0l4 -5 6 2 0 6 -5 2Z','url(#edge)',ink,2)
    if not combat: body+=group(sword,f'translate({hx:.2f} {hy:.2f}) rotate({angle:.2f})')
    glove=P('M-9 -6L-2 -10 7 -6 10 1 5 8 -5 8 -11 3Z','#4a5a6b',ink,2.4)
    glove+=path('M-5 -3L4 0 M-6 1L4 4 M-5 5L1 7','none',deep,1.7)
    body+=group(glove,f'translate({wx:.2f} {wy:.2f}) rotate({angle-20:.2f})')
    s.append(group(body,f'translate(0 {math.sin(t*2)*1.0+talk*.7:.2f})'))
    return ''.join(s)

def scout(kind, phase, step=0, action=0):
    """Adult expedition crew in trail uniforms, looking left. Pivot at boot level, x=100 and y=231."""
    scarf=['#d54e36','#3f9ec5','#ffc151','#a078dd'][kind]
    coat=['#d9af6e','#81955c','#c99852','#537663'][kind]
    skin=['#d99965','#98583e','#f0b980','#bf7e51'][kind]
    def P(d,c,sw=2.4):return path(d,c,ink,sw)
    def line(d,c=ink,w=2):return path(d,'none',c,w)
    def dot(x,y,r,c):return circle(x,y,r+1,ink)+circle(x,y,r,c)
    s=''
    for side in [1,-1]:
        leg=P('M91 146L112 146 109 196 104 218 88 216Z',skin)
        leg+=P('M89 189L110 187 108 217 88 218Z','#dfd0a0')
        leg+=line('M91 194H108',scarf,4)
        leg+=P('M88 211L108 210 111 228 72 228Q68 219 88 211Z','#604033')
        leg+=line('M75 225L109 225 M85 215L92 219 M90 213L97 217','#dfb778',1.7)
        s+=group(leg,f'translate({side*16} 0) rotate({side*step*27} 98 148)')
    s+=P('M72 138H126L134 174 101 175 96 163 90 175 60 172Z','#384737')
    if kind==1:
        s+=P('M113 71Q160 59 164 90V142L126 147Z','#6f4937')
        s+=P('M130 108L166 103 168 131 131 137Z','#957451')
        s+=P('M115 62H157Q174 68 164 83H121Z','#7f9a7c')
        s+=dot(157,73,8,'#456b5a')+dot(157,73,3,'#87a986')
    if kind==2:
        s+=line('M138 140L131 12','#754934',5)+P('M131 16L185 29 134 45Z',scarf)
    body=P('M83 74L116 74Q136 76 138 102L132 144 64 144 67 92Z',coat)
    body+=P('M65 131L132 131 134 142 62 143Z','#644532')+P('M85 132H101V142H85Z',gold,1.5)
    body+=P('M70 104H88V122H70Z','#9d7342',1.3)+line('M70 104L79 111 88 104',ink,1.2)
    body+=P('M117 75L128 82 88 132 74 130Z','#634c35',1.6)
    for i,c in enumerate([gold,'#d96747','#89bbb2']):body+=dot(109-i*8,96+i*10,3.1,c)
    body+=P('M68 79L84 88 119 72 109 88 90 96 95 113 84 107 74 115 80 96Z',scarf)
    body+=dot(85,94,4,gold)
    body+=P('M121 82Q139 80 145 104L126 113 115 98Z',coat)+line('M126 108L141 101',scarf,4)
    body+=P('M127 111L144 105 151 130 135 150 122 140 136 126Z',skin)+P('M128 132L143 141 137 148 123 139Z','#634734')
    head=P('M68 39Q74 23 109 32L122 58 110 75 90 81 71 73 69 65 60 62 67 54Z',skin)
    head+=P('M67 40Q102 14 121 40L122 68 110 74 106 57 98 60 95 45Z','#402b24')
    head+=circle(105,57,6,skin)+line('M70 47L80 49M86 49L96 47',ink,3)
    head+=circle(75,54,2.9,ink)+circle(90,54,3.2,ink)+line('M76 68L87 67',ink,1.8)
    if kind in (0,3):
        head+=P('M61 39L72 15 91 9 114 17 125 40Z','#887043' if kind==0 else '#574235')
        head+=P('M62 31L120 29 124 39 60 40Z',scarf)
        head+=P('M39 43Q59 33 92 35Q135 30 148 41Q126 48 92 44Q66 49 39 43Z','#a68a55')
        head+=dot(88,32,4,gold)
        if kind==3:
            head+=P('M80 63Q71 58 65 68L75 70 81 67Q86 74 102 68Q92 59 80 63Z','#442d21',1.4)
            head+=P('M119 28Q121 5 143 4L132 20Z','#e4d6ad',1.3)
    elif kind==1:
        head+=P('M62 37Q65 15 89 11Q121 9 126 40Z','#23566a')+P('M61 32Q94 27 126 34L126 46 61 44Z',scarf)
        head+=dot(95,11,7,scarf)+P('M67 66L81 72 102 67 104 57 112 62 106 78 83 86 68 77Z','#493026',1.3)
    else:
        head+=P('M60 39Q65 13 96 15Q123 16 126 41Z',scarf)+P('M40 44Q57 33 95 37L101 44Z','#976346')
        head+=line('M90 17Q75 24 76 35','#916139',1.7)
    # Broad shoulders, weathered faces and four different beard shapes for the adult patrol.
    hair=['#77422c','#412627','#8e5634','#79716a'][kind]
    jaw=['M64 62L72 65 82 64 94 68 102 58 107 62 102 79 87 87 73 83 65 74Z',
         'M64 61L79 66 91 62 102 64 103 56 111 59 107 79 93 93 77 89 67 78Z',
         'M66 63L76 65 87 64 99 68 105 58 107 69 101 78 86 84 70 78Z',
         'M65 65L78 62 96 66 103 58 109 63 104 78 98 91 89 87 85 94 72 84Z'][kind]
    head+=P(jaw,hair,1.6)
    head+=P('M82 61Q76 58 72 62L61 67Q70 71 81 66Q93 72 100 65L93 64Q89 59 82 61Z',hair,1.2)
    head+=line('M77 69L88 69 M71 49L79 51 M88 51L97 47',ink,2)
    head+=line('M71 72L75 78 M96 72L92 79 M84 74L83 80','#c08c64' if kind!=3 else '#ded2bd',1.35)
    head+=line('M92 56L96 58 M94 55L99 54 M72 57L70 59','#815334',1.1)
    body+=group(head,f'rotate({math.sin(phase)*4-action*9} 95 75) translate(9 7) scale(.90)')
    arm=P('M67 87L77 105 54 132 34 123 36 111 51 113Z',skin)
    arm+=P('M85 88L67 76Q56 77 51 97L67 108Z',coat)+line('M54 94L69 104',scarf,4)
    if kind in (0,3):
        arm+=line('M40 205L37 32',ink,7)+line('M40 205L37 32','#ae7943',3.8)+dot(37,31,5,gold)
        if kind==3:arm+=P('M35 37L-15 45 -4 60 -16 79 36 69Z',scarf)+path('M11 47L21 56 11 66 1 56Z','#ffe4a0')
    elif kind==1:
        arm+=line('M39 100L33 154',ink,9)+dot(32,161,21,'#889ca2')+dot(32,161,16,'#3a474b')
    else:
        arm+=line('M22 140L36 117 52 140','#c48c49',4)+P('M17 140H53L49 174H21Z','#ffad3c')
        arm+=P('M15 140L23 133H48L57 141Z','#544032')+path('M26 166L36 145 44 166Z','#fff3aa')
        arm+=line('M19 173H51','#573d2e',6)
    arm+=P('M28 111L39 107 47 115 44 127 31 126 25 121Z',skin)
    body+=group(arm,f'rotate({action*38+math.sin(phase)*3} 67 90)')
    return s+group(body,f'translate(0 {math.sin(phase)*1.8-abs(step)*3}) rotate({action* -7} 95 140)')
