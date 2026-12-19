"""Paint equipment once for both the armory labels and the knight's hand."""
from illustration import path, circle, group, ink, gold, raster, knight
from patrol import scout, PALETTES, COMMAND_COLORS, PIVOTS, components
from PIL import Image
from pathlib import Path
import math

ART=Path(__file__).resolve().parents[2]/'build/legacy-preview/art'
ART.mkdir(parents=True,exist_ok=True)
def shape(d,c,w=2):return path(d,c,ink,w)
def line(d,c,w):return path(d,'none',c,w)
def gear(k):
    handle=line('M-9 0H25',ink,10)+line('M-8 0H26','#99513b',6)
    for x in range(-6,13,5):handle+=line(f'M{x} -3l2 6',gold,1.4)
    handle+=circle(-9,0,5,ink)+circle(-9,0,3,gold)
    edge=shape('M8 -13L14 -10 18 0 14 10 8 13 11 0Z',gold)
    if k in (0,8):
        color='#d6eaf5' if k==0 else '#8ac1ff'
        blade=shape('M14 -6L67 -5 82 0 67 5 14 6Z',color)+path('M16 0H79L66 4 16 5Z','#6a8baf')
        if k==8:
            blade+=shape('M21 0L37 -13 36 -6 57 -13 49 -5 74 -8 89 0 54 0 49 7 46 3 29 9Z','#7599fa')
            blade+=line('M17 1L38 -5 35 0 60 -4 54 0 85 0','#efffff',2.6)
        return handle+blade+edge+circle(13,0,3,'#cb443a')
    if k==1:
        knife=handle+shape('M12 -4L55 -6Q48 3 14 6Z','#b4e5df')+edge
        return group(knife,'rotate(14)')+group(knife,'rotate(-14)')
    staff=handle+line('M12 0H72',ink,8)+line('M12 0H72','#bf804a',4)
    if k==2:
        return staff+shape('M51 -10L52 -22Q74 -22 82 -11L70 -6 69 6 82 11Q74 22 52 22L51 10 59 6 59 -6Z','#d9dde3')+shape('M53 -15L73 -10 66 -5V5L73 10 53 15 60 5V-5Z','#55758a')+circle(64,0,4,gold)
    if k==3:
        return staff+line('M63 0H98',ink,8)+line('M64 0H98','#c18c53',4)+shape('M85 0L99 -10 125 0 99 10Z','#f7cea2')+path('M90 0H121L99 8Z','#d16b40')+shape('M85 -3L60 -18 66 -9 59 -7 84 2Z','#bd3647')
    if k==4:
        return staff+shape('M46 -21H74L79 -16V16L74 21H46L41 16V-16Z','#64758b')+shape('M41 -24H79V-15H41Z M41 24H79V15H41Z','#b0c7d8')+shape('M49 0L60 -11 71 0 60 11Z',gold)+circle(60,0,4,ink)
    if k==5:
        return staff+line('M60 0L88 0',gold,5)+shape('M79 8Q97 -19 114 -32Q94 6 52 22L69 2Z','#d2e6ed')+path('M72 5L105 -20 79 9 58 18Z','#659698')+circle(76,0,4,gold)
    if k==6:
        s=line('M-9 0H6L36 39H76',ink,7)+line('M-9 0H6L36 39H76','#a4b8c8',3)
        s+=shape('M32 34H86L92 44H24Z','#ce4430')+shape('M41 35V21L49 15H75L80 21V34Z','#ad372b')
        s+=shape('M45 17H74V23H45Z','#ffb64e')+line('M52 28H71M52 32H71',ink,2)
        for x in (36,80):s+=circle(x,42,9,ink)+circle(x,42,5,'#889598')+circle(x,42,2,gold)
        return s
    if k==7:
        return line('M13 0H102','#147b99',15)+line('M13 0H102','#33e7ff',10)+line('M13 0H102','#ecffff',5)+shape('M-12 -5H15V5H-12Z','#4f697a')+line('M-8 -4V4 M-3 -4V4 M12 -5V5','#cfdee3',2)+circle(6,0,2,'#fd654e')
    if k==9:
        spring=handle+line('M17 0H70',ink,6)+line('M17 0H70','#8b9ba5',3)
        for x in range(18,58,7):
            spring+=line(f'M{x} 6l5 -12',ink,5)+line(f'M{x} 6l5 -12','#c9dae2',2.6)
        spring+=shape('M60 -19H91V19H60Z','#f5b036')
        spring+=shape('M56 -26H95V-15H56Z M56 15H95V26H56Z','#e54647')
        return spring+shape('M78 -13L67 2 75 2 72 13 85 -3 77 -3Z','#fff3ae',1.4)
    if k==10:
        # Telescoping space grabber. The runtime slides the jaws along a luminous tether.
        s=handle+edge+line('M20 0H55',ink,8)+line('M20 0H55','#5bf2d8',4)
        s+=shape('M45 -6L55 -20 78 -26 96 -17 83 -15 71 -18 58 -6Z','#9b80f5')
        s+=shape('M45 6L55 20 78 26 96 17 83 15 71 18 58 6Z','#8567da')
        s+=shape('M42 -9L51 -16 64 -11 70 0 64 11 51 16 42 9Z','#5649aa')
        s+=circle(56,0,10,ink)+circle(56,0,8,'#adff74')+circle(59,0,4,ink)
        s+=circle(58,-2,1.6,'#ffffff')+circle(84,0,8,'#a3fe72')+circle(82,-2,3,'#ffffff')
        return s
    if k==11:
        return (handle+line('M8 0H57','#a4d9ed',7)+shape('M42 0Q43 -14 61 -15L76 -22V22L62 15Q44 14 42 0Z','#499bcc')
            +line('M52 -7L73 -13 M52 7L73 13 M73 -19V19','#bfeffe',3)+circle(81,0,6,'#a9ffff'))
    if k==12:
        disc=''
        for j in range(10):
            disc+=group(shape('M-8 -16L3 -29 9 -14Z','#f68436',1.4),f'translate(42 0) rotate({j*36})')
        return disc+circle(42,0,19,ink)+circle(42,0,17,gold)+circle(42,0,12,'#b04c2c')+circle(42,0,8,'#fff1ae')
    if k==13:
        return handle+shape('M12 -7Q48 -16 78 -3Q62 16 42 21L49 10 24 14 31 5 12 6Z','#b92d4a')+line('M17 -2Q45 -9 71 -3','#ff9896',3)+edge
    if k==14:
        head='M66 -27L73 -12 89 -15 82 -2 94 8 76 12 71 26 61 12 45 16 51 2 40 -8 57 -12Z'
        return staff+shape(head,'#ae7ad8')+circle(67,0,12,'#ffe594')+circle(67,0,7,'#fffbd8')
    if k==15:
        chain=handle
        for j in range(9):
            x=15+10*j
            chain+=line(f'M{x} -3h10v6h-10Z','#b0a9e3',2)
        return chain+shape('M95 -3Q116 -12 116 7Q114 28 82 17L93 8 93 15Q112 16 105 3H94Z','#9672df')
    if k==16:
        return staff+shape('M74 -30Q109 0 74 30L65 26 68 14 60 6 64 -5 59 -12 70 -20Z','#8fadc7')+line('M93 0L64 -5 M91 -4L68 -19 M90 4L69 14 M85 13L72 23','#28384c',2)+circle(92,0,4,gold)
    if k==17:
        return staff+shape('M27 0L15 -22 53 -12 43 -24 77 -16 92 0 77 16 43 24 53 12 15 22Z','#e25734')+shape('M52 0L66 -17 86 -12 96 0 86 12 66 17Z','#4e4057')+line('M66 -10L74 0 68 13 M74 0L88 -4','#ffbd50',3)
    if k==18:
        # A folding fan of pink crystals for the field.
        gem=handle+edge
        for j in range(-2,3):
            ray=shape('M13 0L43 -9 65 0 43 9Z','#d74d9c',1.7)
            ray+=path('M23 0L43 -7 60 0 42 -2Z','#ffd4ee')
            gem+=group(ray,f'rotate({j*24} 13 0)')
        gem+=shape('M16 0L42 -12 79 0 42 12Z','#ff8bcb')
        gem+=path('M42 -10L74 0 42 1 24 0Z','#ffe2f7')
        return gem+circle(20,0,7,ink)+circle(20,0,5,'#ffce62')
    if k==19:
        # A ring of orbiting shards around a comet, independent of its trail.
        z=shape('M1 -22L56 -15 41 0 57 13 4 20 22 8 -3 0 25 -7Z','#633eae')
        z+=path('M8 -17L47 -12 35 -3Z M9 15L45 9 41 3Z','#b89fff')
        z+=circle(60,0,24,ink)+circle(60,0,21,'#8763dc')+circle(60,0,16,'#2c2158')
        for j in range(4):
            z+=group(shape('M54 -20L59 -31 67 -20Z','#dfcbff',1.5),f'rotate({j*90} 60 0)')
        z+=circle(60,0,11,'#8df9a4')+circle(57,-3,5,'#eaffdd')
        return z
    raise ValueError(k)

def cabinet_item(k):
    """Original artwork from 1.3. Shared by the armory and the adult command post."""
    if k==9:
        # Bright, flexible novelty club with a silicone suction base.
        return (shape('M-9 -16Q-2 -20 5 -10Q25 -7 71 -10Q91 -16 97 -1Q98 14 77 12L6 10Q-5 20 -10 17Z','#d35c99')
            +line('M4 6Q32 6 77 8','#913971',4)
            +line('M72 -9Q64 -3 72 9','#7d3060',2)
            +line('M12 -5L57 -6 M78 -6L87 -5','#ffc1db',3))
    if k==10:
        body=shape('M-10 -15Q0 -18 15 -8C34 -19 38 2 65 -9Q80 -16 90 0Q80 16 64 9C40 -2 35 19 14 8Q-1 19 -10 14Z','#7546ba')
        body+=path('M4 5Q31 -8 52 0L80 -6Q58 6 38 6L20 10Z','#a990ef')
        for j in range(5):
            x=12+10*j
            body+=line(f'M{x} -8q-8 8 1 16','#352661',2)
            body+=circle(x,-4,2,'#9dffb4')
        return body+shape('M59 -8L72 -19 69 -10 80 -13 89 -5 76 0Z M58 8L72 20 69 10 81 14 90 5 77 0Z','#b786ee')+circle(84,0,6,'#90ff9c')+circle(85,-2,2,'#f3ffe7')
    raise ValueError(k)

def build():
    atlas=Image.new('RGBA',(256*8,256*3))
    for row in range(3):
        for i in range(8):
            phase=i*math.pi/4
            body=knight(phase,combat=True,stride=math.sin(phase) if row==0 else -.6,duck=row==2)
            transform='translate(64 122) scale(-.25 .25) translate(-272 -444)'
            if row==1:transform+=' rotate(-13 272 444)'
            pic=raster(group(body,transform),128,128,2)
            atlas.paste(pic,(256*i,256*row))
    atlas.save(ART/'cast.png',optimize=True)
    # Sixteen poses per rank in two actions of eight. Split the poses so each dimension stays under 4096 pixels.
    ranks=Image.new('RGBA',(192*16,192*len(PALETTES)))
    command=Image.new('RGBA',(192*16,192*len(COMMAND_COLORS)))
    total=len(PALETTES)+len(COMMAND_COLORS)
    parts=Image.new('RGBA',(160*len(PIVOTS),160*total))
    assert max(*parts.size,*command.size,*ranks.size)<=4096
    for model in range(total):
        sheet,row=(ranks,model) if model<len(PALETTES) else (command,model-len(PALETTES))
        for i in range(16):
            phase=i*math.pi/4
            step=math.sin(phase) if i<8 else 0
            # Hold the windup until frame 5, follow through quickly, recover.
            action=0 if i<8 else [0,-.20,-.36,-.46,-.51,-.37,1,.24][i-8]
            frame=scout(model,phase,step,action)
            transform='translate(64 122) scale(-.414 .414) translate(-100 -230)'
            sheet.paste(raster(group(frame,transform),128,128,1.5),(192*i,192*row))
        for i,(svg,(x,y)) in enumerate(zip(components(model),PIVOTS)):
            transform=f'translate(40 40) scale(-.414 .414) translate({-x} {-y})'
            parts.paste(raster(group(svg,transform),80,80,2),(i*160,model*160))
    ranks.save(ART/'patrol.png',optimize=True)
    parts.save(ART/'parts.png',optimize=True)
    command.save(ART/'command.png',optimize=True)
    build_items()

def build_items():
    strip=Image.new('RGBA',(288,20*176))
    for k in range(20):
        strip.paste(raster(group(gear(k),'translate(16 34)'),144,88,2),(0,k*176))
    strip.save(ART/'gear.png',optimize=True)
    cabinet=Image.new('RGBA',(288,2*176))
    for row in range(2):
        art=group(cabinet_item(9+row),'translate(16 34)')
        cabinet.paste(raster(art,144,88,2),(0,row*176))
    cabinet.save(ART/'cabinet.png',optimize=True)

if __name__=='__main__':build()
