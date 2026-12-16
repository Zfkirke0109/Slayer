"""Nine reusable scene palettes, five layers drawn at half units."""
from catalog import ART,maps
from PIL import Image,ImageDraw,ImageColor
from math import sin,cos,tau
from random import Random
palettes=[
'102547 45a9b4 297383 184b5b 143548 bbe7da ffcc76',
'111239 496abd 384c95 263c74 152855 76c6ef ffe283',
'211439 b34976 653466 442851 211d42 e48672 ffce66',
'142142 677aba 474978 30385c 17243e 7b9cbd ffa459',
'28142d b75342 8f3642 652537 331934 b4624c ffd071',
'101630 3a8b94 2c606b 244451 13243b 73989b f7ca6e',
'261634 ca4633 962f36 5b2331 2d1a2b cb6549 ffb94b',
'100e37 654ca7 433476 30265a 171a40 9685cd 75e9fc',
'17112d 90623b 784038 502945 261b33 b38855 ffd56e']
def mix(a,b,t):
    return tuple(int(x+(y-x)*t) for x,y in zip(ImageColor.getrgb(a),ImageColor.getrgb(b)))
def draw(i):
    rng=Random(87+i)
    group=(i-15)//5+3 if i>=15 else [0,2,0,0,1,1,1,1,2,2,2,2,0,1,2][i]
    sky,light,far,mid,ink,rim,gold=['#'+v for v in palettes[group].split()]
    image=Image.new('RGB',(480,270))
    d=ImageDraw.Draw(image)
    def rect(x,y,w,h,c,o=None): d.rectangle((x,y,x+w-1,y+h-1),c,o)
    def line(c,w,*p): d.line(p,c,width=w)
    def circle(x,y,r,c,o=None): d.ellipse((x-r,y-r,x+r,y+r),c,o)
    def poly(c,*p): d.polygon(p,c)
    def lamp(x,y):
        for r in range(14,3,-3):circle(x,y,r,mix(mid,gold,.4-r/50))
        rect(x-4,y-7,9,15,ink);rect(x-2,y-4,5,9,gold)
        line('#fff3c6',1,(x,y-3),(x,y+2));rect(x-5,y-6,11,2,ink)
    def tree(x,y,h):
        rect(x-3,y-h,6,h,ink)
        for j in range(4):
            w=h*(j+3)//20
            u=y-h+j*h//6
            poly(mid,(x,u),(x-w,u+h//3),(x+w,u+h//3))
            poly(ink,(x,u+4),(x-w,u+h//3),(x+4,u+h//3))
            line(rim,2,(x-w+1,u+h//3-2),(x-w//3,u+h//4),(x,u+h//4+2),(x+w,u+h//3))
    def tower(x,y,w,roof=True):
        rect(x-w,y,w*2,201-y,mid,ink)
        rect(x-w,y,5,201-y,ink)
        rect(x+w-6,y,4,201-y,far)
        rect(x-w-2,y-4,w*2+4,7,ink)
        if roof:
            poly(ink,(x-w-5,y-2),(x,y-2*w-8),(x+w+5,y-2))
            poly(mid,(x-w,y-4),(x,y-2*w-5),(x+1,y-4))
            line(rim,2,(x-w-2,y-4),(x,y-2*w-9))
        else:
            for j in range(x-w,x+w-4,9):rect(j,y-10,6,7,ink)
        for row in range(y+9,176,27):
            for j in [-1,1]:
                rect(x+j*w//2-2,row,5,14,ink)
                rect(x+j*w//2-1,row+1,2,10,gold if rng.random()<.45 else far)
    def wheel(x,y,r,clock=False):
        for b,c in [(r+2,ink),(r,rim),(r-2,mid),(r-5,ink)]:circle(x,y,b,c)
        for k in range(12):
            u=k*tau/12
            def p(s):return (x+round(s*cos(u)),y+round(s*sin(u)))
            line(gold if clock else far,2,p(r-7 if clock else 4),p(r-4 if clock else r+5))
        if clock:line(gold,2,(x-10,y-7),(x,y),(x+5,y-r+9))
        circle(x,y,4,mid,gold)
    def arch(x,y,w):
        circle(x,y,w,ink);circle(x,y,w-3,far);circle(x,y,w-6,light)
        rect(x-w,y,w*2+1,201-y,ink)
        rect(x-w+5,y,w*2-9,194-y,mid)
        for j in [-1,0,1]:
            rect(x+j*(w-5)//2-1,y-w+7,3,180-y+w-7,ink)
        rect(x-w+5,y-2,w*2-8,4,ink)
    def banner(x,y,h):
        poly(ink,(x-13,y),(x+13,y),(x+13,y+h),(x,y+h-10),(x-13,y+h))
        poly(far,(x-10,y+2),(x+10,y+2),(x+10,y+h-6),(x,y+h-14),(x-10,y+h-6))
        line(gold,2,(x-15,y),(x+15,y))
        line(gold,2,(x,y+14),(x-6,y+23),(x,y+32),(x+6,y+23),(x,y+14))
    for y in range(270):line(mix(sky,light,min(1,y/168)),1,(0,y),(479,y))
    for j in range(100):
        x=rng.randrange(480);y=rng.randrange(149)
        rect(x,y,1+(j%17==0),1,gold if j%5==0 else rim)
    mx=117+i*97%250
    circle(mx,65,24,mix(light,gold,.45));circle(mx,65,19,'#ffefc5')
    for j in range(3):
        for x in range(-40,580,65):
            y=rng.randint(76,136)+j*16
            poly([far,mid,ink][j],(x-99,202),(x,y),(x+99,202))
            if j==0:poly(rim,(x-15,y+18),(x,y),(x+16,y+20),(x+3,y+13),(x-2,y+17))
    if i<15:
        if i in [0,2,3,7,8,12,13]:
            for j in range(18):tree(rng.randrange(470),195,rng.randrange(45,107))
        if i in [0,8,12]:
            rect(174,119,132,78,mid,ink)
            poly(ink,(155,122),(240,77),(325,122))
            line(rim,4,(155,122),(240,77),(325,122))
            for x in [192,225,258]:rect(x,133,19,28,gold,ink);rect(x+9,133,2,28,ink)
            for x in [84,392]:
                poly(far,(x-45,190),(x,134),(x+45,190));poly(ink,(x-12,190),(x,141),(x+12,190))
        if i in [1,5]:
            for x in range(5,480,117):
                arch(x,101,41)
                wheel(x,135,26)
                for y in [154,177]:
                    rect(x-45,y,92,5,ink)
                    for j in range(7):rect(x-34+j*10,y-10,8,10,far if j%2 else rim,ink)
        if i in [2,13]:
            for x in range(0,480,40):rect(x,161,6,40,ink)
            rect(0,163,480,4,rim)
            if i==13:
                for x in range(480):
                    y=int(65+sin(x*.023)*16+sin(x*.05)*6)
                    line('#6fe8c9',1,(x,y-6),(x,y+6));line('#85b7e2',1,(x,y+7),(x,y+11))
        if i in [3,4,9,10,11,14]:
            for x in range(4,480,35):tower(x,rng.randrange(94,160),16,i!=10)
            if i==9:tower(240,73,36);wheel(240,107,29,True)
            if i==4:
                for j in range(4):rect(170+j*17,183-14*j,140-34*j,9,far,ink)
        if i in [6,11,14]:
            for x in range(0,480,96):
                rect(x,128,89,63,mid,ink)
                for j in range(9):rect(x+j*10,114,10,18,rim if j%2 else far)
                rect(x,164,90,23,ink)
                for j in range(7):circle(x+12+j*10,160,5,gold,ink)
        if i in [4,7]:
            for j in range(8):rect(60+51*j,118,3,81,ink);lamp(61+j*51,119)
        for x in range(480):
            y=int(52+17*abs(sin(x*.0197)))
            rect(x,y,1,2,ink)
            if x%13==0:circle(x,y+3,2,[gold,rim,'#fd756b'][x%3])
    elif i<20 or i in [35,36,38]:
        for x in range(0,480,44):tower(x,rng.randrange(109,168),18,False)
        for x in [155,320]:tower(x,94-(i%5)*5,22);banner(x,102,65)
        tower(240,78,34,False)
        arch(240,147,38)
        if i in [15,19]:
            for x in range(210,275,8):rect(x,118,4,57,ink)
        if i==16:
            for f in [-1,1]:line(ink,4,(240+f*64,91),(240+f*225,198))
        if i==17:wheel(240,125,27,True)
    else:
        for x in range(7,520,94):
            arch(x,90,43)
            rect(x+42,39,11,161,ink)
            for y in [48,59,179]:rect(x+37,y,21,6,rim,ink)
        if group==4 or i==44:
            for x in [90,190,290,390]:banner(x,62,68+i%4*9)
            if i==21:rect(55,158,370,39,far,ink)
            if i==23:
                arch(240,154,45)
                for j in range(10):poly(gold,(210+6*j,194),(214+6*j,rng.randint(132,176)),(218+6*j,194))
            if i in [24,44]:
                rect(210,98,60,86,far,gold)
                for x in range(205,283,11):poly(gold,(x,100),(x+4,78),(x+9,100))
                rect(189,156,102,26,mid,gold)
        elif group==5:
            for x in [4,100,291,387]:
                for y in range(77,192,24):
                    rect(x,y,88,6,ink)
                    for j in range(11):rect(x+8*j,y-rng.randint(11,19),7,16,rng.choice([mid,far,rim,'#984846']),ink)
            if i in [26,28,29]:wheel(240,118,44,i==26)
        elif group==6:
            for x in [58,182,298,422]:
                rect(x-8,0,16,200,mid,ink)
                wheel(x,90+(x*i)%53,22+i%5*3)
            arch(240,137,39);rect(218,131,45,53,gold)
            for x in range(222,264,10):rect(x,126,3,60,ink)
        elif group==7:
            for j in range(4):d.ellipse((132+j*19,56+j*9,348-j*19,160-j*9),outline=rim)
            circle(240,109,24,gold);circle(246,106,21,sky)
        elif group==8:
            if i==40:wheel(240,122,62,True)
            for j in range(40):
                x=rng.randrange(480);y=rng.randrange(154,201)
                if i==42:circle(x,y,8,gold,ink)
                if i==41 and j%9==0:rect(x,89,31,94,rim,ink)
            if i==43:
                for x in [95,240,385]:banner(x,60,109)
    for x in [28,452]:
        rect(x-6,65,13,137,ink);rect(x-9,81,19,8,rim,ink);lamp(x,96)
    rect(0,201,480,69,ink);rect(0,201,480,3,rim)
    for y in range(204,270,11):
        for x in range(-28+y%2*14,480,28):
            rect(x,y,27,10,mix(ink,mid,rng.random()*.65))
            rect(x+3,y,20,1,mid)
    return image
if __name__=='__main__':
    for j in range(9):
        atlas=Image.new('RGB',(480,1350))
        for i in range(5):atlas.paste(draw(j*5+i),(0,i*270))
        atlas.save(ART/f'land{j}.png',optimize=True)
