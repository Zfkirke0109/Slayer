"""Paint the game's original woodcut landscapes and pose sheets. Requires Pillow and NumPy."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import math, random
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "game/art"
ANDROID = ROOT / "android/app/src/main/res/drawable-nodpi"
ART.mkdir(parents=True, exist_ok=True)
ANDROID.mkdir(parents=True, exist_ok=True)
W,H=720,405
INK='#101b21'
PAPER='#f2deae'
GOLD='#ffbd68'
RUST='#c2603c'
FONTS=Path('/usr/share/fonts/truetype/dejavu')

def rgb(color):
    return np.array(tuple(bytes.fromhex(color.lstrip('#'))))

def mix(a,b,t):
    return tuple((rgb(a)*(1-t)+rgb(b)*t).astype('uint8'))

def pine(d,x,y,height,color,glint=None,rng=None):
    rng = rng or random.Random(int(x*13+y*5+height))
    w=height*rng.uniform(.15,.24)
    d.rectangle((x-1,y-height*.62,x+1,y),fill=color)
    for i in range(5):
        top=y-height+height*i*.133
        low=top+height*(.34+i*.033)
        span=w*(.37+i*.17)
        pts=[(x,top),(x+span*.24,top+(low-top)*.40),(x+span*.33,top+(low-top)*.38),
             (x+span*.7,low-(low-top)*.22),(x+span,low),(x+span*.42,low-2),(x+span*.49,low+1),
             (x,low-2),(x-span*.42,low+1),(x-span*.36,low-2),(x-span,low),(x-span*.52,low-(low-top)*.4)]
        d.polygon(pts,fill=color)
        if glint and i>0:
            d.line((x-span*.79,low-1,x-span*.34,low-(low-top)*.34),fill=glint,width=1)

def lantern(d,x,y,s=1):
    def poly(points,color):d.polygon([(x+a*s,y+b*s) for a,b in points],fill=color)
    poly([(-4,-7),(4,-7),(5,3),(2,7),(-3,7),(-5,3)],'#192b2b')
    poly([(-3,-4),(3,-4),(3,3),(0,5),(-3,2)],'#eda258')
    poly([(-1,-2),(1,-4),(2,2),(-1,3)],'#ffefaa')
    d.line((x-2*s,y-8*s,x,y-12*s,x+3*s,y-8*s),fill='#875c41',width=max(1,int(s)))

def tower(d,x,y,s,near=False):
    def pt(a,b):return (int(x+a*s),int(y+b*s))
    def pl(coords,col):d.polygon([pt(a,b) for a,b in coords],fill=col)
    def ln(a,b,c,e,col,w=1):d.line([pt(a,b),pt(c,e)],fill=col,width=max(1,int(w*s)))
    back='#1d3438' if not near else '#142b2c'
    light='#9c7957' if not near else '#86634b'
    for a,b,c,e in [(-19,0,-11,-83),(17,0,12,-83),(-18,-3,14,-40),(-15,-36,13,-71),(16,-4,-16,-38),(12,-38,-13,-73)]:
        ln(a,b,c,e,back,4)
    for a,b,c,e in [(-17,-6,-11,-74),(-17,-36,12,-66)]:
        ln(a,b,c,e,light)
    pl([(-23,-69),(22,-69),(20,-63),(-23,-65)],back)
    pl([(-22,-98),(0,-123),(22,-98)],back)
    pl([(-25,-97),(0,-124),(3,-123),(-17,-97)],light)
    ln(-21,-98,-21,-70,back,3);ln(19,-98,19,-70,back,3)
    ln(0,-101,0,-92,back,2)
    pl([(-4,-92),(3,-92),(6,-87),(7,-79),(11,-75),(-10,-75),(-6,-79),(-6,-86)],'#6c5144')
    ln(-9,-76,9,-76,'#e5a75e',2);ln(2,-75,2,-71,back,2)
    ln(14,-96,14,-17,light)
    for dy in range(-57,-3,6):ln(-4,dy,3,dy,'#675e4c')
    ln(-5,-60,-5,0,back);ln(4,-60,4,0,back)
    ln(0,-124,0,-137,back);pl([(0,-136),(15,-134),(8,-131),(0,-131)],'#b76541')

def make_scenery(which):
    rng=random.Random(1093+which)
    top,low,orb,far,mid,trees,ground=[
        ('#173544','#daa16d','#ffd593','#637c78','#405e5e','#244749','#142d30'),
        ('#202e54','#b69aa3','#efc9a3','#717b92','#53637c','#364e66','#172c40'),
        ('#332e45','#e08b6d','#ffe1a2','#806d78','#635666','#454152','#292e39')][which]
    a=np.array([mix(top,low,(y/315)**.85 if y<315 else 1) for y in range(H)],dtype=np.int16)
    tex=np.random.default_rng(222+which).integers(-3,4,(H,W,1),dtype=np.int16)
    im=Image.fromarray(np.clip(a[:,None,:]+tex,0,255).astype(np.uint8));d=ImageDraw.Draw(im)
    for _ in range(90):
        x,y=rng.randrange(W),rng.randrange(168)
        if rng.random()>y/174:d.point((x,y),fill=mix(top,'#e6d4a8',rng.uniform(.25,.8)))
    cx,cy,rr=[(514,105,48),(185,96,40),(476,96,57)][which]
    d.ellipse((cx-rr-7,cy-rr-7,cx+rr+7,cy+rr+7),outline=mix(low,orb,.40),width=1)
    d.ellipse((cx-rr,cy-rr,cx+rr,cy+rr),fill=orb)
    for ly in range(cy-rr+4,cy+rr-2,4):
        span=math.sqrt(max(1,rr*rr-(ly-cy)**2))
        start=cx-span+rng.randrange(0,8)
        d.line((start,ly,start+rng.uniform(2,max(3,span*.7)),ly),fill=mix(orb,low,.26))
    for _ in range(53):
        y=rng.randrange(50,188); x=rng.randrange(-40,W); size=rng.randrange(12,75)
        d.line((x,y,x+size,y),fill=mix(low,orb,rng.uniform(.0,.38)))
    for level,c in enumerate([far,mid,trees]):
        base=[228,248,264][level]
        amp=[80,55,28][level]
        points=[(-40,base)]
        for x in range(-24,W+64,28 if level<2 else 23):
            ht=base-amp*(.5+.26*math.sin(x/(49+level*4)+which+level)+.20*math.sin(x/22+level)) +rng.uniform(-12,12)
            points.append((x,ht))
        d.polygon(points+[(W+70,310),(-50,310)],fill=c)
        if level<2:
            for j in range(1,len(points)-1):
                px,py=points[j];qx,qy=points[j+1]
                if py<points[j-1][1] and py<qy:
                    d.polygon([(px,py),(qx,qy),(qx-7,qy+17),(px+4,py+13),(px+7,py+19)],fill=mix(c,top,.22))
                    for n in range(3):
                        d.line((px-2-n*2,py+3+n*3,px-9-n*4,py+13+n*4),fill=mix(c,low,.24))
        for j in range(len(points)-1):
            x0,y0=points[j];x1,y1=points[j+1]
            for x in range(int(x0+1),int(x1),[8,6,5][level]):
                bottom=y0+(y1-y0)*(x-x0)/max(1,x1-x0)+3
                pine(d,x,bottom,rng.randint(5+level*2,10+level*6),c,rng=rng)
    d.rectangle((0,256,W,309),fill=mix(mid,low,.32))
    for _ in range(410):
        y=rng.randrange(257,301);x=rng.randrange(-5,W);dx=rng.randrange(1,25)
        d.line((x,y,x+dx,y),fill=mix(mid,low,rng.uniform(.17,.64)))
    if which==0:
        tower(d,574,274,.8)
        for x,y,s in [(422,273,1),(461,270,.72),(94,277,.91)]:
            d.polygon([(x-24*s,y),(x-2*s,y-25*s),(x+26*s,y)],fill='#956b4d')
            d.polygon([(x-2*s,y-25*s),(x+26*s,y),(x+9*s,y)],fill='#453f38')
            d.line((x-22*s,y-1,x-2*s,y-24*s),fill='#e7be7b')
            d.polygon([(x-1*s,y-12*s),(x+5*s,y),(x-7*s,y)],fill=INK)
        d.line((359,246,427,255,495,244),fill='#4d5145',width=1)
        for i in range(9):
            x=371+i*13;y=246+int(9*math.sin((x-359)/136*math.pi))
            d.polygon([(x,y),(x+5,y),(x+3,y+6)],fill=['#d19a58','#857d5b','#a86144'][i%3])
    elif which==1:
        for j in range(6):
            x=274+j*44
            d.polygon([(x,267),(x+4,267),(x+2,294),(x-2,291)],fill=trees)
        d.line((267,267,514,263),fill='#2d414b',width=4)
        for x in [110,532]:
            d.line((x,286,x+4,225),fill=trees,width=3)
            d.line((x+4,226,x+31,242,x+6,243),fill='#ae8976',width=1)
        d.polygon([(72,273),(117,274),(108,281),(87,281)],fill=trees)
    else:
        tower(d,507,283,1.48,True)
        for x in [306,347,596]:
            d.rectangle((x,245,x+39,278),fill=trees)
            d.polygon([(x-5,246),(x+17,228),(x+44,246)],fill='#353742')
            for xx in (x+8,x+22):d.rectangle((xx,254,xx+3,261), fill='#c58058')
    for x in list(range(-8,55,11))+list(range(675,737,11)):
        pine(d,x,304,rng.randint(55,125),trees,mix(trees,low,.18),rng)
    # The slight ridge of roots makes the walkable plane easy to read in each palette.
    d.rectangle((0,303,W,H),fill=ground)
    for x in range(0,W,5):
        y=rng.randrange(298,304)
        d.polygon([(x,305),(x+1,y),(x+3,303),(x+6,y+2),(x+7,306)],fill=mix(ground,low,.40))
    for i in range(560):
        x,y=rng.randrange(W),rng.randrange(305,H);dx=rng.randrange(1,11)
        d.line((x,y,x+dx,y-rng.randrange(0,2)),fill=mix(ground,low,rng.uniform(.03,.25)),width=1)
    if which==1:
        for x in range(-22,W,29):
            d.line((x,302,x+23,302),fill='#c3a27c',width=2);d.line((x,304,x-4,314),fill='#0e2430')
    for _ in range(24):
        x,y=rng.randrange(W),rng.randrange(320,405)
        d.line((x,y,x+2,y-4,x+3,y),fill=mix(ground,low,.19))
    return im

def pose(kind,phase,act='walk'):
    im=Image.new('RGBA',(116,102));d=ImageDraw.Draw(im)
    swing=math.sin(phase*math.tau/6);bob=int(abs(swing)*2) if act=='walk' else 0
    def pg(points,c,outline=None):d.polygon([(round(x),round(y+bob)) for x,y in points],fill=c,outline=outline)
    def ln(points,c,w=1):d.line([(round(x),round(y+bob)) for x,y in points],fill=c,width=w)
    if kind==0:
        # A long rain cape, an enamel lamp and a broad tuning blade identify the watchkeeper.
        if act in ('cut','heavy'):
            step=phase/5; arm=(65+10*math.sin(step*math.pi),51-3*math.sin(step*math.pi))
        else:arm=(67,53)
        for side in [-1,1]:
            shift=(swing*8 if act=='walk' else (9 if act in ('cut','heavy','dash') else 3))*side
            px=48+side*3
            ln([(px,66),(px+shift*.43,77),(px+shift,90)],'#131d25',7)
            ln([(px+shift*.43,77),(px+shift,88)],'#65584b' if side==1 else '#334044',3)
            pg([(px+shift-3,86),(px+shift+2,86),(px+shift+8,89),(px+shift+8,91),(px+shift-4,91)],'#252831')
        pg([(42,39),(55,37),(64,50),(60,65),(53,69),(39,66)],'#324f4b',INK)
        pg([(45,37),(41,36),(31,44),(24,59),(13+int(swing*3),66),(24,65),(18,70),(45,67),(52,60),(55,43)],'#753e36',INK)
        pg([(41,38),(49,38),(46,51),(40,62),(24,65),(31,59),(34,48)],'#c86745')
        ln([(34,47),(31,58),(26,63)],'#ed9c62',2);ln([(43,44),(39,57),(34,62)],'#ef985e')
        pg([(52,26),(62,25),(62,30),(66,32),(62,33),(61,37),(55,39),(50,35)],'#c69069',INK)
        pg([(51,27),(56,28),(55,33),(59,36),(55,38),(49,35)],'#603e3b')
        ln([(59,29),(62,29)],'#291f24')
        pg([(43,20),(46,12),(53,10),(57,13),(61,20),(72,24),(62,25),(48,24),(34,28),(35,24)],'#284646',INK)
        ln([(45,20),(60,20),(66,22)],'#e0a963',2)
        ln([(49,13),(54,12)],'#709087')
        pg([(46,39),(55,36),(62,38),(58,44),(47,44),(39,49),(42,42)],'#ef9e55',INK)
        ln([(45,60),(59,60)],'#ba8a56',3);pg([(52,59),(56,59),(56,63),(52,63)],'#e8c383')
        ax,ay=arm
        ln([(56,43),(58,51),(ax,ay)],'#17282a',7)
        ln([(59,46),(60,51),(ax-1,ay)],'#6e8272',3)
        ln([(ax-1,ay),(ax+3,ay+1)],'#cb956a',4)
        if act in ('cut','heavy'):
            theta=(-126+phase*47)*math.pi/180
        elif act=='dash':theta=math.radians(4)
        else:theta=math.radians(-51+3*swing)
        dx,dy=math.cos(theta),math.sin(theta);vx,vy=-dy,dx
        def blade(t,q):return (ax+t*dx+q*vx,ay+t*dy+q*vy)
        pg([blade(-5,-1.3),blade(6,-1.3),blade(6,1.3),blade(-5,1.3)],'#9a7153',INK)
        pg([blade(5,-5),blade(8,-4),blade(9,4),blade(6,5)],'#e2ba75',INK)
        pg([blade(8,-2),blade(28,-3),blade(37,-2),blade(31,2),blade(9,3)],'#ccdbb9',INK)
        ln([blade(10,1),blade(31,0)],'#fff0bc')
        lantern(d,39,63+bob,0.74)
    elif kind==1:
        for side in (-1,1):
            px=55+side*7;fx=px+swing*8*side
            ln([(px,72),(px+side*3,80),(fx,88),(fx+6,89)],'#152c30',4)
            ln([(px,73),(px+side*3,80)],'#a07857',2)
        pg([(40,42),(67,42),(72,49),(68,69),(63,74),(45,73),(38,66),(36,49)],'#476061',INK)
        pg([(41,49),(64,48),(63,63),(55,67),(42,62)],'#d07342',INK)
        pg([(44,53),(58,51),(60,55),(52,61),(47,60)],'#ffdc81')
        pg([(44,55),(58,53),(56,56),(47,58)],'#fff2ad')
        pg([(35,45),(46,35),(59,33),(66,39),(73,44),(66,47),(40,48)],'#53675d',INK)
        ln([(40,44),(48,39),(61,39)],'#e6ad6d',2)
        ln([(45,36),(40,28),(43,22)],'#805e4d',3);ln([(59,35),(65,28),(64,20)],'#b28b58',3)
        for px in [43,62]:pg([(px,65),(px+3,64),(px+4,69),(px+1,71)],'#e3b46f')
    elif kind==2:
        for side in (-1,1):
            for i in range(2):
                x=47+i*14+side*5;ln([(x,75),(x+side*8,79),(x+side*(12+4*swing),88)],'#825f49',4)
        pg([(32,65),(44,58),(66,58),(77,64),(71,78),(56,83),(37,77)],'#36484b',INK)
        pg([(32,62),(37,52),(47,62),(51,52),(59,63),(66,51),(72,63),(78,54),(74,68),(61,72),(38,69)],'#d4c398',INK)
        pg([(35,73),(45,69),(58,76),(75,69),(68,78),(55,82),(39,78)],'#a56949',INK)
        ln([(38,73),(48,74)],'#ffb351',3)
    elif kind==3:
        flap=7+swing*8
        pg([(50,50),(41,39-flap),(27,32-flap),(29,50),(41,59),(52,58)],'#b58367',INK)
        pg([(58,50),(69,37-flap),(92,30-flap),(82,52),(67,60),(57,57)],'#e0a46c',INK)
        ln([(65,54),(80,40-flap*.6),(71,51)],'#f7d49a')
        pg([(45,47),(54,40),(65,46),(64,57),(56,65),(48,59)],'#405258',INK)
        pg([(49,50),(61,47),(60,53),(52,55)],'#ffe693')
    else:
        for side in (-1,1):
            x=54+side*19;fx=x+side*(8+swing*3)
            ln([(x,65),(x+side*9,72),(fx,88)],INK,8)
            ln([(x,66),(x+side*8,72),(fx,84)],'#957057',4)
            pg([(fx-5,84),(fx+3,84),(fx+8,89),(fx-7,89)],'#4b5150',INK)
        pg([(28,58),(34,52),(38,30),(44,22),(61,21),(69,28),(75,51),(85,60),(83,69),(68,75),(44,75),(27,68)],'#8e6950',INK)
        pg([(34,54),(39,48),(42,32),(47,25),(52,24),(48,45),(43,55)],'#c39762')
        pg([(62,25),(69,33),(74,53),(78,57),(65,56)],'#654b42')
        pg([(29,58),(79,56),(85,60),(82,65),(31,67),(25,63)],'#e3b771',INK)
        pg([(44,42),(65,39),(61,48),(48,49)],'#2b3438',INK)
        ln([(46,45),(62,42)],'#ffe28b',3)
        pg([(46,74),(63,74),(58,82),(50,82)],'#ba754c',INK)
        ln([(49,23),(49,15),(58,14),(60,22)],'#805a45',4)
        ln([(40,29),(34,15),(27,11),(28,5)],'#a48058',3)
        ln([(63,23),(73,12),(80,12),(85,5)],'#a48058',3)
    return im

def poster(bg):
    im=bg.convert('RGB').resize((960,540),Image.Resampling.NEAREST)
    d=ImageDraw.Draw(im);rng=random.Random(58)
    for x in list(range(790,990,21))+[-13,4,14]:
        pine(d,x,409,rng.randint(110,248),'#182e30','#36504a',rng)
    d.polygon([(475,540),(560,437),(610,430),(653,397),(727,390),(768,371),(817,383),(867,356),(961,341),(961,540)],fill='#11272c')
    for _ in range(155):
        x,y=rng.randrange(606,959),rng.randrange(423,539)
        d.line((x,y,x+7,y-4),fill='#31433d')
    hero=pose(0,2).resize((289,255),Image.Resampling.NEAREST)
    im.paste(hero,(608,170),hero)
    pixels=np.asarray(im).astype(float)
    shade=np.clip((615-np.arange(960))/270,0,1)[None,:,None]*.92
    noise=np.random.default_rng(804).integers(-3,4,(540,960,1))
    im=Image.fromarray(np.clip(pixels*(1-shade)+np.array((13,28,31))*shade+noise,0,255).astype('uint8'))
    d=ImageDraw.Draw(im)
    serif=str(FONTS/'DejaVuSerifCondensed-Bold.ttf')
    small=ImageFont.truetype(str(FONTS/'DejaVuSansCondensed-Bold.ttf'),20);x=67.0
    for char in 'THE HOLLOW BELL':
        d.text((x,93),char,font=small,fill='#ffbd76',anchor='lt');x+=small.getlength(char)+4
    face=ImageFont.truetype(serif,95)
    for y,word in [(133,'TIMBER'),(214,'WAKE')]:
        d.text((64,y+4),word,font=face,fill='#814d38',stroke_width=1,anchor='lt')
        d.text((62,y),word,font=face,fill='#f3e4bf',stroke_width=1,anchor='lt')
    d.text((int(75+face.getlength('WAKE')),230),'III',font=ImageFont.truetype(serif,61),fill='#f1a25f',anchor='lt')
    d.line((66,306,435,306),fill='#805d48')
    return im

if __name__=='__main__':
    backgrounds=[make_scenery(i) for i in range(3)]
    for i,bg in enumerate(backgrounds):bg.save(ART/f'ground{i}.png',optimize=True)
    states=['walk','cut','heavy','dash']
    atlas=Image.new('RGBA',(116*6,102*8))
    for row in range(8):
        for frame in range(6):
            cell=pose(0,frame,states[row]) if row<4 else pose(row-3,frame)
            atlas.paste(cell,(116*frame,102*row))
    atlas.save(ART/'cast.png',optimize=True)
    p=poster(backgrounds[0]);p.save(ART/'poster.webp',lossless=False,quality=88,method=6)
    p.save(ANDROID/'poster.webp',quality=88,method=6)
    icon=Image.new('RGB',(192,192),'#152e31');d=ImageDraw.Draw(icon)
    d.rounded_rectangle((12,12,179,179),radius=30,outline='#dbac6f',width=4)
    for x in (50,143):pine(d,x,147,76,'#45605a')
    d.ellipse((55,35,136,116),fill='#eeb777')
    tower(d,96,155,.77,True)
    icon.save(ANDROID/'camp_mark.png',optimize=True)
