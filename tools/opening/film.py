"""Rebuild the illustrated prologue, camp cover and menu with Python, librsvg and FFmpeg."""
from pathlib import Path
from functools import lru_cache
import math, random, subprocess, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps
import numpy as np
from illustration import forest, raster, knight, group, path, circle
from patrol import scout
from mix import CUE, LENGTH, ROOT, mix

W,H=1280,720
FPS=50
RES=ROOT/'android/app/src/main/res'
DRAW=RES/'drawable-nodpi'
MOVIE=RES/'raw/scout_opening.mp4'
def smooth(a,b,t):
    u=max(0,min(1,(t-a)/(b-a)))
    return u*u*(3-2*u)

def leaves(seed):
    rng=random.Random(seed)
    parts=[]
    for x,y,angle,scale in [(25,685,-49,1.4),(5,595,-54,1.28),(25,405,-17,1),(300,770,-24,1),(145,765,-56,1.32),(425,778,-23,.85),(570,792,-34,.77),(55,122,46,.95),(-65,376,-55,1.14)]:
        branch=path('M0 0Q71 -28 189 8','none','#0a1821',7)
        for j in range(10):
            dx=j*18;dy=-11*math.sin(math.pi*j/10)
            for side in (1,-1):
                shade=rng.choice(['#10282a','#153331','#22433b','#0d2428'])
                leaf=path('M0 0Q11 -38 68 -42 Q56 -4 0 0Z',shade,'#091c22',1.6)
                leaf+=path('M0 0Q31 -13 58 -36 Q21 -23 0 0Z','#335447')
                branch+=group(leaf,f'translate({dx} {dy}) scale(1 {side}) rotate({rng.randrange(-28,20)})')
        parts.append(group(branch,f'translate({x} {y}) rotate({angle}) scale({scale})'))
    return raster(''.join(parts),W,H).filter(ImageFilter.GaussianBlur(1.15))

def halo(w,h,rgb,opacity):
    y,x=np.ogrid[-1:1:h*1j,-1:1:w*1j]
    mask=np.exp(-4.2*(y**2+x**2))
    im=Image.new('RGBA',(w,h),rgb)
    im.putalpha(Image.fromarray((mask*opacity).astype('uint8')))
    return im

def tent(x,y,scale):
    body=path('M-135 0L-52 -111 72 -126 153 -10 38 8Z','#755340','#20232a',4)
    body+=path('M-135 0L-52 -111 38 8Z','#c98853','#342d2b',3)
    body+=path('M-98 2L-52 -85 -5 5Z','#2a272a')
    body+=path('M-99 0L-52 -85 -71 -1Z','#f0b369')
    body+=path('M-165 5L-52 -116 72 -128 179 0M-52 -122L-52 -109','none','#cfac76',2)
    return group(body,f'translate({x} {y}) scale({scale})')

def background():
    bg=forest()
    dark=Image.new('RGBA',(W,H),(6,15,32,83))
    bg.alpha_composite(dark)
    bg.alpha_composite(raster(tent(196,480,.96)+tent(1070,465,.83),W,H))
    bg.alpha_composite(halo(1040,375,(242,123,40),138),(120,373))
    return bg

def flames(im,t,x,y,s):
    d=ImageDraw.Draw(im)
    def xy(a,b):return x+s*a,y+s*b
    for i in range(15):
        a=i*math.tau/15;cx,cy=xy(math.cos(a)*95,math.sin(a)*22)
        d.ellipse((cx-16*s,cy-10*s,cx+16*s,cy+9*s),fill=['#6b493b','#88614a','#584139'][i%3],outline='#2c2529',width=2)
    for a in (1,-1):
        d.line([xy(-70,8*a),xy(70,-8*a)],'#42262a',int(19*s))
        d.line([xy(-70,8*a-4),xy(70,-8*a-4)],'#b35e31',int(4*s))
    for i in range(7):
        dx=(i-3)*15; h=125-abs(i-3)*18+15*math.sin(t*6+i*1.37)
        drift=12*math.sin(t*5+i*.83)
        for fraction,color in [(1,'#f16b27'),(.74,'#ffac2f'),(.44,'#ffe995')]:
            q=h*fraction
            d.polygon([xy(dx-23*fraction,-4),xy(dx-19*fraction,-q*.37),xy(dx+drift,-q*.73),xy(dx+drift*.35-4,-q),xy(dx+17*fraction,-q*.53),xy(dx+22*fraction,-q*.25),xy(dx+13*fraction,0)],color)
    for i in range(38):
        f=(t*(.26+.029*(i%7))+i*.614)%1
        px,py=xy(55*math.sin(i*21)+27*f*math.sin(t+i*5)+36*f,-46-f*226)
        d.line((px,py,px-2*s,py+4*s),'#ffe68c' if f<.58 else '#dc8241',max(1,round(3*s*(1-f))))
    im.alpha_composite(glow,(round(x-glow.width/2),round(y-glow.height/2-50*s)))

@lru_cache(maxsize=120)
def patrol(kind,phase,mirror):
    pic=raster(group(scout(kind,phase*math.tau/16),'translate(25 0)'),248,240,1.5)
    return ImageOps.mirror(pic) if mirror else pic

def campsite(t):
    distant=t<2.46
    im=far_camp.copy() if distant else camp.copy()
    d=ImageDraw.Draw(im)
    cast=[(4,516,480,.98),(3,707,483,.98),(2,371,541,.91),(8,895,530,1.23),
          (0,219,605,1.00),(7,1067,623,1.22),(1,800,667,1.05),(6,470,687,1.12)]
    for j,(kind,x,y,size) in enumerate(cast):
        if distant:
            x,y,size=round(382+x*.64),round(137+y*.64),size*.64
        d.ellipse((x-60*size,y-11,x+64*size,y+7),fill='#22302b')
        pic=patrol(kind,int(t*5+j*2.7)%16,x<630)
        pic=pic.resize((round(248*size),round(240*size)),Image.Resampling.BILINEAR)
        im.alpha_composite(pic,(int(x-124*size),int(y-229*size)))
    if distant: flames(im,t,770,511,.76)
    else: flames(im,t,607,584,1.13)
    return im

def shot(t):
    if t<CUE:
        im=campsite(t)
        if t<2.46:
            scale=2.16
            guard=ImageOps.mirror(raster(knight(t,question=.55*smooth(.15,2.1,t)),520,520,scale))
            im.alpha_composite(guard,(round(-334+44*smooth(.05,2,t)),-5))
        else:
            crop=round(30*smooth(2.46,7,t))
            im=im.crop((crop,crop//2,W-crop,H-crop//2)).resize((W,H),Image.Resampling.BILINEAR)
    else:
        im=woods.copy()
        ext=smooth(CUE,CUE+1.29,t)
        turn=smooth(CUE+1.30,CUE+2.22,t)
        q=1-smooth(CUE,CUE+.83,t)
        scale=1.78+.09*smooth(CUE,LENGTH,t)
        hero=raster(knight(t,.3*math.sin(t*23)*(t<9.36),q,ext,turn),520,520,scale)
        im.alpha_composite(hero,(round(693-273*scale),round(78-43*scale)))
        im.alpha_composite(edgeglow,(-290,216))
        for i in range(28):
            f=(t*.23+i*.3341)%1
            x=120+(i*217)%950+23*math.sin(t+i)
            y=720-f*500
            ImageDraw.Draw(im).ellipse((x,y,x+2,y+3),'#ffd387')
    shift=round(14*math.sin(t*1.45)+38*smooth(.1,1.9,t)+(58 if t>=2.46 else 0))
    im.alpha_composite(bush,(-shift,18))
    im.alpha_composite(right,(shift,3))
    im.alpha_composite(shadow)
    return im.convert('RGB')

def menu():
    im=woods.copy()
    hero=raster(knight(1.8,0,.16,1,1),520,520,1.53)
    im.alpha_composite(hero,(537,2))
    shade=Image.new('RGBA',(W,H),(8,18,28))
    shade.putalpha(Image.fromarray(np.tile(np.clip((860-np.arange(W))*.49,0,227).astype('uint8'),(H,1))))
    im.alpha_composite(shade)
    pen=ImageDraw.Draw(im)
    font='/usr/share/fonts/truetype/dejavu/DejaVuSerifCondensed-Bold.ttf'
    for line,size,y,c in [('BOY SCOUT',89,149,'#fbefd0'),('SLAYER',136,243,'#ffb563')]:
        pen.text((83,y+6),line,font=ImageFont.truetype(font,size),anchor='lt',fill='#743f32',stroke_width=1)
        pen.text((83,y),line,font=ImageFont.truetype(font,size),anchor='lt',fill=c,stroke_width=1)
    pen.line((91,403,682,403),fill='#c29965',width=2)
    for file in [DRAW/'poster.webp',ROOT/'game/art/poster.webp']:
        im.convert('RGB').save(file,quality=92)
    icon=Image.new('RGBA',(192,192),'#9c4b36')
    icon.alpha_composite(raster(knight(0),520,520,1.31),(-245,-94))
    icon.convert('RGB').save(DRAW/'camp_mark.png')

camp=background()
far_camp=forest()
far_camp.alpha_composite(Image.new('RGBA',(W,H),(6,15,32,83)))
far_camp.alpha_composite(raster(tent(484,458,.61)+tent(1069,444,.55),W,H))
far_camp.alpha_composite(halo(720,246,(242,123,40),146),(410,375))
woods=forest().filter(ImageFilter.GaussianBlur(2.1))
woods.alpha_composite(Image.new('RGBA',(W,H),(9,21,33,56)))
bush=leaves(82)
right=ImageOps.mirror(leaves(11))
glow=halo(412,370,(255,127,22),92)
edgeglow=halo(1130,640,(255,126,50),55)
shadow=Image.new('RGBA',(W,H),(4,9,19))
y,x=np.ogrid[-1:1:H*1j,-1:1:W*1j]
shadow.putalpha(Image.fromarray(np.clip((x*x+y*y)**2*45,0,165).astype('uint8')))

if __name__=='__main__':
    work=Path(sys.argv[1])
    if '--check' in sys.argv:
        board=Image.new('RGB',(1200,3*337))
        for i,t in enumerate([1,4,7.02,7.86,8.68,9.7]):
            board.paste(shot(t).resize((600,337)),(i%2*600,i//2*337))
        board.save(work/'review.jpg',quality=93)
        menu()
        sys.exit()
    audio=mix(work)
    menu()
    shot(0).resize((960,540)).save(DRAW/'scout_first.webp',quality=90)
    cmd=['ffmpeg','-nostdin','-y','-loglevel','error','-f','rawvideo','-pixel_format','rgb24','-video_size','1280x720','-framerate',str(FPS),'-i','pipe:0','-i',str(audio),'-c:v','libx264','-threads','5','-pix_fmt','yuv420p','-crf','19','-preset','fast','-g','100','-c:a','aac','-b:a','192k','-movflags','+faststart','-t',str(LENGTH),str(MOVIE)]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as video:
        for i in range(math.ceil(LENGTH*FPS)):
            video.stdin.write(shot(i/FPS).tobytes())
        video.stdin.close()
        if video.wait(): raise RuntimeError('Movie encode failed')
