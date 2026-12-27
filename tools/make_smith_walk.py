# Hình đi 8 hướng của Thợ rèn (gacha_char_01, 2026-12-27). Đầu lấy từ ảnh tham khảo của chủ dự án
# (source/gacha_char_01_8dir.webp), thân vẽ từng ô theo ảnh toàn thân.
# Khung 160x170, 4 cột x 8 hàng: xuống, lên, trái, phải, xuống-trái, xuống-phải, lên-trái, lên-phải. Cột 0, 2 đứng; 1, 3 bước.
# Chạy ở thư mục gốc: python -X utf8 tools/make_smith_walk.py, rồi Godot --headless --path . --import
import numpy as np
from PIL import Image
from collections import deque

R=np.asarray(Image.open('assets/characters/source/gacha_char_01_8dir.webp').convert('RGB')).astype(float)
B=dict(down=(636,133,768,315),right=(866,133,1002,318),up=(1086,133,1216,316),left=(1310,133,1438,318),idle=(612,468,742,650),walk=(828,472,954,655),run=(1064,478,1192,655))
def fit(a,ax):
    best=None
    g=np.abs(np.diff(a,axis=ax)).sum(axis=(1-ax,2)); g=np.r_[0,g]
    n=len(g); cs=np.cumsum(np.r_[0,g])
    for p in np.arange(4.45,4.75,.01):
        for o in np.arange(0,p,.2):
            e=np.arange(o,n,p).round().astype(int); e=e[e<n]
            sc=g[e].mean()/g.mean()
            if best is None or sc>best[0]: best=(sc,p,o)
    return best
out={}
for k,b in B.items():
    a=R[b[1]:b[3],b[0]:b[2]]
    fy,fx=fit(a,0),fit(a,1)
    ey=np.arange(fy[2]-fy[1],a.shape[0]+fy[1],fy[1]); ex=np.arange(fx[2]-fx[1],a.shape[1]+fx[1],fx[1])
    G=[]
    for y0,y1 in zip(ey,ey[1:]):
        row=[]
        for x0,x1 in zip(ex,ex[1:]):
            c=R[int(round(b[1]+y0+1)):int(round(b[1]+y1-1)),int(round(b[0]+x0+1)):int(round(b[0]+x1-1))].reshape(-1,3)
            row.append(np.median(c,axis=0))
        G.append(row)
    G=np.array(G); h,w=G.shape[:2]
    def isbg(c): 
        r,g,bb=c; return r>g+18 and g>bb+8 and r<150 and 45<g<100 and r>78 and r-g<62
    A=np.ones((h,w),bool); q=deque([(y,x) for y in range(h) for x in range(w) if y in(0,h-1) or x in(0,w-1)]); seen=set(q)
    while q:
        y,x=q.popleft()
        if not isbg(G[y,x]) : continue
        A[y,x]=False
        for ny,nx in((y+1,x),(y-1,x),(y,x+1),(y,x-1)):
            if 0<=ny<h and 0<=nx<w and (ny,nx) not in seen: seen.add((ny,nx)); q.append((ny,nx))
    im=Image.fromarray(np.dstack([G.round().astype(np.uint8),A.astype(np.uint8)*255]).astype(np.uint8)); im=im.crop(im.getbbox()); out[k]=im; 

C=dict(k=(30,20,28),w=(246,240,232),W=(200,190,192),v=(58,60,66),V=(88,90,98),d=(42,42,50),r=(206,48,52),R=(150,30,44),g=(134,84,56),G=(92,56,42),b=(150,96,58),y=(230,176,70),Y=(255,220,120),
 a=(152,102,64),A=(112,72,48),p=(66,70,66),P=(48,50,50),s=(196,200,210),S=(134,138,152),o=(134,82,52),O=(92,56,42),n=(250,208,180))
LEG=["....kPppkkppPk....","....kssSkkSssk....","....kooOkkOook....","...kooOOkkOOook...","...kkkkk..kkkkk..."]
LEGA=["....kPppkkssSk....","....kssSkkOook....","....kooOkkOOok....","...kooOOk.kkkk....","...kkkkk.........."]
LEGB=[r[::-1] for r in LEGA]
DOWN=["....kRrrrrrrRk....","..kkwRrrrrrrRwkk..",".kwwkvRrrrrRvkwwk.",".kwWkvvRrrRvvkWwk.","kwwWkvbvrrvbvkWwwk","kwWkkvyvbbvyvkkWwk","knnkkdvvbbvvdkknnk","kggkkbbbYYbbbkkggk","kgGGkAaayyaaAkGGgk",".kGkkaaaaaaaakkGk.","..k.kAaAaaAaAk.k.."]
UP=["....kRRrrrrRRk....","..kkwvRrrrrRvwkk..",".kwwkbvvrRvvbkwwk.",".kwWkvbvrRvbvkWwk.","kwwWkvvbRvbvvkWwwk","kwWkkvvvbbvvvkkWwk","knnkkdvbvvbvdkknnk","kggkkbbbbbbbbkkggk","kgGGkPppppppPkGGgk",".kGkkpppkkpppkkGk.","..k.kPppkkppPk.k.."]
DR=["...kRrrrrrRk....",".kkwRrrrrrrRkk..","kwwkvvRrrrrvkwk.","kwWkvvvRrrvvkWwk","kwWkvbvvrrvbkWwk","kwWkvyvvbbvykWwk","knnkdvvvbbvvknnk","kggkbbbbYYbbkggk","kGgkAaaayyaakGgk",".kGkAaaaaaaakGk.","..kkPAaAaaAakk.."]
DRL=["...kPppkpppk....","...kPssSkssk....","...kOooOkook....","...kOoooOkooOk..","...kkkkkkkkkkk.."]
DRA=["...kPssSkppk....","...kOooOkssk....","...kOOookkook...","....kkkk.kooook.",".........kkkkkk."]
DRB=["...kPppkkssk....","...kPssSkoook...","...kOooOkOOok...","...kOoooOkkkk...","...kkkkkk......."]
UR=["...kRRrrrRRk....",".kkwvRrrrRvkkk..","kwwkvbvrRvvbkwk.","kwWkvvbrRvbvkWwk","kwWkvvvbRbvvkWwk","kwWkvvvvbvvvkWwk","knnkdvvbvbvvknnk","kggkbbbbbbbbkggk","kGgkPpppppPAkGgk",".kGkPppppppAkGk.","..kkPpppkppPkk.."]
SD=["...kRrrrrk....",".kRRrrrrrrk...","kRkvvvvvrrk...",".kkvvvvvvk....","..kvbvvvyk....","..kdvvvvbk....","..kdvvvvvk....","..kbbbbbYk....","..kPAaaaak....","..kPpAaaaak...","..kPppAaaak..."]
SL=["...kPpppak....","...kPpssk.....","...kOooook....","...kOoooook...","...kkkkkkkk..."]
SA=[".kPPkkkppak...","kPPk...kssk...","kOOk...koook..","kOOOk..kooook.",".kkk...kkkkkk."]
SB=[".kppkkkPPAk...","kssk...kSSk...","kook...kOOOk..","koook..kOOOOk.",".kkk...kkkkkk."]
ARM=["kwwwk","kwwWk","kwwWk","kwWWk",".knnk",".kggk","kggGk",".kGGk"]
def draw(im,rows,ox,oy):
    for y,r in enumerate(rows):
        for x,c in enumerate(r):
            if c!='.' and 0<=ox+x<40 and 0<=oy+y<42: im.putpixel((ox+x,oy+y),C[c]+(255,))
def swing(rows,sg):
    """Hai tay vung ngược nhau: đẩy cột tay lên/xuống một ô."""
    n=len(rows[0]); w=4; g=[list(r) for r in rows]
    for cols,dy in((range(0,w),sg),(range(n-w,n),-sg)):
        for x in cols:
            col=[rows[y][x] for y in range(len(rows))]
            for y in range(5,len(rows)):
                s=y-dy; g[y][x]=col[s] if 4<=s<len(rows) else '.'
    # giữ viền thân
    for y in range(5,len(rows)):
        for x in ((w-1),(n-w)): 
            if n==16: g[y][x]=rows[y][x]
    return [''.join(r) for r in g]
def head(k,cut): 
    im=out[k]; return im.crop((0,0,im.width,cut))
H={'down':('down',23,7,2),'up':('up',22,7,2),'right':('right',22,6,2),'dr':('walk',22,7,2),'ur':('up',22,7,2)}
def frame(view,st):
    im=Image.new('RGBA',(40,42),(0,0,0,0))
    if view=='right':
        rows=SD+[SL,SA,SL,SB][st]; w=14; draw(im,rows,13,TOP)
        dx=[[0]*8,[0,0,0,-1,-1,-2,-2,-2],[0]*8,[0,0,0,1,1,2,2,2]][st]
        for i,r in enumerate(ARM): draw(im,[r],13+3+dx[i],TOP+2+i)
    else:
        t={'down':DOWN,'up':UP,'dr':DR,'ur':UR}[view]
        if view in('down','up'): L=[LEG,LEGA,LEG,LEGB][st]
        else: L=[DRL,DRA,DRL,DRB][st]
        if view in('up','ur'): L=[r.replace('s','p').replace('S','P') for r in L]
        t=swing(t,1 if st==1 else -1) if st in(1,3) else t
        w=len(t[0]); draw(im,t+L,20-w//2,TOP)
    k,cut,hx,hy=H[view]; h=head(k,cut)
    for x,y,r in FACE.get(view,()):
        for i,c in enumerate(r):
            if c!='.': h.putpixel((x+i,y),F[c]+(255,))
    im.alpha_composite(h,(hx,TOP-h.height+hy))
    return im
TOP=22
F=dict(k=(46,16,28),e=(116,20,36),E=(206,52,58),w=(255,250,246),n=(255,226,200),N=(244,196,168),q=(214,140,120),R=(150,30,44),D=(96,18,32))
FACE=dict(
 dr=[(13,14,'R.n'),(12,15,'Rkkknnkk'),(12,16,'RwekneeD'),(12,17,'RwEEnnEN'),(12,18,'RnEEnnnN'),(12,19,'RNnnnnnN'),(13,20,'qnnnnq')],
 ur=[(20,15,'nD'),(20,16,'nnD'),(20,17,'nnD'),(20,18,'NnD'),(20,19,'qD')])
def sheet():
    order=[('down',0),('up',0),('right',1),('right',0),('dr',1),('dr',0),('ur',1),('ur',0)]
    return [[(lambda f: f.transpose(0) if fl else f)(frame(v,s)) for s in range(4)] for v,fl in order]

def shadow():
    y, x = np.mgrid[0:170, 0:160]
    o = np.zeros((170, 160, 4), np.uint8)
    d = np.hypot((x + .5 - 80) / 30, (y + .5 - 156) / 8)
    o[..., :3] = (20, 15, 36)
    o[..., 3] = 97 * np.clip((1 - d) / .35, 0, 1)
    return Image.fromarray(o)

sh=Image.new('RGBA',(640,1360))
for r,row in enumerate(sheet()):
    for c,f in enumerate(row):
        fr=shadow(); z=f.resize((160,168),0); b=TOP*4+16*4; fr.alpha_composite(z.crop((0,0,160,min(168,b+4))),(0,158-b)) if 158-b>=0 else fr.alpha_composite(z.crop((0,b-158,160,168)),(0,0)); sh.paste(fr,(c*160,r*170))
sh.save('assets/characters/gacha_char_01/gacha_char_01_walk_sheet_8dir.png')
