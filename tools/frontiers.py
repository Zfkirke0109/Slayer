"""Six additional woodcut backdrops. The y=302 ridge lines up with the collision plane."""
from illustrate import ART, W, H, pine, mix
from PIL import Image, ImageDraw
import numpy as np
import math, random

# Sky, horizon, haze, middle, silhouettes, ground, light
PALETTES=[
    ('#27172f','#ef6143','#913e40','#562940','#351d2d','#211827','#ffbc52'),
    ('#102440','#97d5de','#7898bd','#44648e','#273e64','#192d4c','#cef7e9'),
    ('#0e3136','#b2c582','#628d6a','#3c6758','#1e4440','#112e31','#fff3a3'),
    ('#554260','#ffba67','#d37e53','#ad5148','#713846','#3f2639','#ffe39d'),
    ('#110f32','#aa73cf','#674a9a','#403579','#2c2457','#1b1c3f','#69f0eb'),
    ('#213844','#f5c990','#b4a080','#697760','#3d5450','#25383b','#ffd586')]

def landscape(i):
    top,horizon,haze,mid,near,floor,light=PALETTES[i]
    rng=random.Random(303+i)
    im=Image.new('RGB',(W,H))
    d=ImageDraw.Draw(im)
    def poly(color,*points): d.polygon(points,fill=color)
    def line(color,w,*points): d.line(points,fill=color,width=w)
    def rect(color,x,y,x2,y2): d.rectangle((x,y,x2,y2),fill=color)
    def disk(color,x,y,r): d.ellipse((x-r,y-r,x+r,y+r),fill=color)
    for y in range(303):line(mix(top,horizon,min(y/265,1)),1,(0,y),(W,y))
    for j in range(130):
        x,y=rng.randrange(W),rng.randrange(174)
        disk(light,x,y,rng.choice([0,0,.6,1]))
    x=[180,498,312,455,360,548][i]
    for radius in [68,62,56]:
        d.ellipse((x-radius,127-radius,x+radius,127+radius),outline=mix(haze,light,.43))
    disk(light,x,127,50)
    if i==4:
        disk('#8267bd',x,127,46)
        for j in range(6):
            d.arc((x-101,109+j,x+101,139+j),-12,190,fill=light)
        for j in range(22):
            xx=rng.randrange(W); yy=rng.randrange(45,197)
            line('#c595ec',1,(xx,yy),(xx+28,yy-14))
    if i==1:
        for k in range(6):
            pts=[(xx,95+18*math.sin(xx/60)+k*5+12*math.cos(xx/106+k*.1)) for xx in range(W)]
            line(mix('#59eab8','#5262b8',k/6),3,*pts)
    for layer,col in enumerate([haze,mid]):
        ridge=[]
        for j in range(-24,W+36,18):
            y=205+layer*40+25*math.sin(j/52+layer)+rng.randint(-19,16)
            if i==3: y=180+layer*48+rng.randint(-5,5)+int(55*math.sin(j/67))
            ridge.append((j,y))
        poly(col,(-40,310),*ridge,(760,310))
        if i==1:
            for (a,b),(c,e),(f,g) in zip(ridge,ridge[1:],ridge[2:]):
                if e<min(b,g)-6:
                    poly('#c9e7ef',(a,b),(c,e),(f,g),(c+3,e+12),(c-4,e+18),(c-6,e+11))
        if i in (1,2,5):
            for xx,yy in ridge:
                pine(d,xx,yy+11,rng.randint(21,58),col,rng=rng)
    if i==0:
        poly(near,(70,308),(210,242),(332,131),(393,134),(470,212),(670,309))
        poly(mid,(204,256),(331,135),(358,139),(273,246))
        for off in [0,13,25,35,46]:
            q=335+off
            line('#e45c39',5,(q,136),(q+off-28,163),(q+off-18,180),(q+off*2-43,227))
            line(light,2,(q,136),(q+off-28,163),(q+off-18,180))
        for j in range(23):disk(near,rng.randrange(323,410),rng.randrange(48,123),rng.randint(9,26))
        line(light,4,(334,133),(393,134))
        for j in range(55):disk(light,rng.randint(252,470),rng.randint(85,207),1)
    if i==1:
        for xx in [58,108,147,671,635,596]:
            pine(d,xx,293,rng.randint(110,209),near,light,rng)
        for xx in [232,308]:
            rect(near,xx,238,xx+62,284)
            poly(near,(xx-8,240),(xx+29,203),(xx+70,240))
            line('#d2edf3',5,(xx-8,240),(xx+29,203),(xx+70,240))
            for dx in [10,27,44]:rect('#ffe698',xx+dx,251,xx+dx+7,262)
    if i==2:
        for x0 in [61,165,269,478,582]:
            rect(near,x0,147,x0+20,284)
            rect(near,x0-5,140,x0+24,151)
            for j in range(8):
                xx=x0+rng.randrange(-4,24)
                line(mid,2,(xx,147),(xx-3,rng.randrange(159,223)))
            for j in range(4):line(haze,1,(x0+2,165+j*25),(x0+11,167+j*25))
            if x0 not in [269,582]:
                d.arc((x0,96,x0+124,224),180,360,fill=near,width=20)
                d.arc((x0,96,x0+124,224),180,360,fill=haze,width=2)
        rect(mid,0,266,W,301)
        for j in range(230):
            xx=rng.randrange(W);yy=rng.randint(267,300)
            line(rng.choice([haze,near]),1,(xx,yy),(xx+rng.randint(3,32),yy))
    if i==3:
        for xx,yy,ww in [(35,114,91),(140,168,96),(477,180,97),(581,139,81)]:
            poly(near,(xx-25,301),(xx+5,yy+27),(xx,yy),(xx+ww,yy),(xx+ww-6,yy+56),(xx+ww+27,301))
            poly(mid,(xx,yy),(xx+ww*.33,yy),(xx+ww*.23,yy+97),(xx+12,yy+125))
            for j in range(4):line(mix(mid,near,.4),2,(xx+3,yy+8+j*18),(xx+ww-5,yy+8+j*18))
        for xx,yy in [(70,226),(629,201),(261,249)]:
            line(floor,9,(xx,299),(xx,yy))
            for sign in [1,-1]:line(floor,6,(xx,yy+33),(xx+sign*13,yy+27),(xx+sign*13,yy+14))
    if i==4:
        for xx,yy,r in [(80,124,48),(164,241,31),(239,195,43),(422,249,32),(565,150,63),(684,221,29)]:
            poly(near,(xx-r,yy),(xx,yy-9),(xx+r,yy),(xx+11,yy+r),(xx-8,yy+r*.55))
            line(light,2,(xx-r,yy),(xx,yy-9),(xx+r,yy))
            poly(mid,(xx-r+10,yy+5),(xx+6,yy+5),(xx+11,yy+r))
            for j in range(3):
                a=xx-10+j*9
                poly('#81b6dc',(a,yy-7),(a+4,yy-rng.randint(14,40)),(a+9,yy-7))
        for j in range(4):d.arc((296-j*8,154-j*4,426+j*8,370),180,360,fill=light,width=2)
    if i==5:
        for xx,yy,r in [(201,165,83),(514,203,59)]:
            poly(near,(xx-33,295),(xx-19,yy),(xx+19,yy),(xx+31,295))
            poly(floor,(xx-32,yy+3),(xx,yy-34),(xx+31,yy+3))
            for j in range(4):
                a=.48+math.pi*j/2
                def pt(u,v):return (xx+u*math.cos(a)-v*math.sin(a),yy+u*math.sin(a)+v*math.cos(a))
                poly(near,pt(12,0),pt(r,0),pt(r,17),pt(21,9))
                for n in range(26,r,9):line(haze,1,pt(n,1),pt(n,11))
            disk(light,xx,yy,5)
            for y in [yy+36,yy+60]:rect(light,xx-4,y,xx+3,y+10)
        for xx in range(0,W,23):rect(near,xx,269,xx+6,302)
        line(near,5,(0,279),(W,279))
    rect(floor,0,302,W,H)
    for xx in range(0,W,4):
        y=rng.randint(297,302)
        line(mix(light,near,.67),2,(xx,304),(xx+3,y),(xx+7,302))
    for j in range(500):
        xx=rng.randrange(W);y=rng.randint(305,405)
        line(mix(floor,haze,rng.uniform(.09,.44)),1,(xx,y),(xx+rng.randint(4,24),y-1))
    tex=np.random.default_rng(i+38).integers(-2,3,(H,W,1))
    return Image.fromarray(np.clip(np.asarray(im)+tex,0,255).astype('uint8'))

if __name__=='__main__':
    for i in range(6):landscape(i).save(ART/f'ground{i+3}.png',optimize=True)
