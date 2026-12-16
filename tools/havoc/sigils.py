"""Small hand-drawn masks for the animated boss specials. Row order follows ARTS."""
from PIL import Image, ImageDraw
from catalog import ART
from math import cos, sin, tau

def render():
    strip = Image.new('RGBA',(32*29,32))
    for i in range(29):
        tile=Image.new('RGBA',(32,32))
        pen=ImageDraw.Draw(tile)
        def line(*points,w=2):
            pen.line(points,'white',w,joint='curve')
        def oval(x,y,r,ry=None):
            ry=ry or r
            pen.ellipse((x-r,y-ry,x+r,y+ry),outline='white',width=2)
        def spoke(n,r=13,inner=0):
            for j in range(n):
                a=j*tau/n
                line((16+cos(a)*inner,16+sin(a)*inner),(16+cos(a)*r,16+sin(a)*r))
        if i in (0,28):
            line((4,23),(8,18),(9,10),(13,6),(19,6),(23,10),(24,18),(28,23),(4,23))
            oval(16,4,2)
            oval(16,26,3)
            if i==28:
                line((2,10),(2,17));line((29,10),(29,17));line((12,15),(16,9),(20,15),(16,21),(12,15))
        elif i==1:
            line((2,25),(12,4),(16,13),(22,8),(30,25),(18,25),(21,19),(13,21),(15,15),(9,25),(2,25))
        elif i==2:
            line((3,4),(12,10),(20,10),(29,4),(25,19),(16,28),(7,19),(3,4))
            line((8,15),(14,19));line((24,15),(18,19));oval(16,24,2)
        elif i==3:
            oval(16,16,9); spoke(8,14,8); line((11,17),(16,11),(20,17),(16,21),(11,17))
        elif i==4:
            line((2,26),(16,4),(30,26),(2,26));line((9,16),(13,19),(17,14),(21,19),(23,16))
        elif i==5:
            for y in (13,23): oval(16,y,12,4)
            for x in (4,16,28): line((x,13),(x,23))
            line((5,2),(14,13));line((26,2),(19,12))
        elif i==6:
            line((1,24),(7,20),(13,10),(19,6),(26,6),(30,10),(22,10),(17,15),(19,20),(28,24),(1,24))
            line((8,24),(13,20))
        elif i==7:
            line((18,2),(6,18),(15,17),(12,30),(26,11),(17,13),(18,2),w=3)
        elif i==8:
            spoke(6,14); oval(16,16,6)
            for x in (5,27): line((x,12),(x+(4 if x<16 else -4),16),(x,20))
        elif i==9:
            oval(16,16,8);oval(16,16,4);spoke(12,14,10)
        elif i==10:
            for j in (8,16,24): oval(j,j,6)
        elif i==11:
            for x,y in [(8,21),(16,29),(24,22)]:line((x-4,5),(x+4,5),(x,y),(x-4,5))
        elif i==12:
            line((9,22),(9,7),(24,3),(24,19));oval(6,23,4,3);oval(21,20,4,3)
        elif i==13:
            pen.rectangle((5,11,27,27),outline='white',width=2)
            line((16,10),(16,27));line((3,16),(29,16));oval(11,7,5,4);oval(21,7,5,4)
        elif i==14:
            for x in range(4,29,6): line((x,9),(x,19),(16,19));oval(x,5,1,2)
            line((16,14),(16,26));line((9,27),(23,27))
        elif i==15:
            line((16,3),(16,9));line((6,9),(26,9),(25,20),(16,29),(7,20),(6,9));line((11,14),(20,14),(14,20))
        elif i in (16,24):
            line((8,27),(4,18),(10,10),(12,16),(18,3),(26,18),(23,26),(8,27))
            if i==24:line((12,26),(16,16),(20,26))
            else:line((2,29),(30,29))
        elif i==17:
            for x in (9,23):oval(x,16,6,12)
            line((6,18),(12,12));line((20,18),(26,12))
        elif i==18:
            oval(16,16,13);line((16,6),(16,16),(24,20));spoke(4,13,11)
        elif i==19:
            oval(10,22,7);line((5,17),(20,2));line((11,15),(26,1));line((16,23),(30,8))
        elif i==20:
            line((5,4),(27,4),(24,14),(16,19),(8,14),(5,4));line((16,19),(16,27));line((8,27),(24,27));line((7,10),(25,10))
        elif i==21:
            for x in range(5,30,7): line((x,5),(x,27))
            for y in (9,19): line((2,y),(29,y))
        elif i==22:
            oval(16,16,8)
            for x in (4,28):line((x,4),(x,27))
            line((1,4),(1,11),(7,11),(7,4))
        elif i==23:
            oval(16,16,13);oval(16,16,6,13);oval(16,16,13,5)
        elif i==25:
            oval(16,16,11);pen.ellipse((9,1,32,23),fill=(0,0,0,0));oval(19,10,7)
        elif i==26:
            line((3,7),(10,14),(16,4),(22,14),(29,7),(25,25),(7,25),(3,7));line((7,20),(25,20))
        elif i==27:
            line((4,27),(21,6),(28,4),(25,14),(5,25));line((4,29),(26,29));line((11,16),(22,16))
        assert tile.getbbox()
        strip.paste(tile,(i*32,0))
    strip.save(ART/'sigils.png',optimize=True)

if __name__=='__main__':
    render()
