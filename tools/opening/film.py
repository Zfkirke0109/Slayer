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

# Stage-space anchors, in order from back to front. The pan stays on the
# camp side of each scout in both shots, even as the camera crosses the scene.
CUT=2.46
FIRE=(610,554)
PATROL=((4,450,400,.91),(3,667,396,.91),(2,275,498,.87),(8,887,485,1.07),
        (0,136,604,.94),(7,1093,603,1.09),(1,852,661,1.04),(6,371,669,1.07))

def project(distant,x,y):
    if distant: return 382+x*.64,137+y*.64
    return x,y

def flicker(t):
    return .76+.12*math.sin(7*t)+.07*math.sin(12*t+1)+.05*math.cos(19*t)

def stones(front):
    shapes=[]
    for i in range(16):
        if (0<i<8)!=front: continue
        a=i*math.tau/16
        x,y=math.cos(a)*94,math.sin(a)*25
        block=path('M-20 5L-17 -5 -8 -11 7 -12 18 -6 20 3 12 10 -9 10Z',
                   ['#6c4c40','#7d5742','#504044'][i%3],'#241d27',2.5)
        block+=path('M-17 -3L-8 -10 6 -11 16 -6 5 -4 -7 -5Z','#c38959' if front else '#a97957')
        block+=path('M-18 3L-9 7 6 5 18 0 12 8 -9 9Z','#483032')
        shapes.append(group(block,f'translate({x} {y}) rotate({6*math.sin(i*17)})'))
    return ''.join(shapes)

def firepit(front):
    if front: return stones(True)
    svg=path('M-118 7Q-111 -28 0 -31Q104 -34 120 7Q115 40 0 42Q-113 40 -118 7Z','#261d23')
    svg+=stones(False)
    for angle in [-10,11]:
        log=path('M-76 -9H75L77 9H-76Z','#74391e','#201d22',3)
        log+=path('M-74 -5H67M-63 3H-27M24 4H52','none','#eb7a2e',3)
        log+=path('M-51 -7L-45 1 -36 -7M26 -6L40 3 46 -5','none','#352326',3)
        for x in [-74,74]:
            log+=circle(x,0,10,'#301e22')+circle(x,0,7,'#d79052')+circle(x,0,4,'#783e2b')
        svg+=group(log,f'rotate({angle})')
    return svg

def embers(t):
    parts=[]
    for i in range(28):
        age=(t*(.28+.019*(i%8))+i*.618034)%1
        x=45*math.sin(13*i)+age*(22+17*math.sin(2*t+i))
        y=-39-age*(142+i%9*8)
        alpha=min(1,age*12,(1-age)*4)
        parts.append(f'<path d="M{x} {y}l{-2*math.sin(i+t)} {2+i%5}" stroke="#ffdb7e" stroke-width="{1.2+i%3*.58}" stroke-linecap="round" opacity="{alpha}"/>')
    return ''.join(parts)

@lru_cache(None)
def pit(front,scale):
    return raster(group(firepit(front),'translate(128 272)'),256,320,scale*2)

def flames(im,t,x,y,s):
    # Composite an antialiased fire in depth order. The shadow, light pool
    # and stones share the same footing as the animated tongues.
    power=flicker(t)
    glow=fireglow[s]
    lit=glow.copy()
    lit.putalpha(glow.getchannel('A').point(lambda a:a*power))
    im.alpha_composite(lit,(round(x-lit.width/2),round(y-lit.height/2-49*s)))
    patch=pit(False,s).copy()
    tongues=[]
    for layer,(scale,color) in enumerate([(1,'#ea4921'),(.78,'#ff8d21'),(.53,'#ffcd43'),(.29,'#fff2a1')]):
        for i in range(-3,4):
            u=7.1*t+1.88*i+.42*layer
            h=scale*(131-21*abs(i)+12*math.sin(u)+10*math.cos(t*11+i))
            w=(25-2*abs(i))*scale
            tip=12*math.sin(u)+8*math.cos(4*t+i)
            bend=10*math.cos(u*.75)
            body=path(f'M{-w} 1 Q{-w*1.45} {-h*.26} {bend-w*.52} {-h*.57} '
                      f'Q{bend+w*.2} {-h*.7} {tip} {-h} '
                      f'C{tip+w*.23} {-h*.59} {w*1.6} {-h*.38} {w} 0 Q0 8 {-w} 1Z',color)
            tongues.append(group(body,f'translate({i*15*scale} {-6+layer})'))
    patch.alpha_composite(raster(group(''.join(tongues)+embers(t),'translate(128 272)'),256,320,s*2))
    patch.alpha_composite(pit(True,s))
    patch=patch.resize((round(256*s),round(320*s)),Image.Resampling.LANCZOS)
    im.alpha_composite(patch,(round(x-128*s),round(y-272*s)))

@lru_cache(maxsize=256)
def patrol(kind,phase,mirror,size):
    art=group(scout(kind,phase*math.tau/48),'translate(25 0)')
    pic=raster(art,248,240,2*size)
    pic=pic.resize((round(248*size),round(240*size)),Image.Resampling.LANCZOS)
    return ImageOps.mirror(pic) if mirror else pic

def layout(t):
    distant=t<CUT
    scale=.64 if distant else 1.
    for j,(kind,cx,cy,size) in enumerate(PATROL):
        x,y=project(distant,cx,cy)
        size*=scale
        mirror=cx<FIRE[0]
        foot=x+(29 if mirror else -29)*size
        footing=(foot-51*size,y-7*size,foot+51*size,y+9*size)
        phase=round(t*(13+j%4)+j*7.7)%48
        pic=patrol(kind,phase,mirror,size)
        yield pic,(round(x-124*size),round(y-229*size)),footing

def campsite(t):
    distant=t<CUT
    scale=.64 if distant else 1.
    im=far_camp.copy() if distant else camp.copy()
    draw=ImageDraw.Draw(im)
    fx,fy=project(distant,*FIRE)
    actors=[]
    for pic,pos,footing in layout(t):
        draw.ellipse(footing,fill='#1d2826')
        actors.append((pic,pos))
    for pic,pos in actors[:4]: im.alpha_composite(pic,pos)
    flames(im,t,fx,fy,1.06*scale)
    for pic,pos in actors[4:]: im.alpha_composite(pic,pos)
    return im


def shot(t):
    if t<CUE:
        im=campsite(t)
        if t<CUT:
            scale=2.16
            guard=ImageOps.mirror(raster(knight(t,question=.55*smooth(.15,2.1,t)),520,520,scale))
            im.alpha_composite(guard,(round(-334+44*smooth(.05,2,t)),-5))
        else:
            crop=30*smooth(CUT,CUE,t)
            im=im.resize((W,H),Image.Resampling.BICUBIC,box=(crop,crop*H/W,W-crop,H-crop*H/W))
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
    shift=round(14*math.sin(t*1.45)+38*smooth(.1,1.9,t)+(58 if t>=CUT else 0))
    im.alpha_composite(bush,(-shift-(185 if CUT<=t<CUE else 0),18))
    im.alpha_composite(right,(shift+(172 if CUT<=t<CUE else 71 if t<CUE else 0),3))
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
fireglow={s:halo(round(486*s),round(377*s),(255,125,24),128) for s in (1.06,1.06*.64)}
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
        sys.exit()
    audio=Path(sys.argv[sys.argv.index('--audio')+1]) if '--audio' in sys.argv else mix(work)
    if '--film-only' not in sys.argv: menu()
    encoding=['-c:a','copy'] if '--audio' in sys.argv else ['-c:a','aac','-b:a','192k']
    cmd=['ffmpeg','-nostdin','-y','-loglevel','error','-f','rawvideo','-pixel_format','rgb24','-video_size','1280x720','-framerate',str(FPS),'-i','pipe:0','-i',str(audio),'-map','0:v:0','-map','1:a:0','-c:v','libx264','-threads','5','-pix_fmt','yuv420p','-crf','17','-preset','fast','-g','100',*encoding,'-movflags','+faststart','-t',str(LENGTH),str(work/'prologue.mp4')]
    with subprocess.Popen(cmd,stdin=subprocess.PIPE) as video:
        for i in range(round(LENGTH*FPS)):
            video.stdin.write(shot(i/FPS).tobytes())
        video.stdin.close()
        if video.wait(): raise RuntimeError('Movie encode failed')

    # Use frame zero of the encoded movie for the Android placeholder.
    import shutil
    output=work/'prologue.mp4'
    raw=subprocess.check_output(['ffmpeg','-v','error','-i',str(output),'-frames:v','1','-pix_fmt','rgb24','-f','rawvideo','-'])
    Image.frombytes('RGB',(W,H),raw).save(DRAW/'scout_first.webp',lossless=True)
    shutil.copyfile(output,MOVIE)
