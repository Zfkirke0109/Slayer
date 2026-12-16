"""Original 64px cut-paper rigs. Each actor has 20 cells plus a breakaway layer strip."""
from catalog import actors,ART
from PIL import Image,ImageDraw,ImageColor
from math import sin,cos,pi,tau
I='#0d1625'; W='#ffedcc'; G='#ffbd51'; M='#89f3ec'
def tint(c,f): return tuple(max(0,min(255,int(v*f))) for v in ImageColor.getrgb(c))
def sprite(n,t):
    a=actors[n]; k=a['motif']; mat=a['material']
    human=mat in ['adult','scout','puzzle']
    ghost=mat=='spirit'
    big=a['kind']==3
    parts=[Image.new('RGBA',(64,64)) for _ in range(8)]
    def layer(i):
        nonlocal d
        d=ImageDraw.Draw(parts[i])
    d=None
    def r(x,y,b,h,c,o=I):d.rectangle((x,y,b,h),c,o)
    def e(x,y,w,h,c,o=I):d.ellipse((x-w,y-h,x+w,y+h),c,o)
    def l(c,w,*pts):d.line(pts,c,w)
    def poly(c,*p):d.polygon(p,c,I)
    def star(x,y,s,c):
        poly(c,*[(x+round(s*cos(j*pi/4)*(1 if j%2==0 else .4)),y+round(s*sin(j*pi/4)*(1 if j%2==0 else .4))) for j in range(8)])
    def dial(x,y,s):
        e(x,y,s,s,G);e(x,y,s-2,s-2,I);l(W,1,(x,y-s+3),(x,y),(x+s-3,y+1))
        l(A,1,(x,y),(x+int((s-2)*cos(t*.7)),y+int((s-2)*sin(t*.7))))
    def wing(x,y,f):
        for j in range(4):
            q=int(sin(t*pi/4)*4)+j*5
            poly(W if j%2==0 else A,(x,y+2*j),(x+f*(19-2*j),y-14+q),(x+f*(13-2*j),y-4+q),(x,y+5+2*j))
    def gem(x,y,s):
        poly(C,(x,y-s),(x+s,y),(x,y+s),(x-s,y))
        l(A,2,(x-s+2,y),(x,y-s+2),(x+s-1,y));l(W,1,(x,y-2),(x,y+2))
    palette=['378b62 c02e44 b99150 b76531 992f52 539848 488ac6 db4845 994133 75393b 932c38 5788af 374574 cf3140',
    '467bce 295ab8 3e91be 2250a5 345cb6 35478d 438398 3a71ad 273d77 60bdc1 376ba8 1c4890 3f5477 2456be',
    '434060 894fa4 49526d 365681 9ebfca 37705d 614545 699ac2 464764 696199 2d3651 bf5434 632e56 f8eacd']
    if n<42: C='#'+palette[n//14].split()[n%14]
    else: C='#'+('be753b c14c45 6d8395 408aae 855232 765fbb 49737b 973c42 66828a 8497af bdd5dc 935434 73b6c6 8d48a1 b64b2d c84055 b56c41 446894 bbaab1 c38735 5b4b9b 418576 9e4633 978db6 b07e3b 417375 ca9e6b 667694 bb3551 3c4581 a36d3f c66d3b 85533c 576079 9a3752 9e4934 b04d36 637784 4b98aa 80403b 929bd7 7e52ad 304899 94864c 4e9dbd 989fd4 45428c 82668e 946649 5156be dda93f 588689 8093b1 348762 279e94 8e4280 76304c b0883a 53567c 903750 a77347 a33c42 4767bf b44e38 665094 624684 286cb0 334e9d 186ea6 32819f 9b7851 7a944c a68044 92744a 864343 387361 356481 587c96 ac4737 536ba1 4b837d 5642a2 297253 294c92 9b5425 257c87 835099 832a4b').split()[n-42]
    A=[G,M,'#ff8361','#8af584','#f9e5a5','#9ad3ff'][n%6]
    if n in [0,1,2,5,108,109]: A='#ff5640' if n<10 else G
    if 14<=n<=27 or big:A=G
    if n==41 and t>=16:C='#9974d3';A='#df9fff'
    if n==41 and t<16:A=G
    B=tint(C,.55); H=tint(C,1.37)
    skin=['#da8654','#a45b3f','#e9a36b','#884630','#f7be87'][n%5]
    stride=sin(t*pi/4) if t<8 else 0
    swing=[0]*8+[-1,-2,-3,-5,-6,-4,8,3,0,0,0,0]
    bob=round(abs(stride)*2) if t<8 else (1 if t in [9,10,11,15,17,18] else 0)
    x=30+swing[t]//3
    y=33+bob+(round(sin(t*.8)*3)-3 if ghost else 0)
    if k in ['spider','hound','beetle','shell','wheel','meteor','bear']:y+=6
    w=8+(n%3)+(2 if big else 0)
    # Feet, gait and rear silhouette
    for j,f in enumerate([-1,1]):
        layer(5+j)
        u=x+f*5+int(stride*7*f)
        v=59-max(0,round(4*cos(t*pi/4)*f)) if t<8 else 59
        if ghost or k in ['angel','dial','lamps','bird','drone','coins','orrery','dreidel','top','tome','moth','chandelier']:
            if k!='angel':star(x+f*(9+int(stride*3)),y+13+j*3,3,A)
            continue
        if k in ['spider','beetle','hound','shell']:
            for off in [-7,7]:
                l(I,5,(x+off,y+4),(u+off+f*4,y+9),(u+off+f*6,v))
                l(H,2,(x+off,y+4),(u+off+f*4,y+9),(u+off+f*6,v-1))
        elif k not in ['wheel','meteor']:
            l(I,8,(x+f*4,y+9),(u,v-3));l(B if not human else '#506352',6,(x+f*4,y+9),(u,v-3))
            r(u-3,v-6,u+5,v,'#593935');l(G if j else C,1,(u-2,v-5),(u+2,v-5))
    layer(3)
    if human:
        r(x-w-5,y-8,x-4,y+9,'#744839');r(x-w-6,y-10,x-6,y-5,'#b57847')
        r(x-w-4,y-2,x-w,y+5,G)
    if k in ['angel','wings','moth','bird','gargoyle','crest','plume','comet']:
        for f in [-1,1]:wing(x+6*f,y-4,f)
    if big or k in ['cape','phantom','cloth','banner','curtain','atlas','stars','frost','marshal','regent']:
        poly(B,(x-5,y-13),(x+7,y+8),(x-19,y+17),(x-14,y+9),(x-24,y+10+int(stride*4)))
        l(A,1,(x-20,y+9),(x-9,y))
    layer(2)
    if k in ['top','dreidel','king']:
        x=31;y=32+round(sin(t*.8)*2)
        poly(C,(x-17,y+6),(x+17,y+6),(x,y+24))
        r(x-18,y-15,x+18,y+8,G);r(x-16,y-13,x+16,y+6,C)
        r(x-3,y-24,x+3,y-15,G)
        if k=='king':
            poly(G,(x-14,y-16),(x-18,y-27),(x-7,y-21),(x,y-30),(x+7,y-21),(x+18,y-27),(x+14,y-16))
        if k=='top':
            d.ellipse((x-26,y-4,x+26,y+13),outline=M,width=2)
            for f in [-1,1]:wing(x+13*f,y-4,f)
        face=t//4%4
        s=[10,8,5,8][t%4]
        r(x-s,y-12,x+s,y+5,B,G)
        if k=='dreidel' and face in [0,2]:
            e(x,y-5,4,5,'#d4953b',G)
            poly(W if face==0 else G,(x-4,y-4),(x,y-2),(x+4,y-5),(x+3,y+1),(x,y+4),(x-3,y+1))
            l(G,2,(x-4,y-8),(x+4,y-8))
            if face==2:l(W,1,(x-5,y-5),(x-5,y-10),(x,y-12),(x+5,y-10),(x+5,y-5))
            l(I,1,(x-2,y-5),(x-1,y-5));l(I,1,(x+1,y-5),(x+2,y-5))
        else:star(x,y-4,7,G)
        e(x,y+12,4,4,M,I)
        return parts
    if k in ['shell','boiler','meteor','wheel','orrery','dial','prism','chandelier','coins','eclipse','sunmoon','moth','drone','beetle','cloud','coal','wisp','ink']:
        e(x,y,14,14,C);e(x,y,10,10,B,H)
        if k in ['wheel','dial','boiler','eclipse','sunmoon']:dial(x,y,12)
        if k in ['orrery','chandelier','coins','dial','sunmoon','moth','drone']:
            d.ellipse((x-21,y-7,x+21,y+7),outline=G)
            for j in range(6):
                a0=t*.32+j*1.047
                e(x+int(20*cos(a0)),y+int(8*sin(a0)),3,3,A if j%2 else G)
        if k in ['cloud','ink','wisp','coal']:
            for j in range(5):e(x-12+6*j,y-int(sin(j+t)*4)-8,7,8,C,C)
        if k=='prism':gem(x,y,14)
        if k=='meteor':
            for j in range(3):e(x-7+j*6,y+5-j*4,3,3,B,H)
    elif k in ['tome','shelves','book','chart','scroll','cabinet','safe','bridge','table','gate','castellan','anvil','furnace','throne','index','shield','obsidian','log']:
        r(x-14,y-14,x+14,y+11,B);r(x-12,y-12,x+12,y+9,C)
        if k in ['shelves','tome','book','chart','scroll','index']:
            for f in [-1,1]:
                poly(W,(x,y-10),(x+f*15,y-14),(x+f*15,y+6),(x,y+10))
                for j in range(4):l('#a77146',1,(x+f*3,y-6+3*j),(x+f*11,y-8+3*j))
        elif k=='safe':dial(x,y+1,9)
        elif k=='anvil':poly(H,(x-20,y-12),(x+21,y-12),(x+9,y),(x-8,y))
        else:
            for j in range(-10,11,5):l(I,2,(x+j,y-11),(x+j,y+7))
            for j in [-10,8]:l(G,2,(x-14,y+j),(x+14,y+j))
            if k in ['furnace','log']:star(x,y,9,'#ff7133')
    else:
        r(x-w,y-10,x+w,y+11,B)
        r(x-w+1,y-9,x+w-2,y+7,C,None)
        l(H,2,(x-w+2,y-8),(x+5,y-8))
        l('#ecc987' if human else A,3,(x+6,y-9),(x-6,y+7))
        for j in range(3):e(x-3+3*j,y+3-4*j,1,1,[G,M,'#e43d35'][j],None)
        poly(A,(x-w,y-11),(x+w,y-11),(x+2,y-2))
        r(x-w,y+7,x+w,y+10,I);r(x-2,y+7,x+2,y+10,G)
        if k in ['apron','forge','drum','gong','wall','seal','coin','glass','mirror','visOr','cookie']:
            e(x+2,y+2,w,w,('#c97e43' if k=='cookie' else H),I);e(x+2,y+2,w-3,w-3,B,A);star(x+2,y+2,4,G)
    layer(0)
    v=y-17
    if human:
        beard=W if k in ['santa','frost','snow','regent'] else ['#512e2a','#312330','#915439'][n%3]
        r(x-7,v-6,x+8,v+6,skin)
        r(x-8,v-2,x-5,v+3,skin)
        l(beard,3,(x-6,v+1),(x-6,v-5),(x+3,v-5))
        if mat=='adult':
            poly(beard,(x-5,v+1),(x+1,v+4),(x+8,v+2),(x+7,v+8),(x+2,v+(14 if k in ['frost','santa'] else 10)),(x-4,v+6))
            l(beard,2,(x,v+3),(x+7,v+3))
        for j in [0,6]:
            r(x+j-1,v-1,x+j+1,v+1,W,None);l(I,2,(x+j,v),(x+j,v+1))
        if k in ['sled','rocket','hands','scope','map','snow','pop']:
            r(x-3,v-2,x+8,v+2,I);l(M,2,(x-2,v-1),(x+2,v-1));l(M,2,(x+5,v-1),(x+7,v-1))
        if k=='bell':e(x-7,v,3,4,A)
        layer(1)
        if k in ['angel','midnight','goblet','pop']:
            r(x-8,v-15,x+7,v-5,I);r(x-7,v-9,x+6,v-6,A)
            if k=='angel':d.ellipse((x-11,v-16,x+11,v-12),outline=A,width=2)
        elif k in ['holly','santa','frost','vine','moon','fox']:
            poly(C,(x-10,v-5),(x-6,v-13),(x-16,v-10),(x-9,v-16),(x+1,v-16),(x+8,v-5));e(x-16,v-9,3,3,W)
        else:
            r(x-8,v-11,x+7,v-4,C)
            if mat=='adult':poly(C,(x-9,v-7),(x-5,v-14),(x+5,v-14),(x+9,v-7))
        r(x-(12 if mat=='adult' else 8),v-6,x+12,v-4,W if k in ['santa','snow'] else B)
        star(x+2,v-8,3,A)
        if k in ['colors','bugle','badge','swallow']:
            for j in range({'colors':3,'bugle':2}.get(k,1)):
                a0=x-7+j*4
                l(G,1,(a0,v-9),(a0+1,v-7),(a0+3,v-9))
        if k in ['quill','notebook']:
            poly(W,(x-5,v-6),(x-19,v-11),(x-21,v-16),(x-13,v-14))
            l(G,1,(x-15,v-12),(x-5,v-6))
            layer(0)
            for j in (0,6):d.ellipse((x+j-3,v-3,x+j+3,v+3),outline=I)
            layer(1)
        if k in ['fox','bear','squirrel','otter','horns','horn']:
            for f in [-1,1]:
                if k in ['bear','otter']:e(x+f*7,v-11,3,3,H)
                else: poly(G,(x+f*5,v-10),(x+f*12,v-16),(x+f*9,v-7))
        if k in ['feather','wings','crest','plume','star','fire','rocket','bramble']:
            poly(A,(x-6,v-7),(x-18,v-15),(x-9,v-14),(x-4,v-10))
    else:
        if k in ['spider','bear','hound','beetle','wheel','meteor','shell','wisp','ink','cloud','drone','coins','prism','chandelier','orrery','moth','sunmoon','dial','eclipse','coal']:v=y-5
        if k in ['cage','lantern','lamps','oil','flames','candle','lamp','furnace']:
            r(x-8,v-8,x+8,v+7,B)
            for j in [-5,0,5]:r(x+j-1,v-5,x+j+1,v+4,G,None)
            poly(H,(x-11,v-7),(x,v-14),(x+11,v-7))
            star(x,v-10,5,A)
        elif k=='clock':dial(x,v,11)
        elif k=='cookie':
            e(x,v,10,10,'#ac5730',W)
            l(W,2,(x-4,v+3),(x,v+5),(x+5,v+3))
        else:
            poly(C,(x-9,v-4),(x-5,v-9),(x+6,v-9),(x+10,v-4),(x+8,v+5),(x,v+9),(x-8,v+5))
            l(H,2,(x-6,v-5),(x-4,v-7),(x+5,v-7))
            r(x-6,v-2,x+9,v+2,I)
        for j in [-2,5]:l(A if t!=13 else W,2,(x+j-1,v),(x+j+1,v))
        layer(1)
        if k in ['regent','king','hollow','crown','throne','flames','drone','soldier','castellan','banner','midnight','sunmoon']:
            poly(G,(x-9,v-6),(x-11,v-14),(x-4,v-9),(x,v-15),(x+5,v-9),(x+10,v-14),(x+8,v-6))
            gem(x,v-9,3)
        if k in ['horns','hound','gargoyle','magnet','beetle','spider','key','ghost','phantom','star','seal','compass','eclipse','cloth','bird','visor']:
            for f in [-1,1]:poly(A,(x+f*6,v-6),(x+f*13,v-14),(x+f*11,v-3))
        if k in ['soldier','index','marshal','gate','boiler','glass','quill','cabinet','gear','anvil']:
            r(x-7,v-13,x+7,v-6,B);r(x-8,v-9,x+8,v-6,A)
    if not human:
        layer(1)
        j=n%5
        for f in [-1,1]:
            if j==0: r(x+f*12-3,y-10,x+f*12+3,y-1,H)
            if j==1: poly(A,(x+f*8,y-6),(x+f*16,y-15),(x+f*14,y))
            if j==2: e(x+f*11,y-7,4,4,H)
            if j==3: l(G,2,(x+f*9,y-8),(x+f*15,y-12),(x+f*19,y-4))
        if big:
            for f in [-1,1]:
                poly(H,(x+f*8,y-8),(x+f*22,y-15),(x+f*19,y+5),(x+f*11,y+9))
                star(x+f*16,y-4,4,G)
        if k=='throne':r(x-15,y+11,x+15,y+15,G)
        if k=='tome':wing(x-8,y-6,-1)
        if k=='hollow':e(x,y-4,6,6,I,G);star(x,y-4,4,'#cb86ff')
        if k=='king':star(x,y-10,5,A)
    layer(4)
    u=x+12+swing[t];v=y+2+int(stride*3)+(swing[t] if t<14 else -3)
    l(I,8,(x+5,y-5),(u,v));l(C,5,(x+5,y-5),(u,v));e(u,v,4,4,B);l(A,1,(u-2,v-2),(u+2,v-2))
    layer(7)
    u+=2
    if k in ['colors','swallow']:
        l(I,4,(u,v+13),(u,v-22));l(G,2,(u,v+13),(u,v-22))
        for j in range(2 if k=='colors' else 1):
            yy=v-21+j*10
            poly(A if j==0 else W,(u,yy),(u+12,yy+int(2*stride)),(u+7,yy+4),(u+12,yy+9),(u,yy+8))
    elif k in ['notebook','quill']:
        r(u-7,v-11,u+7,v+6,B,G);r(u-5,v-10,u+5,v+4,W)
        for j in range(4):l(I,1,(u-3,v+j*3-8),(u+2,v+j*3-8))
        poly(A,(u+2,v+1),(u+6,v-14),(u+12,v-18),(u+10,v-9))
        if k=='quill':star(u+6,v+3,4,G)
    elif k=='badge':
        poly(B,(u-8,v-8),(u,v-12),(u+8,v-8),(u+6,v+4),(u,v+10),(u-6,v+4))
        star(u,v-2,7,G)
    elif k=='bugle':
        e(u,v,6,5,G);e(u,v,3,2,B)
        poly(G,(u-7,v-4),(u+4,v-8),(u+10,v-14),(u+12,v-3),(u+6,v-5))
    elif k in ['cane','fork','vine','lamp','bell','snow','santa','regent','star','lantern','wings','horn','keys','angel','sunmoon','hollow','crown','fire','key','plume','ribbon','feather','flag','atlas','goblet','shield','banner','frost','moon','scope','crest','marshal','comet','otter','map','flames','tome']:
        l(I,4,(u,v+15),(u,v-19));l(G if k!='cane' else W,2,(u,v+14),(u,v-19))
        if k in ['key','keys','regent']:
            e(u,v-18,6,6,G);e(u,v-18,3,3,I);r(u,v+8,u+6,v+12,G)
        elif k in ['flag','banner','plume','ribbon','feather','crest','wings']:
            poly(A,(u,v-19),(u+11,v-14+int(stride*2)),(u,v-9))
        elif k=='angel':
            for f in [-1,1]:poly(W,(u-5,v-15+f*6),(u+5,v-15+f*6),(u,v-15))
        elif k=='cane':
            for j in range(-18,12,4):l('#ed3435',2,(u-1,v+j),(u+1,v+j+1))
            d.arc((u-1,v-23,u+8,v-14),180,360,W,3)
        elif k in ['bell','santa','lamp','lantern','snow','fork','goblet','flames']:
            poly(G,(u-3,v-21),(u+3,v-21),(u+6,v-11),(u-6,v-11));e(u,v-10,2,2,W)
        elif k in ['scope','otter','map','shield']:r(u-4,v-22,u+4,v-10,H)
        else:star(u,v-17,7,A)
    elif k in ['clock','compass','gong','horn','drum','pop','coin','wall','mirror','disc','tray','dial','table','safe','shield','bear','seal','bauble','prism']:
        dial(u,v,8)
    elif k in ['smash','anvil','hammers','soldier','log','castellan','bridge','shelves','gate','furnace','hammer','forge','obsidian','magnet','boiler','table','apron']:
        l(G,3,(u,v+6),(u,v-14));r(u-7,v-17,u+7,v-8,B);r(u-5,v-15,u+5,v-10,H)
    elif k in ['sled','rocket','bottle','baton','hands','hollow','visor','spark','oil','fan','sword','claw','fox','squirrel']:
        poly(A,(u-2,v-2),(u+7,v-16),(u+4,v),(u,v+3))
    else:
        for j in range(3):star(u+int(6*cos(t*.44+j*2)),v-7+int(7*sin(t*.44+j*2)),3,A)
    return parts

if __name__=='__main__':
    fragments=Image.new('RGBA',(8*64*4,((len(actors)+3)//4)*64))
    for group in range((len(actors)+13)//14):
        sheet=Image.new('RGBA',(20*64,14*64))
        for i in range(group*14,min(len(actors),group*14+14)):
            for t in range(20):
                parts=sprite(i,t)
                cell=Image.new('RGBA',(64,64))
                for z in [5,6,3,2,0,1,4,7]:
                    cell.alpha_composite(parts[z])
                    if t==0:fragments.paste(parts[z],((i%4*8+z)*64,i//4*64))
                sheet.paste(cell,(t*64,(i%14)*64))
        sheet.save(ART/f'cast{group}.png',optimize=True)
    fragments.save(ART/'layers.png',optimize=True)
