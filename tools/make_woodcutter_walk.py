# Hình đi 8 hướng của Tiều phu (gacha_char_03, 2026-12-27). Đầu lấy từ ảnh thiết kế của chủ dự án
# (source/gacha_char_03_8dir.webp), mắt, nơ và thân vẽ từng ô theo ảnh toàn thân.
# Khung 160x170, 4 cột x 8 hàng: xuống, lên, trái, phải, xuống-trái, xuống-phải, lên-trái, lên-phải. Cột 0, 2 đứng; 1, 3 bước.
# Chạy ở thư mục gốc: python -X utf8 tools/make_woodcutter_walk.py, rồi Godot --headless --path . --import
import sys
import numpy as np
from PIL import Image
from collections import deque
OUT=sys.argv[1] if len(sys.argv)>1 else 'assets/characters/gacha_char_03/gacha_char_03_walk_sheet_8dir.png'
R=np.asarray(Image.open('assets/characters/source/gacha_char_03_8dir.webp').convert('RGB')).astype(float)
B=dict(down=(632,122,766,310),up=(1080,122,1212,310),left=(1310,122,1460,310),idle=(566,440,734,642))
def fit(a,ax):
    g=np.abs(np.diff(a,axis=ax)).sum(axis=(1-ax,2));g=np.r_[0,g];n=len(g);best=None
    for p in np.arange(3.9,4.08,.01):
        for o in np.arange(0,p,.2):
            e=np.arange(o,n,p).round().astype(int);e=e[e<n];sc=g[e].mean()/g.mean()
            if best is None or sc>best[0]:best=(sc,p,o)
    return best
outs={}
for k,b in B.items():
    a=R[b[1]:b[3],b[0]:b[2]];fy,fx=fit(a,0),fit(a,1)
    G=[]
    ys=np.arange(fy[2],a.shape[0]-1,fy[1]);xs=np.arange(fx[2],a.shape[1]-1,fx[1])
    for y in ys:
        G.append([np.median(a[int(round(y+.8)):max(int(round(y+fy[1]-.8)),int(round(y+.8))+1),int(round(x+.8)):max(int(round(x+fx[1]-.8)),int(round(x+.8))+1)].reshape(-1,3),axis=0) for x in xs])
    G=np.array(G);h,w=G.shape[:2]
    def isbg(c):
        r,g,u=c;return 58<r<150 and r>g+15 and g>u+8 and r-g<58
    A=np.ones((h,w),bool);q=deque([(y,x) for y in range(h) for x in range(w) if y in(0,h-1) or x in(0,w-1)]);seen=set(q)
    while q:
        y,x=q.popleft()
        if not isbg(G[y,x]):continue
        A[y,x]=0
        for d,e in((y+1,x),(y-1,x),(y,x+1),(y,x-1)):
            if 0<=d<h and 0<=e<w and (d,e) not in seen:seen.add((d,e));q.append((d,e))
    # giu mang lon nhat
    best=[];vis=np.zeros((h,w),bool)
    for y in range(h):
        for x in range(w):
            if A[y,x] and not vis[y,x]:
                st=[(y,x)];vis[y,x]=1;c=[]
                while st:
                    j,i=st.pop();c.append((j,i))
                    for d in(-1,0,1):
                        for e in(-1,0,1):
                            v,u=j+d,i+e
                            if 0<=v<h and 0<=u<w and A[v,u] and not vis[v,u]:vis[v,u]=1;st.append((v,u))
                if len(c)>len(best):best=c
    A[:]=0
    for j,i in best:A[j,i]=1
    im=Image.fromarray(np.dstack([G,A*255.]).astype('uint8'));im=im.crop(im.getbbox());outs[k]=im;

# --- Màu ---
C=dict(k=(32,20,28),g=(82,140,78),G=(44,88,62),l=(122,178,98),y=(222,192,108),w=(252,246,238),W=(208,194,204),b=(146,90,58),B=(100,58,42),h=(184,124,76),
 n=(255,228,208),N=(244,188,164),p=(84,76,86),P=(58,52,62),c=(250,236,214),C=(206,184,166),j=(120,226,176),o=(234,182,84),
 q=(198,228,156),Q=(126,168,118),D=(96,40,28),a=(196,110,44),A=(250,190,92),r=(250,160,146),m=(190,86,78),
 t=(222,76,78),T=(182,46,60),u=(130,30,48),f=(244,240,236),F=(176,166,170))
def put(im,x,y,c):
    if 0<=x<im.width and 0<=y<im.height:im.putpixel((x,y),C[c]+(255,))
def draw(im,rows,ox,oy):
    for j,r in enumerate(rows):
        for i,c in enumerate(r):
            if c!='.':put(im,ox+i,oy+j,c)
def line(im,x0,y0,x1,y1,c,th=1):
    n=max(abs(x1-x0),abs(y1-y0))
    for s in range(n+1):
        x=round(x0+(x1-x0)*s/n);y=round(y0+(y1-y0)*s/n)
        for i in range(th):put(im,x+i,y,c)

# --- Đầu ---
def bright(im):
    a=np.array(im).astype(float);r,g,b=a[...,0],a[...,1],a[...,2]
    hair=(r>g*1.7)&(r>70);a[hair,:3]*=(1.24,1.3,1.26)
    dark=(r+g+b<130);a[dark,:3]=a[dark,:3]*.5+np.array(C['k'])*.5
    skin=(r>190)&(g>140);a[skin,:3]=a[skin,:3]*.4+np.array(C['n'])*.6
    return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def erase(im,cond):
    for y in range(im.height):
        for x in range(im.width):
            if cond(x,y):im.putpixel((x,y),(0,0,0,0))
def isred(im,x,y):
    r,g,b,a=im.getpixel((x,y));return a and r>g*1.45
def seal(im):
    """Khép viền ngoài cho những ô tóc còn hở."""
    s=im.copy()
    for y in range(im.height):
        for x in range(im.width):
            if s.getpixel((x,y))[3]:continue
            for d,e in((0,1),(0,-1),(1,0),(-1,0)):
                if 0<=x+d<im.width and 0<=y+e<im.height:
                    r,g,b,a=s.getpixel((x+d,y+e))
                    if a and r+g+b>190:put(im,x,y,'k');break
PAD=6
def base(k,flip=False):
    s=bright(outs[k]);s=s.transpose(0) if flip else s
    im=Image.new('RGBA',(s.width+2*PAD,s.height+PAD));im.paste(s,(PAD,PAD));return im
def crop(k,cut,keep,flip=False):
    im=base(k,flip);erase(im,lambda x,y:y-PAD>=cut or not keep(x-PAD,y-PAD));return im
def face(im,rows,x,y):draw(im,rows,x+PAD,y+PAD)
def bow(im,x0,y0,x1,y1):
    """Nơ buộc tóc: dải chéo hai lớp, viền sẫm, thêm hai đuôi dải."""
    X0,Y0,X1,Y1=x0+PAD,y0+PAD,x1+PAD,y1+PAD
    for d,e in((-1,0),(2,0),(0,-1),(0,1),(1,-1),(1,1)):line(im,X0+d,Y0+e,X1+d,Y1+e,'k')
    line(im,X0,Y0,X1,Y1,'q',2);line(im,X0+1,Y0,X1+1,Y1,'Q')
    mx,my=(X0+X1)//2,(Y0+Y1)//2
    draw(im,['kk..','qqk.','qQqk','kqQk','.kk.'],X1-1,Y1-3)
    draw(im,['.kk.','kqqk','kQqq','.kk.'],X0-3,Y0-1)
    draw(im,['..kqQk','.kqQk.','.kqQk.','kqQk..','kqk...','.k....'],X0-4,Y0+2)
def tail():
    im=crop('idle',24,lambda x,y:x<=11 and not(x>=8 and y>=20));return im
Hd=crop('down',24,lambda x,y:x>=6 and not(x<9 and y<3) and not(x<8 and y>=21))
erase(Hd,lambda x,y:y-PAD>=22 and not isred(Hd,x,y))
hd=Image.new('RGBA',(Hd.width+8,Hd.height));hd.alpha_composite(tail().crop((0,0,Hd.width+8,Hd.height)),(1,0));hd.alpha_composite(Hd,(6,0))
# trong hd: đầu lệch phải 6 ô
face(hd,['kkkn....nkkk','kwDDnnnnDDwk','nwfDnnnnfDwn','nwaannnnaawn','nnAAnnnnAAnn','nrrnnnnnnrrn','.nnnnmmnnnn.','...nnnnnn...'],16,15)
bow(hd,11,6,15,2);seal(hd)
Hr=crop('left',24,lambda x,y:not(6<=x<=14 and y>=20) and not(x>=14 and y>=22 and x<20),True)
erase(Hr,lambda x,y:y-PAD>=22 and not isred(Hr,x,y))
hu=Hr.copy()
face(Hr,['.kkkk.','nkDDwn','nnfDwn','nnaawn','nnAAnn','nrrnnn','.nnnmm','.nnnn.'],22,15)
bow(Hr,11,6,15,2);seal(Hr)
# nhìn chéo sau lưng: đầu nghiêng, phủ tóc lên mặt
back=bright(outs['up'])
for y in range(8,26):
    for x in range(20,33):
        if x+PAD>=hu.width or y+PAD>=hu.height or not hu.getpixel((x+PAD,y+PAD))[3]:continue
        red=isred(hu,x+PAD,y+PAD)
        if (y>=11 and x<29) or not red and y>=11:
            q=(x-4,min(y-1,21));cc=back.getpixel(q)
            if cc[3] and cc[0]>cc[1]*1.45:hu.putpixel((x+PAD,y+PAD),cc)
            else:put(hu,x+PAD,y+PAD,'u' if y>18 else 'T')
for x in range(20,30):          # đuôi tóc phía dưới: răng nhọn, viền sẫm
    d=(0,1,2,1,0,1,2,1,0,0)[x-20]
    for y in range(22,22+d):put(hu,x+PAD,y+PAD,'u')
    put(hu,x+PAD,22+d+PAD,'k')
bow(hu,11,6,15,2);seal(hu)
Hq=crop('idle',27,lambda x,y:not(8<=x<=15 and y>=21) and not(x<17 and y>=23))
erase(Hq,lambda x,y:y-PAD>=25 and not isred(Hq,x,y))
face(Hq,['kkkn....nkk','wDDnnnnDDwk','wfDnnnnfDwk','waannnnaawk','nAAnnnnAAnk','rrnmmnnrrn.','nnnnnnnnn..'],21,18)
bow(Hq,13,7,17,3);seal(Hq)
Hu=base('up');erase(Hu,lambda x,y:y-PAD>=28 or (y-PAD>=19 and not(isred(Hu,x,y) and (y-PAD<22 or 9<x-PAD<18))) or (y-PAD>=22 and x-PAD>=18))
draw(Hu,['.kk....kk.','kqqkkkkqqk','kQqqqqqqQk','kqQkqqkQqk','.kkqkkqkk.','..kQk.kQk.','..kqk.kqk.','...k...k..'],9+PAD,0+PAD)
seal(Hu)

# --- Thân ---
DOWN=["....kkggllkwwkllggkk....","...kggllggGjjGggllggk...","..kGggggGGkjjkGGggggGk..","..kkGGGGkwwbbwwkGGGGkk..",".kwwkkkkwwWbbWwwkkkkwwk.",".kwwWkGkwwWwwbbwkGkWwwk.",
"kGwwWkGkwwWwwWbbkGkWwwGk","kGbbBkGkbbboobbbkGkBbbGk","kGbbBkGkBBBooBBBkGkBbbGk","kgnnNkGkwwwWWwhhkGkNnngk","kgknkGGkwwWkkWhBkGGknkgk","kyggGGk..........kGGggyk",".kyyyk............kyyyk.","..kkk..............kkk.."]
DR=["....kkggllkwwklggk....","...kggllggGjjGgllgk...","..kGggggGGkjjkGgggGk..","..kGGGGGkwwbbwwkGGkk..",".kGgkwwwkwWbbWwkwwWk..",".kGgkwwWkwwWwbbkwwWk..","kGggkwwWkwwWwwbkwwWk..",
"kGgGkbbBkbbooobkbbBk..","kGgGkbbBkBBooBBkbbBk..","kgggGknnkwwwWwhhknnk..","kyggGkkkkwwWkWhBkkkk..",".kyygGk...............","..kkyyk...............","....kk................"]
SIDE=[".....kkggllgggk.....","....kgglllgggjk.....","...kGgggggggGkk.....","..kGggGGGGGGwwk.....","..kGgGkGGGGwwwk.....",".kGggGkGGGwwbwk.....",".kGgGkkGGGwwwbk.....",".kGgGkkBbbbbbok.....","kGggGkkBBBBBBBk.....",
"kGgGkhhkwwWwwwk.....","kgggGkBkWwwwwwk.....","kyyygGk.............",".kkkyyk.............","....kk.............."]
ARM=["kwwwWk","kwwwWk","kwwwWk","kbbbBk","kbhbBk",".kbBk.",".knnk.","..kk.."]
LEG=["kppPPk","kppPPk","kppPPk","kcccCk","khbbBk","khbbBk","kbbbBk","kkkkkk"]
LEGQ=["kpppPk.","kpppPk.","kpppPk.","kcccCk.","khbbBk.","khbbbBk","kbbbbBk","kkkkkkk"]
FAR=str.maketrans('phcb','PbCB')
S0=["....kPpppppk......","....kPkppppk......","....kPkpppPk......","....kCkcccCk......","....kBkhbbBk......","....kBBkhbbbk.....","....kBBkbbbbbk....","....kkkkkkkkkk...."]
SA=["....kPppppppk.....","...kPPPkkpppPk....","..kPPPk..kpppPk...",".kCCCk....kcccCk..",".kBBBk....khbbBk..","kBBBk......khbbbk.","kBBk.......kbbbbbk",".kk........kkkkkkk"]
SB=["....kpppPPPPk.....","...kpppPkkPPPk....","..kpppPk..kPPPk...",".kcccCk....kCCCk..",".khbbBk....kBBBk..","khbbBk......kBBBk.","kbbBk.......kBBBBk",".kkk........kkkkkk"]
def legs(im,L,x1,x2,y,st,q=False):
    """Hai chân nhìn trước/sau: chân bước tới thấp hơn, chân kia nhấc lên."""
    a=L;b=[r.translate(FAR) for r in L]
    up=[L[0]]+[r for r in L[3:]]
    for x in(x1,x2):draw(im,[L[0],L[0]],x,y-2)
    if st in(0,2):draw(im,L,x2,y);draw(im,L,x1,y);return
    f,g=(x1,x2) if st==1 else (x2,x1)
    draw(im,[r.translate(FAR) for r in up],g,y)
    draw(im,L,f,y)
def cape(im,cx,y,hw,lean=0):
    n=len(hw)
    for j,h in enumerate(hw):
        s=round(lean*j/n)
        for x in range(cx-h+s,cx+h+s):
            e=min(x-(cx-h+s),cx+h+s-1-x);u=(x-cx-s)/max(h,1)
            c='g'
            if abs(u+.45)<.09 or abs(u-.5)<.09:c='G' if j>3 else 'g'
            if -.4<u<-.12 and j>2:c='l'
            if u>.75:c='G'
            if j<2 and abs(u)<.6:c='l' if j==1 else 'g'
            if j==n-2:c='y'
            if e==0 or j in(0,n-1):c='k'
            put(im,x,y+j,c)
def quiver_back(im,x0,y0,x1,y1):
    for d in(-1,3):line(im,x0+d,y0,x1+d,y1,'k')
    line(im,x0,y0+1,x1,y1+1,'k',3);line(im,x0,y0,x1,y1,'b',3);line(im,x0,y0,x1,y1,'h');line(im,x0+2,y0,x1+2,y1,'B')
    line(im,x1-2,y1+2,x1+1,y1+2,'o')
def fletch(im,x,y):
    draw(im,['..kk.kk.','.kffkffk','kfFfkfFk','kffFfFfk','.kFfBfk.','..kBBk..'],x,y)
FW,FH,CX,FOOT=53,56,26,52
def frame(v,st):
    im=Image.new('RGBA',(FW,FH));step=st in(1,3);up=1 if step else 0
    T=FOOT-19-up                     # hàng đầu của thân
    if v=='down':
        fletch(im,CX-15,T-4);line(im,CX-10,T+1,CX-6,T+6,'k',4);line(im,CX-9,T+1,CX-6,T+5,'b',3)
        legs(im,LEG,CX-6,CX,FOOT-8,st);rows=list(DOWN)
        t=rows[:]
        if step:   # hai tay vung ngược nhau
            for cols,d in((range(0,5),1 if st==3 else -1),(range(19,24),-1 if st==3 else 1)):
                for y in range(6,11):
                    y2=y-d
                    if 5<=y2<11:t[y]=''.join(rows[y2][x] if x in cols and x not in(0,23) else t[y][x] for x in range(24))
        draw(im,t,CX-12,T);paste(im,hd,CX-15-PAD-6,T-22-PAD)
    elif v=='dr':
        fletch(im,CX-16,T-5);line(im,CX-11,T,CX-6,T+6,'k',4);line(im,CX-10,T,CX-6,T+5,'b',3)
        legs(im,LEGQ,CX-5,CX+1,FOOT-8,st,True);draw(im,DR,CX-11,T);paste(im,Hq,CX-25-PAD,T-25-PAD)
    elif v=='right':
        fletch(im,CX-14,T-4);line(im,CX-9,T+1,CX-4,T+6,'k',4);line(im,CX-8,T+1,CX-4,T+5,'b',3)
        draw(im,[S0,SA,S0,SB][st],CX-9,FOOT-8);draw(im,SIDE,CX-11,T)
        for i,r in enumerate(ARM):draw(im,[r],CX-5+[0,-(i+1)//2,0,(i+1)//2][st],T+4+i)
        paste(im,Hr,CX-21-PAD,T-22-PAD)
    elif v=='up':
        legs(im,LEG,CX-6,CX,FOOT-8,st);cape(im,CX,T,[7,9,10,10,10,10,11,11,11,12,12,12,12,11],[0,1,0,-1][st])
        quiver_back(im,CX-8,T+10,CX+6,T-1);paste(im,Hu,CX-14-PAD,T-23-PAD);fletch(im,CX+7,T-5)
    elif v=='ur':
        legs(im,LEGQ,CX-7,CX-1,FOOT-8,st,True);cape(im,CX-1,T,[7,8,9,9,9,9,10,10,10,11,11,11,11,10],-2+[0,1,0,-1][st])
        quiver_back(im,CX-9,T+10,CX+5,T-1);paste(im,hu,CX-21-PAD,T-22-PAD);fletch(im,CX+6,T-5)
    return im
def paste(im,s,x,y):
    c=Image.new('RGBA',im.size);c.paste(s,(x,y));im.alpha_composite(c)
def shadow():
    y,x=np.mgrid[0:170,0:160];o=np.zeros((170,160,4),np.uint8);d=np.hypot((x+.5-80)/30,(y+.5-156)/8)
    o[...,:3]=(20,15,36);o[...,3]=97*np.clip((1-d)/.35,0,1);return Image.fromarray(o)
SC=3.3                 # một ô = 3,3 px để cao bằng các nhân vật khác
DXV=dict(dr=7,right=3,ur=3,down=2)   # đẩy nhẹ để đuôi tóc không chạm mép khung
order=[('down',0),('up',0),('right',1),('right',0),('dr',1),('dr',0),('ur',1),('ur',0)]
sh=Image.new('RGBA',(640,1360))
for r,(v,fl) in enumerate(order):
    for c in range(4):
        f=frame(v,c);f=f.transpose(0) if fl else f
        fr=shadow();z=f.resize((FW*33,FH*33),0).resize((round(FW*SC),round(FH*SC)),Image.BOX);k=Image.new('RGBA',fr.size);k.paste(z,(round(80-(FW-CX-.5 if fl else CX+.5)*SC)+(DXV.get(v,0)*(-1 if fl else 1)),round(158-FOOT*SC)));fr.alpha_composite(k);sh.paste(fr,(c*160,r*170))
sh.save(OUT);print(OUT,sh.size)
