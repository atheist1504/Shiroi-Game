# Ruộng và Dược viên nằm ngang theo ô vuông bản đồ (48x48 và 48x52, 3x3 ô).
import random, sys
from PIL import Image
out=sys.argv[1] if len(sys.argv)>1 else "assets/art_ai"
INK=(38,26,20); W=[(92,72,52),(122,98,70),(150,124,90),(176,150,112)]
SOIL=[(62,38,24),(84,52,32),(106,68,42),(128,84,54)]
def box(im,x0,y0,x1,y1,front):
    p=im.putpixel
    for y in range(y0,y1+1):
        for x in range(x0,x1+1):
            if x in(x0,x1) or y in(y0,y1): c=INK
            elif y>y1-front:                       # mặt trước: ván đứng
                c=W[0] if (x-x0)%7==0 else (W[1] if y<y1-front+3 else W[0] if y>y1-2 else W[1])
                if y==y1-front+1: c=INK
            elif x<x0+4 or x>x1-4 or y<y0+4 or y>y1-front-3: # gờ gỗ trên
                c=W[3] if (y==y0+1 or x==x0+1) else W[2]
            elif x==x0+4 or y==y0+4: c=INK
            else: c=None
            if c: p((x,y),c+(255,))
def soil(im,x0,y0,x1,y1,rnd,rows):
    h=(y1-y0+1)/rows
    for y in range(y0,y1+1):
        k=((y-y0)%h)/h
        for x in range(x0,x1+1):
            i=2 if .15<k<.5 else 1 if k<.75 else 0
            if rnd.random()<.12: i=min(3,i+1)
            im.putpixel((x,y),SOIL[i]+(255,))
rnd=random.Random(5)
f=Image.new('RGBA',(48,46)); box(f,1,1,46,44,7); soil(f,6,6,42,35,rnd,3)
f.save(out+'/farm.png')
G=[(26,62,34),(42,98,48),(66,134,62),(104,168,84)]
FL=[(236,232,214),(178,132,214),(232,190,72)]
def bush(im,cx,by,fl):
    for y in range(11):
        half=[2,4,5,5,5,5,5,5,5,4,2][y]
        for x in range(-half,half+1):
            if y in(0,10) or abs(x)==half: c=G[0]
            else: c=G[3] if (x<0 and y<4) else G[2] if (x<=1 and y<7) else G[1]
            if c!=G[0] and rnd.random()<.12: c=G[1]
            im.putpixel((cx+x,by-10+y),c+(255,))
    for dx,dy in((-2,-8),(2,-6),(-1,-3)):
        for a,b in((0,0),(1,0),(0,1),(1,1)): im.putpixel((cx+dx+a,by+dy+b),fl+(255,))
h=Image.new('RGBA',(48,50)); box(h,1,5,46,48,7); soil(h,6,10,42,39,rnd,3)
for r in range(3):
    for c in range(3): bush(h,12+c*12,18+r*10,FL[r])
h.save(out+'/herb_garden.png')
