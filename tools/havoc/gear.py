"""Animation strip anchored at (8,17) in each 72x44 cell."""
from catalog import ART,GAME
from PIL import Image, ImageDraw
from math import sin,cos,tau,pi
import wave,struct,random
im=Image.new('RGBA',(72*6,44*20))
I='#101325';S='#93afbe';W='#fcf6d6';G='#ffbe4e';B='#8b4a30';F='#d44233';M='#50ecce';V='#c18aff'
for row in range(20):
    for t in range(6):
        tile=Image.new('RGBA',(72,44));d=ImageDraw.Draw(tile)
        def r(x,y,u,v,c):d.rectangle((x,y,u,v),c,I)
        def e(x,y,s,c):d.ellipse((x-s,y-s,x+s,y+s),c,I)
        def l(c,w,*p):d.line(p,c,w)
        def p(c,*pts):d.polygon(pts,c,I)
        def star(x,y,c):p(c,(x,y-7),(x+2,y-2),(x+7,y),(x+2,y+2),(x,y+7),(x-2,y+2),(x-7,y),(x-2,y-2))
        def wheel(x,y,s,c):
            for j in range(10):
                a=j*tau/10+t*.31
                l(I,4,(x,y),(x+int((s+2)*cos(a)),y+int((s+2)*sin(a))))
            e(x,y,s,c);e(x,y,s-3,B);e(x,y,4,G);e(x,y,2,I)
        c=[G,F,G,F,S,G,V,G,B,F,M,V,G,V,F,M,G,S,V,F][row]
        if row==0:
            l(I,5,(6,17),(18,17),(30,35));l(S,2,(6,17),(18,17),(30,35))
            r(24,28,54,38,F);r(31,23,47,31,I);r(35,24,44,27,M if t else S)
            l(G,2,(25,32),(53,32))
            for x in [29,50]:wheel(x,38,4,S)
            if t:
                for x in range(4):l(G,1,(19+x*6+t,40),(23+x*6+t,39))
        elif row==1:
            r(3,13,19,20,B);r(25,12,57,21,S);e(56,16,5,S)
            for x in range(29,58):
                if (x+t)%4<2:
                    l(I,2,(x,11),(x,13));l(I,2,(x,20),(x,22))
            l(W,1,(30,15),(55,15));r(12,10,30,24,F);r(17,14,25,21,B)
            r(15,6,27,10,I);r(16,16,24,17,M if t else G)
            if t:e(10-t,10-t,t//2+1,S)
        else:
            r(3,15,44,19,B);l(G,1,(4,16),(43,16))
            for x in [6,10,14,18]:l(I,2,(x,16),(x-1,18))
            x=41;y=17+round(sin(t*tau/6)*2)
            if row in [2,14]:
                r(34,5,49,30,c);r(32,4,51,9,S);r(32,26,51,31,S);star(42,17,W)
                if row==14:l(B,3,(34,9),(48,25),(48,9),(34,25))
            if row==3:
                p(S,(16,14),(49,13),(61,17),(49,21),(16,20));l(W,2,(16,15),(53,15));r(15,9,19,25,G)
                p(F,(14,20),(19,20),(15+t,32),(9+t,28))
            if row==4:
                e(28,18,16,S);e(28,18,13,W);e(28,18,11,S);star(27,y,W)
            if row in [5,15]:
                r(33,8,50,27,B);r(35,10,48,24,c);r(39,4,44,8,G);star(x,y,W)
            if row==6:
                p(W,(18,18),(45,5),(59,6),(53,14),(42,15),(47,17),(32,20));l(V,2,(21,17),(55,8))
            if row in [7,17,18]:wheel(x,y,11,c);star(x,y,W)
            if row==8:wheel(x,y,14,'#dc7d39')
            if row==9:
                for j in range(2):
                    u=8+j*17;v=19-j*7
                    r(u,v,u+17,v+10,S)
                    for b in range(4):r(u+13,v+b*3-1,u+21,v+b*3+2,B)
                    star(u+8,v+5,G)
            if row==10:p(M,(29,17),(42,4),(53,17),(42,31));star(x,y,W)
            if row==11:
                e(x,17,7,G)
                for j in range(3):e(x+int(14*cos(t+j*2)),17+int(12*sin(t+j*2)),3,V)
            if row==12:e(47,17,10,G);e(47,17,6,I);r(16,17,23,26,G)
            if row==13:
                p(G,(33,y+8),(29,y-9),(37,y-2),(43,y-12),(48,y-2),(57,y-9),(53,y+8));star(43,y,V)
            if row==16:
                p(I,(32,17),(39,3),(59,3+t),(54,10),(64,16),(42,18));star(45,10,G)
            if row==19:
                for j in range(3):l(F,3,(22,17+j*3),(54,15))
                e(51,y,9,G);star(51,y,W)
        im.paste(tile,(72*t,44*row))
im.save(ART/'gear.png',optimize=True)
for name,duration in [('whirr',.36),('brake',.22),('ring',1.65),('whip',.26)]:
    rng=random.Random(26)
    with wave.open(str(GAME/'audio'/(name+'.wav')),'wb') as f:
        f.setparams((1,2,22050,0,'NONE','NONE'))
        def sample(j):
            t=j/22050;u=t/duration
            a=tau*t
            if name=='ring':s=(sin(a*440)+.46*sin(a*882)+.19*sin(a*1323))*(1-u)**4
            elif name=='whip':s=(.4*rng.uniform(-1,1)+sin(a*(350-150*u)))*sin(pi*u)**2
            else:
                z=a*(65+(-27*u if name=='brake' else 32*u))
                s=(sin(z)+.4*sin(z*3)+.23*rng.uniform(-1,1))*(1-u)**.3
            return int(13000*s*min(1,u*32))
        f.writeframes(b''.join(struct.pack('<h',sample(j)) for j in range(int(duration*22050))))
