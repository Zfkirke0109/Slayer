"""Modular, fully clothed scout designs for the film, movement atlas and breakaway animation."""
from illustration import path, circle, group, ink, gold
from functools import lru_cache
import math

# Index matches Patrol in watch_model.gd. Shirt, shadow, neckerchief, hat, complexion, hair.
PALETTES = [
    ('#2775d4','#174384','#ffcb36','#194fa1','#f0ac77','#7f3721'),  # Wolf
    ('#2668bb','#183576','#75eddf','#12658a','#ae6541','#352027'),  # Bear
    ('#3488e7','#1c4583','#fa664c','#275282','#fac291','#4c3022'),  # Webelos
    ('#dabc7d','#997546','#65bf58','#a37947','#c9835a','#2d2028'),  # Tenderfoot
    ('#c5a161','#7e573b','#69cef3','#cf513d','#ffc08b','#bf532d'),  # Second Class
    ('#f0c678','#996b46','#f77925','#3d774d','#985639','#251e27'),  # First Class
    ('#66865d','#334f47','#ffca4c','#ad3244','#ed9f6e','#352935'),  # Star
    ('#c3b781','#838052','#e82c47','#315350','#784332','#261d24'),  # Life
    ('#e5bf7e','#af814a','#cc243e','#854935','#e5a06a','#633824'),  # Eagle, Red Ridge
    ('#b1b78b','#747752','#4183e1','#223657','#a16343','#212132'),  # Eagle, Blue Peak
    ('#b74149','#75294a','#ffce54','#d53731','#b96a46','#271f31'),  # Courier
    ('#26bfc7','#24517c','#e6ffed','#fd5e2b','#f1b787','#843b27'),  # Alpine
    ('#2596ae','#17425c','#ffe856','#fe7336','#814333','#2e1d2a'),  # River
    ('#594284','#26213d','#6bf8ec','#473476','#dda171','#432742'),  # Night
    ('#f5f1ca','#454044','#f6af28','#f7b833','#9c603e','#201729'),  # Bee
]
def P(d,c,w=2.7): return path(d,c,ink,w)
def L(d,c=ink,w=2): return path(d,'none',c,w)
def badge(x,y,r,c): return circle(x,y,r+1.5,ink)+circle(x,y,r,c)
def star(x,y,r,c):
    pts=[(x+math.sin(i*math.pi/5)*r*(1 if i%2==0 else .48),
          y-math.cos(i*math.pi/5)*r*(1 if i%2==0 else .48)) for i in range(10)]
    return P('M'+' '.join(f'{a:.1f},{b:.1f}' for a,b in pts)+'Z',c,1.3)

def emblem(k,x,y,s):
    if k in (8,9):
        symbol=P('M-18 -8L-5 -4 0 -9 5 -4 18 -8 15 0 6 4 4 11 0 8 -4 11 -6 4 -15 0Z','#fff2cd',1.8)
        symbol+=path('M-3 -3L3 -3 0 4Z','#e7772b')
    elif k==7:
        symbol=P('M0 10Q-19 -2 -9 -9Q-4 -12 0 -7Q8 -15 12 -6Q14 0 0 10Z','#f4424d',1.6)
    elif k<3:
        symbol=P('M-10 0L-12 -10 -3 -6 3 -6 12 -10 10 1 0 10Z','#ffcf56',1.6)
        symbol+=L('M-6 -1L-4 0 M4 0L6 -1 M-2 4H2',ink,2.8)
    else:
        symbol=star(0,0,12,'#ffe389')
    return group(symbol,f'translate({x} {y}) scale({s})')

def face(k,skin,hair):
    # Short round jaws and larger caps for the Cubs, straighter profiles for the older patrol.
    cub=k<3
    head=P('M64 39Q70 16 109 25L126 47Q128 74 105 84Q79 92 64 74L63 66 57 63 63 56Z' if cub else
           'M68 37Q85 19 116 31L124 62 103 81 81 81 68 72 68 64 60 61 67 54Z',skin)
    head+=P('M63 42Q64 16 104 21Q133 21 126 67L134 72 112 76 106 62 100 55 94 40 84 46 83 39 74 46 74 40Z',hair,2.3)
    if k in (1,5,7,9):
        for j in range(5):
            x=120+4*math.sin(j*.8)
            head+=badge(x,38+j*6,8,hair)
        head+=L('M114 31Q122 33 121 57L115 65',hair,11)
    elif k in (0,4,8):
        head+=path('M105 42L115 50 108 44 114 57 101 42Z','#ffc57a')
    head+=circle(109,59,8,ink)+circle(109,59,6.2,skin)+L('M107 59q4 -3 5 0','#853f37',1.5)
    for x in (75,92):
        head+=circle(x,56,6.2 if cub else 5.3,'#ffefcd')+circle(x-2,56,3.7,ink)+circle(x-3,54.7,.9,'#fff')
    if k in (1,4,9):
        head+=L('M66 54Q76 70 83 54M84 54Q93 70 102 54 M66 53L83 52 102 53 111 50',ink,2.7)
    if k in (0,2,4,6):
        for i in range(3):head+=circle(93+3*i,66-i%2*2,1.3,'#a94f35')
    head+=L('M68 48L79 51 M87 51L99 47',ink,3.3)
    head+=L(['M75 71L86 71','M74 69Q80 74 86 69','M77 71Q81 66 87 70'][k%3],ink,2.1)
    return head

def headwear(k,hat,scarf):
    if k in (0,4,5):
        part=P('M56 40Q64 11 93 10Q127 9 131 43Z',hat)
        part+=P('M57 37Q66 9 95 12L89 37Z',scarf,2)
        part+=P('M34 45Q47 34 76 34L129 37 130 43 85 40Q65 49 34 45Z',hat)
        part+=badge(95,11,4,hat)+emblem(k,75,27,.52)
    elif k in (1,7):
        part=P('M60 40Q64 11 93 12Q125 12 130 42Z',hat)
        part+=P('M58 30L130 31 131 45 58 42Z',scarf)
        part+=L('M71 33v7m9-7v7m28-6v7m10-7v7',hat,2.2)+emblem(k,92,34,.68)
        if k==1: part+=badge(92,11,8,scarf)
    elif k in (2,3,8):
        part=P('M61 39L69 14 90 9 114 13 127 40Z',hat)
        part+=P('M63 26L121 25 125 36 59 38Z',scarf)
        part+=P('M35 44Q53 31 95 35Q126 29 152 43L133 46 89 43 55 47Z',hat)
        part+=emblem(k,91,29,.66)
        if k==2: part+=L('M67 30H78 M103 29H119','#ffec5e',3)
        if k==8: part+=P('M123 29Q125 6 149 4L138 22Z','#fff8d7',1.9)
    else:
        part=P('M56 41Q50 20 89 10Q128 6 137 27L124 42Z',hat)
        part+=P('M57 35L126 31 126 43 55 43Z','#233148')
        part+=L('M67 36L114 34',scarf,2.6)+emblem(k,82,26,.85)
    return part

def prop(k,scarf):
    if k in (0,3,6,8,9):
        z=L('M39 202L36 34',ink,8)+L('M39 202L36 34','#c1864e',4)+badge(36,34,6,gold)
        if k in (8,9):
            z+=P('M34 38L-16 41 -9 58 -16 83 35 78Z',scarf)
            z+=L('M-10 47L31 45 M-10 77L32 72',gold,3)+emblem(k,11,60,1.03)
        if k==6:z+=star(36,33,14,gold)
        if k==0:z+=L('M29 48L41 48 M29 54L41 54',scarf,4)
    elif k in (1,4,7):
        z=L('M39 100L32 151',ink,10)+badge(32,165,23,'#c8d2c9')+badge(32,165,18,'#333d52')
        z+=emblem(k,32,165,.95)
    else:
        z=L('M19 140L36 117 52 140','#c48c49',4)+P('M17 140H53L49 174H21Z','#ffad3c')
        z+=P('M15 140L23 133H48L57 141Z','#544032')+path('M26 166L36 145 44 166Z','#fff3aa')
        z+=L('M19 173H51','#573d2e',6)
    return z

def outfitter(k,head,body,leg):
    """Keep specialist gear attached to its animated limb and breakaway layer."""
    coat,shade,scarf,hat,skin,hair=PALETTES[k]
    if k==10:  # Courier, winged cap, canvas satchel and sealed letters.
        cap=P('M53 39Q61 7 94 9T130 40L78 40 30 50 40 39Z',hat)
        cap+=P('M64 35Q74 5 97 12L96 33Z',scarf)+L('M53 38L125 36',gold,4)
        cap+=P('M103 32L149 5 143 20 135 24 141 25 126 35 131 37 107 41Z','#fff6cd')
        cap+=badge(106,33,7,gold)
        body=P('M113 71L184 90 166 95 172 110 123 89Z',scarf)+body
        body+=P('M73 83L86 84 143 135 132 148Z','#773c37')
        body+=P('M111 120L158 111 166 150 117 157Z','#be6035')
        body+=P('M108 120L158 109 162 128 139 139 112 133Z','#f49844')+badge(138,136,5,gold)
        gear=P('M8 99L47 91 55 120 12 130Z','#f8d597')
        gear+=P('M7 108L60 113 57 144 4 138Z','#fff6ce')+L('M7 109L31 130 58 114')
        gear+=badge(31,128,6,'#dc3541')
        leg+=P('M85 204H108L111 228H63L66 222Z',hat)+L('M68 225H108','#fff3ca',4)
    elif k==11:  # Alpine patrol, tinted goggles and rope coil.
        cap=P('M53 48Q56 14 83 12L98 7Q131 13 134 48L108 42Z',hat)
        cap+=L('M78 15L70 38M109 16L116 40',scarf,5)+P('M47 38L131 33 135 46 49 49Z',shade)
        cap+=badge(84,29,11,shade)+badge(84,29,8,'#fff3a3')
        head+=L('M67 54L125 52',ink,9)
        head+=P('M60 48H106L102 63 90 66 83 60 76 66 62 63Z','#55d4fa')
        head+=L('M68 59L74 51 M92 60L98 51','#e3fbff',3)
        body=P('M105 69Q130 48 150 71L163 151 116 145Z',shade)+body
        for j in range(3):
            coil=f'M{151-6*j} 78c-34 -7 -32 65 0 65s29 -59 0 -65Z'
            body+=L(coil,ink,8)+L(coil,'#ff9343',5)
        body+=P('M141 73L155 73 151 90 139 87Z',hat)+L('M70 127H124',scarf,4)
        gear=L('M27 211L40 60',ink,9)+L('M27 211L40 60','#bde5fb',4)
        gear+=P('M31 60L40 43 50 60 39 91Z',hat)+L('M15 194L39 196',ink,6)
        leg+=P('M85 169H112V212H85Z',shade)+L('M87 179H109 M87 187H109',scarf,4)
    elif k==12:  # River patrol, flotation vest, ring and wood paddle.
        cap=P('M57 42Q50 0 91 17L123 11 138 26 121 41Z','#ecf6dc')
        cap+=P('M55 32L128 29 126 45 55 45Z',shade)+L('M63 37H112',scarf,4)
        cap+=badge(83,30,9,hat)+L('M83 24V35M77 30Q83 42 90 30','#fffae4',2.5)
        ring=circle(139,110,43,ink)+circle(139,110,40,'#ff5926')
        ring+=L('M139 71V149M100 110H178','#fff5c9',13)+badge(139,110,20,shade)
        body=ring+body+P('M65 82L76 84 85 120 110 81 126 74 133 124 123 135 62 134Z',hat)
        body+=L('M66 114L129 114M63 128H125',shade,6)+L('M108 87L95 105','#fffaa3',8)
        gear=L('M48 194L25 49',ink,11)+L('M48 194L25 49','#ecac54',6)+L('M12 53L37 49',ink,8)
        gear+=P('M39 139L57 151 68 203 38 208 27 154Z','#f39830')
        gear+=L('M33 179L59 174 M36 190L61 185',scarf,6)
    elif k==13:  # Night patrol, crescent hood and star lantern.
        cap=P('M51 40Q61 16 99 5L157 15 132 31 146 71 116 82 105 43 79 38 58 51Z',hat)
        cap+=L('M59 41Q83 19 110 37L122 76',scarf,5)
        cap+=circle(95,21,11,gold)+circle(100,17,10,hat)
        head+=P('M65 63L107 65 117 76 81 85 68 76Z',shade)+L('M69 69L101 73',scarf,3)
        body=P('M103 65Q153 68 162 119L186 168 156 159 151 174 112 155Z',hat)+body
        body+=P('M64 85L82 95 115 71 140 91 106 107 101 100 86 116Z',hat)
        body+=star(110,91,10,scarf)+L('M132 111L136 150',scarf,4)
        gear=L('M11 144Q31 94 55 144',gold,5)
        gear+=P('M5 146L32 131 60 146 46 179 18 179Z',shade)+P('M14 148L33 141 50 148 43 172H23Z',scarf)
        gear+=star(33,156,13,'#ffffc3')+badge(33,182,6,gold)
        leg+=P('M86 156H110L109 211H86Z',shade)+L('M86 193H109',scarf,5)
    else:  # Beekeeper, straw hat, netting, honeycomb pack and hive smoker.
        cap=P('M55 39L69 13Q95 3 120 16L135 40Z',hat)+L('M62 25L126 27',ink,6)
        cap+=P('M31 45Q59 27 95 31Q129 27 157 45L126 52 65 46Z',hat)
        cap+=L('M43 42L146 42','#fff5ad',3)
        head+=P('M53 43L132 45 138 86 47 85Z','#302d3880')
        head+=L('M53 46L84 84 M68 45L100 85 M87 45L119 85 M106 45L136 84 M125 45L92 84 M104 45L71 84 M84 45L52 84','#e4e0c5',1.5)
        head+=L('M46 84L139 85',gold,5)
        pack=P('M109 75L151 67 172 90 171 138 124 150Z',shade)
        for x,y in ((143,91),(159,102),(141,112),(158,123),(140,133)):
            pack+=group(P('M0 -11L10 -5 10 5 0 11 -10 5 -10 -5Z',hat,2),f'translate({x} {y})')
        body=pack+body+L('M65 118H122 M64 131H127',shade,7)
        gear=P('M34 119L56 104 60 155 31 147Z','#a65332')+P('M10 102L40 102 45 151 11 154Z','#8fadab')
        gear+=P('M8 105L13 92 -3 77 9 72 38 89 42 104Z',shade)+L('M12 114H39M12 142H40',hat,6)
        leg+=P('M85 155H110V206H85Z',coat)+L('M86 191H109 M86 200H109',shade,5)
    return head,cap,body,leg,gear

@lru_cache(None)
def components(k):
    coat,shade,scarf,hat,skin,hair=PALETTES[k]
    shorts='#172f58' if k<3 else '#364632'
    leg=P('M89 148H110L108 218H87Z',skin)
    leg+=P('M87 150H111L112 178 85 176Z',shorts)
    leg+=P('M86 187H109L108 217 86 217Z','#e2d7ad')+L('M88 193H107',scarf,4)
    leg+=P('M85 209L108 210 111 228 70 228Q67 219 85 209Z','#664338')
    leg+=L('M73 224L109 224 M82 214L90 218 M89 212L97 216','#edb772',1.7)
    back=P('M121 86Q139 78 147 103L130 111 118 95Z',coat)
    back+=P('M131 110L146 104 155 131 139 151 125 140 139 127Z',skin)
    back+=P('M132 132L146 142 141 149 127 139Z','#634734')
    pack=''
    if k in (1,4,7):
        pack=P('M111 78Q161 61 167 92V145L125 150Z','#714b37')
        pack+=P('M130 108L169 103 170 132 133 138Z','#a27844')
        pack+=P('M117 65H158Q177 68 167 87H122Z',shade)+badge(157,76,10,scarf)+badge(157,76,4,coat)
        pack+=L('M146 108v21',ink,5)
    if k in (2,5):
        pack=L('M129 143L137 15',ink,6)+L('M129 143L137 15','#a5814b',3)
        pack+=P('M138 17L191 30 137 48Z',scarf)+emblem(k,151,31,.63)
    body=pack+P('M69 135H130L135 170 105 172 96 161 91 174 59 170Z',shorts)
    body+=P('M81 74H118Q140 75 138 102L132 144 64 144 65 91Z',coat)
    body+=path('M128 84L137 93 131 144 89 144 109 129 121 110Z',shade)
    body+=P('M65 131L132 131 134 142 62 143Z','#63422f')+P('M85 132H101V142H85Z',gold,1.4)
    body+=P('M67 104H87V122H67Z',shade,1.5)+L('M67 104L77 111 87 104',ink,1.4)
    body+=P('M118 74L131 81 92 132 74 130Z','#fff3d0' if k in (8,9) else '#5a4634',1.7)
    for i in range(2 if k<3 else (3 if k<6 else 4)):
        body+=badge(114-i*8,94+i*10,3.35,['#f9ce52','#fc6944','#72dbff','#91cd54'][i])
    body+=P('M67 79L83 89 121 71 110 88 90 98 96 117 84 109 73 117 79 97Z',scarf)
    body+=badge(84,97,4,gold)
    if k in (8,9):body+=L('M72 85L83 93 112 80','#fffae7',2.7)+emblem(k,119,119,.71)
    arm=P('M66 88L78 105 54 133 33 126 34 110 51 112Z',skin)
    arm+=P('M83 89L66 77Q55 77 50 98L68 108Z',coat)+L('M53 94L69 104',scarf,4)
    arm+=emblem(k,67,91,.48)+P('M28 111L39 107 47 115 44 127 30 126 25 121Z',skin)
    head=face(k,skin,hair)
    if k>=10:
        head,cap,body,leg,gear=outfitter(k,head,body,leg)
    else:
        cap,gear=headwear(k,hat,scarf),prop(k,scarf)
    far=group(leg,'translate(16 0)')
    near=group(leg,'translate(-16 0)')
    return head,cap,body,arm,back,near,far,gear

# The live sprite and the eight detached layers share these exact anchors.
PIVOTS=[(95,54),(94,26),(105,120),(54,105),(138,117),(76,192),(108,192),(34,118)]
def scout(k,phase,step=0,action=0):
    head,hat,body,arm,back,near,far,gear=components(k)
    swing=step*{10:39,11:33,12:20,13:24,14:19}.get(k,30 if k<3 else 26)
    legs=group(far,f'rotate({swing} 114 154)')+group(near,f'rotate({-swing} 82 154)')
    head_angle=math.sin(phase)*3.7-action*10
    head_scale='translate(-4 -4) scale(1.05)' if k<3 else ''
    top=group(head+hat,f'rotate({head_angle} 95 75) '+head_scale)
    upper=body+group(back,f'rotate({step*14+action*19} 125 89)')+top
    hand=action*(49 if k in (1,4,7,12) else 32)+math.sin(phase)*4
    upper+=group(gear+arm,f'rotate({hand} 67 90)')
    bounce=math.sin(phase)*1.6-abs(step)*4+action*3
    return legs+group(upper,f'translate(0 {bounce}) rotate({-action*8} 95 140)')
