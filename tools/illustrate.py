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

if __name__=='__main__':
    for i in range(3):
        make_scenery(i).save(ART/f'ground{i}.png',optimize=True)
