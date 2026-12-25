"""Carteles de Discord con la composición y la paleta de la referencia adjunta."""
from pathlib import Path
import math, random, argparse
import cv2
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps, ImageEnhance

ROOT=Path(__file__).resolve().parents[2]
REF=ROOT/'arte/como se hizo/referencia_banners_clasicos.png'
W,H=1200,340
INK='#182a25'
R=Image.Resampling.LANCZOS

def dragon():
    a=np.array(Image.open(REF).convert('RGB'))
    # Silueta de la cabeza, cornamenta, melena y bigotes de la referencia.
    p=[(1101,37),(1171,75),(1249,145),(1250,50),(1260,30),(1276,47),
       (1320,152),(1394,244),(1413,259),(1410,154),(1398,60),(1406,17),
       (1420,17),(1447,54),(1480,149),(1500,111),(1519,105),(1511,166),
       (1514,229),(1551,266),(1575,299),(1580,334),(1607,357),(1659,365),
       (1689,383),(1699,409),(1724,402),(1754,414),(1764,443),(1755,476),
       (1724,514),(1674,554),(1632,589),(1617,626),(1615,655),(1597,680),
       (1568,688),(1539,669),(1509,625),(1473,577),(1435,540),(1383,489),
       (1337,453),(1298,458),(1240,485),(1171,525),(1084,550),(1118,511),
       (1051,522),(1094,477),(1036,488),(1099,437),(1146,410),
       (1193,398),(1247,387),(1260,351),(1268,308),(1260,264),(1238,228),
       (1275,234),(1234,186),(1192,146),(1145,96)]
    mask=np.zeros(a.shape[:2],np.uint8)
    cv2.fillPoly(mask,[np.array(p,np.int32)],255)
    gc=np.full(mask.shape,cv2.GC_BGD,np.uint8)
    gc[cv2.dilate(mask,np.ones((7,7),np.uint8))>0]=cv2.GC_PR_BGD
    gc[mask>0]=cv2.GC_PR_FGD
    gc[cv2.erode(mask,np.ones((13,13),np.uint8))>0]=cv2.GC_FGD
    cv2.grabCut(a,gc,None,np.zeros((1,65),np.float64),np.zeros((1,65),np.float64),4,cv2.GC_INIT_WITH_MASK)
    alpha=np.where((gc==cv2.GC_FGD)|(gc==cv2.GC_PR_FGD),255,0).astype('uint8')
    out=Image.fromarray(a).convert('RGBA'); out.putalpha(Image.fromarray(alpha))
    return out.crop(out.getbbox())

def nube(d,x,y,s):
    # Silueta de nube con entrantes redondeados y pequeños trazos interiores.
    pts=[(0,28),(7,19),(17,17),(20,9),(29,4),(40,4),(49,9),(53,16),
         (64,12),(75,13),(84,19),(88,27),(98,24),(109,27),(114,34),
         (111,41),(99,45),(84,45),(73,49),(56,46),(42,49),(29,44),(16,44),(4,39)]
    q=[(x+u*s,y+v*s) for u,v in pts]
    d.polygon(q,fill='#fff0c8',outline='#355d64',width=max(1,round(s)))
    d.line([(x+u*s,y+v*s) for u,v in [(17,33),(23,29),(30,29)]],fill='#77918a',width=max(1,round(s*.7)))
    d.line([(x+u*s,y+v*s) for u,v in [(70,39),(79,36),(88,36)]],fill='#77918a',width=max(1,round(s*.7)))

def risco(d,x,b,w,h,rng):
    top=b-h
    pts=[(x,b),(x+w*.08,top+h*.45),(x+w*.2,top+h*.3),(x+w*.24,top+h*.1),
         (x+w*.46,top),(x+w*.73,top+h*.07),(x+w*.79,top+h*.26),
         (x+w*.91,top+h*.4),(x+w,b)]
    d.polygon(pts,fill='#d49a69',outline='#454c3b',width=2)
    d.polygon([(x+w*.46,top),(x+w*.73,top+h*.07),(x+w*.79,top+h*.26),
               (x+w*.91,top+h*.4),(x+w,b),(x+w*.62,b),(x+w*.55,top+h*.4)],
              fill='#a97152',outline='#55503a',width=1)
    for k in range(4):
        xx=x+w*(.15+k*.16)
        d.line([(xx,top+h*(.26+rng.random()*.15)),(xx-w*.04,top+h*.62),
                (xx+w*.01,b)],fill='#715942',width=1)
    d.polygon([(x+w*.19,top+h*.26),(x+w*.23,top+h*.12),(x+w*.31,top+h*.11),
               (x+w*.36,top),(x+w*.48,top-h*.025),(x+w*.58,top+h*.025),
               (x+w*.69,top),(x+w*.78,top+h*.1),(x+w*.8,top+h*.22),
               (x+w*.69,top+h*.17),(x+w*.61,top+h*.22),(x+w*.48,top+h*.16),
               (x+w*.36,top+h*.22),(x+w*.28,top+h*.19)],
              fill='#4eaa65',outline='#315b45',width=2)

def recortes_paisaje():
    a=np.array(Image.open(REF).convert('RGB'))
    hsv=cv2.cvtColor(a,cv2.COLOR_RGB2HSV)
    # Nubes entintadas de la propia referencia, con sus bordes originales.
    r,g,b=cv2.split(a)
    m=((r>175)&(g>155)&(b>95)&(r.astype(float)>b*1.18)&(g.astype(float)>b*1.08)).astype('uint8')*255
    m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((9,9),np.uint8))
    count,labels,stats,_=cv2.connectedComponentsWithStats(m)
    nubes=[]
    for x0,y0 in [(1809,120),(1682,242),(395,15),(76,14)]:
        idx=next((i for i in range(1,count) if stats[i,0]==x0 and stats[i,1]==y0),None)
        if idx is None: continue
        x,y,w,h,_=stats[idx]
        # Evita recortar nubes que tocan el borde del marco.
        if y<20: continue
        local=np.where(labels[max(0,y-4):y+h+4,max(0,x-4):x+w+4]==idx,255,0).astype('uint8')
        contours,_=cv2.findContours(local,cv2.RETR_EXTERNAL,cv2.CHAIN_APPROX_SIMPLE)
        cv2.drawContours(local,contours,-1,255,cv2.FILLED)
        local=cv2.dilate(local,np.ones((5,5),np.uint8))
        rgb=a[max(0,y-4):y+h+4,max(0,x-4):x+w+4]
        q=Image.fromarray(rgb).convert('RGBA'); q.putalpha(Image.fromarray(local))
        nubes.append(q.crop(q.getbbox()))
    if not nubes: raise RuntimeError('No se encontraron nubes en la referencia')
    # Acantilado y torre del paisaje de referencia.
    x1,y1,x2,y2=1715,240,1970,750
    rgb=a[y1:y2,x1:x2]; hh,ww=rgb.shape[:2]
    poly=np.array([(0,hh-16),(19,411),(39,365),(72,353),(84,309),(101,295),
                   (112,241),(126,218),(139,207),(151,189),(160,120),(166,10),
                   (171,122),(184,153),(198,185),(199,203),(219,219),
                   (233,269),(254,287),(254,hh-1),(0,hh-1)],np.int32)
    m=np.zeros((hh,ww),np.uint8); cv2.fillPoly(m,[poly],255)
    gc=np.full(m.shape,cv2.GC_BGD,np.uint8); gc[m>0]=cv2.GC_PR_FGD
    gc[cv2.erode(m,np.ones((9,9),np.uint8))>0]=cv2.GC_FGD
    cv2.grabCut(rgb.copy(),gc,None,np.zeros((1,65),np.float64),np.zeros((1,65),np.float64),4,cv2.GC_INIT_WITH_MASK)
    alpha=np.where((gc==cv2.GC_FGD)|(gc==cv2.GC_PR_FGD),255,0).astype('uint8')
    cliff=Image.fromarray(rgb).convert('RGBA'); cliff.putalpha(Image.fromarray(alpha))
    return nubes,cliff

NUBES,ACANTILADO=recortes_paisaje()

def paisaje(seed):
    rng=random.Random(seed)
    im=Image.new('RGB',(W,H)); d=ImageDraw.Draw(im)
    for y in range(H):
        t=y/(H-1)
        d.line((0,y,W,y),fill=(int(27+65*t),int(116+56*t),int(199+26*t)))
    im=im.convert('RGBA')
    for x in range(-70,W,220):
        cloud=rng.choice(NUBES).copy()
        if rng.random()<.5: cloud=ImageOps.mirror(cloud)
        cw=rng.randrange(100,185); ch=round(cw*cloud.height/cloud.width)
        cloud=cloud.resize((cw,ch),R)
        im.alpha_composite(cloud,(x+rng.randrange(-15,15),rng.randrange(6,100)))
    for x in range(-90,W,215):
        rock=ACANTILADO.copy()
        if rng.random()<.5: rock=ImageOps.mirror(rock)
        rh=rng.randrange(115,180); rw=round(rh*rock.width/rock.height*1.8)
        rock=rock.resize((rw,rh),R)
        im.alpha_composite(rock,(x,H-rh+12))
    for x in range(-55,W,230):
        cloud=rng.choice(NUBES).copy()
        cw=rng.randrange(100,160); ch=round(cw*cloud.height/cloud.width)
        im.alpha_composite(cloud.resize((cw,ch),R),(x,H-ch//2-5))
    return im

def cuerpo(im):
    # Cuerpo serpentino detrás del título. Curvas de Bézier y vientre dorado.
    d=ImageDraw.Draw(im)
    controls=[[(890,99),(700,5),(360,5),(210,49)],
              [(210,49),(42,95),(70,243),(205,285)],
              [(205,285),(430,357),(697,291),(930,165)]]
    pts=[]
    for seg in controls:
        for t in np.linspace(0,1,120):
            u=1-t
            pts.append(tuple(u**3*seg[0][i]+3*u*u*t*seg[1][i]+3*u*t*t*seg[2][i]+t**3*seg[3][i] for i in (0,1)))
    p=np.array(pts); tangent=np.gradient(p,axis=0)
    normal=np.stack([-tangent[:,1],tangent[:,0]],axis=1)
    normal/=np.maximum(np.linalg.norm(normal,axis=1)[:,None],.001)
    def banda(lo,hi,col):
        poly=np.concatenate([p+normal*lo,(p+normal*hi)[::-1]])
        d.polygon([tuple(v) for v in poly],fill=col)
    banda(-30,30,'#17372b'); banda(-27,27,'#45a845'); banda(10,27,'#f4cc78')
    banda(-27,-23,'#327d3e')
    for i in range(3,len(p)-3,4):
        c=p[i]; n=normal[i]; v=tangent[i]; v=v/max(np.linalg.norm(v),.001)
        a=c+n*10; b=c+n*27
        d.line([tuple(a-v*2),tuple((a+b)/2+v),tuple(b+v*2)],fill='#775c36',width=1)
        for j,off in enumerate((-20,-10,0)):
            c1=c+n*off+v*(3 if j%2 else -2)
            q=[c1-v*5,c1-v*2+n*2,c1+n*4,c1+v*3+n*2,c1+v*5]
            d.line([tuple(vv) for vv in q],fill='#246a32',width=1)
        if i%12==3:
            q=[c-n*26-v*7,c-n*36-v*1,c-n*28+v*7]
            d.polygon([tuple(vv) for vv in q],fill='#227451',outline='#17372b')

def marco(im):
    d=ImageDraw.Draw(im); h=im.height
    def borde(m,c,w):
        d.rounded_rectangle((m,m,W-1-m,h-1-m),radius=12,outline=c,width=w)
    borde(2,'#18241f',8); borde(5,'#ee8235',4); borde(9,'#ffcf54',2); borde(12,'#2a251d',2)
    for x,y in [(24,24),(W-24,24),(24,h-24),(W-24,h-24)]:
        d.ellipse((x-13,y-13,x+13,y+13),fill='#ffac21',outline='#222719',width=3)
        d.ellipse((x-7,y-8,x-2,y-5),fill='#ffeb9d')
        for dx,dy in [(-4,0),(4,0),(-4,5),(4,5)]:
            cx,cy=x+dx,y+dy
            star=[(cx+2.6*math.sin(k*math.pi/5)*(1 if k%2==0 else .43),
                   cy-2.6*math.cos(k*math.pi/5)*(1 if k%2==0 else .43)) for k in range(10)]
            d.polygon(star,fill='#c53420')

def texto(im,titulo,sub):
    # Letras gruesas y ligeramente inclinadas, con tinta y sombra.
    scale=3
    layer=Image.new('RGBA',(W*scale,H*scale))
    d=ImageDraw.Draw(layer)
    fontpath='C:/Windows/Fonts/impact.ttf'
    size=108 if not sub else 94
    maxw=650
    while True:
        f=ImageFont.truetype(fontpath,size*scale)
        box=d.textbbox((0,0),titulo,font=f,stroke_width=0)
        if box[2]-box[0]<=maxw*scale or size<=42: break
        size-=2
    tw=box[2]-box[0]; th=box[3]-box[1]
    x=55*scale; y=(H-(th/scale+(37 if sub else 0)))/2*scale
    pos=(x-box[0],y-box[1])
    d.text((pos[0]+5*scale,pos[1]+7*scale),titulo,font=f,fill='#151a14',stroke_width=5*scale,stroke_fill='#151a14')
    d.text(pos,titulo,font=f,fill='#ffda2d',stroke_width=4*scale,stroke_fill='#151a14')
    if sub:
        sf=ImageFont.truetype('C:/Windows/Fonts/impact.ttf',24*scale)
        sy=y+th+15*scale
        d.text((x,sy),sub,font=sf,fill='#fff0bd',stroke_width=2*scale,stroke_fill='#1b2925')
    im.alpha_composite(layer.resize((W,H),R))

PANELS={'anuncios':'ANUNCIOS','errores':'ERRORES','guia':'LA GUÍA','ideas':'SUGERENCIAS',
        'lab':'LABORATORIO','novedades':'NOVEDADES','rangos':'RANGOS','reglas':'EL CÓDIGO',
        'roles':'ELIGE TU RAZA','soporte':'SOPORTE','staff':'EL EQUIPO','verificar':'LA PRUEBA'}
ESCENAS={
 'bienvenida':('WELCOME WARRIOR','YOUR TRAINING STARTS HERE'),
 'anuncios':('KING KAI SAYS','NEWS FOR THE WHOLE UNIVERSE'),
 'novedades':('POWER UPS','NEW IN EVERY VERSION'),
 'rangos':('POWER LEVELS','BREAK YOUR LIMITS'),
 'soporte':('SENZU SUPPORT','WE GET YOU BACK ON YOUR FEET'),
 'general':('KAME HOUSE','COME IN AND SIT DOWN'),
 'capturas':('SCOUTER SHOTS','ART AND CLIPS'),
 'memes':('OZARU MEMES','MAKE THE OZARU LAUGH'),
 'teorias':('DRAGON BALL','EVERY SAGA AND EVERY THEORY'),
 'ingles':('ENGLISH','PICK YOUR UNIVERSE'),
 'espanol':('ESPAÑOL','ELIGE TU UNIVERSO'),
 'guia':('ROSHI TRAINING','GAME GUIDE AND CONTROLS'),
 'guerreros':('Z FIGHTERS','SHOW WHO YOU CREATED'),
 'pelea':('FIND A RIVAL','STEP INTO THE ARENA'),
 'ideas':('MAKE A WISH','SHENLONG IS LISTENING'),
 'lab':('BULMA LAB','CAPSULE CORP'),
 'staff':('ZENO PALACE','TEAM ONLY'),
 'reglas':('ROSHI RULES','THE WAY OF THE TURTLE')}

# Recortes de personajes de los carteles originales. Los puntos delimitan la
# figura para separar el escenario de Roblox mediante GrabCut.
FIGURAS={
 'guerreros':[(785,170),(808,127),(765,97),(844,94),(807,55),(881,52),(918,7),(987,0),
              (1034,22),(1091,13),(1060,59),(1090,73),(1044,115),(1031,153),
              (1114,176),(1160,197),(1154,254),(1123,339),(807,339),(786,264)],
 'rangos':[(850,339),(849,207),(885,193),(887,164),(898,154),(887,126),(912,141),
           (920,101),(941,134),(962,83),(966,127),(992,110),(1004,149),
           (1000,192),(1041,197),(1084,194),(1093,295),(1050,305),(1040,339)],
 'memes':[(803,119),(842,108),(880,111),(923,117),(955,109),(1000,140),(1023,166),
          (1060,166),(1096,178),(1092,204),(1067,244),(1116,277),(1197,306),
          (1197,339),(725,339),(736,274),(711,231),(723,193),(786,187)],
 'novedades':[(793,133),(819,110),(835,80),(863,92),(881,57),(910,78),(941,49),
              (959,74),(991,62),(1016,94),(1040,90),(1068,100),(1069,151),
              (1048,198),(1081,236),(1198,273),(1198,339),(706,339),(711,245),(732,194)],
 'capturas':[(831,170),(848,137),(871,113),(896,106),(925,118),(948,104),(979,108),
             (1008,129),(1030,145),(1057,118),(1084,107),(1110,107),(1148,119),
             (1182,108),(1199,123),(1199,339),(819,339),(819,263),(836,260),(829,213)],
 'soporte':[(806,67),(835,36),(877,17),(958,3),(1054,5),(1119,23),(1142,50),
            (1127,83),(1120,163),(1109,260),(1091,307),(1075,306),(1062,268),
            (1041,308),(1025,307),(1013,255),(990,307),(975,310),(957,252),
            (936,309),(920,310),(899,255),(868,308),(838,305),(815,244),(814,146)]}

def figura(key,source):
    arr=np.array(source.convert('RGB'))
    poly=np.array(FIGURAS[key],np.int32)
    m=np.zeros(arr.shape[:2],np.uint8); cv2.fillPoly(m,[poly],255)
    gc=np.full(m.shape,cv2.GC_BGD,np.uint8); gc[m>0]=cv2.GC_PR_FGD
    gc[cv2.erode(m,np.ones((13,13),np.uint8))>0]=cv2.GC_FGD
    cv2.grabCut(arr,gc,None,np.zeros((1,65),np.float64),np.zeros((1,65),np.float64),4,cv2.GC_INIT_WITH_MASK)
    alpha=np.where((gc==cv2.GC_FGD)|(gc==cv2.GC_PR_FGD),255,0).astype('uint8')
    if key=='guerreros':
        neutral=(np.max(arr,axis=2).astype(int)-np.min(arr,axis=2)<28)&(np.max(arr,axis=2)>75)
        alpha[:160][neutral[:160]]=0
    # Tinta fina y color más vivo para integrar el render de Roblox.
    col=cv2.bilateralFilter(arr,7,40,40)
    col=(col//12)*12
    gray=cv2.cvtColor(col,cv2.COLOR_RGB2GRAY)
    edges=cv2.Canny(gray,70,150)
    col[edges>0]=(col[edges>0]*.65).astype('uint8')
    im=Image.fromarray(col).convert('RGBA'); im.putalpha(Image.fromarray(alpha))
    return im.crop(im.getbbox())

def render(key,kind,source,seed,head):
    title,sub=ESCENAS[key] if kind=='e' else (PANELS[key],'')
    im=paisaje(seed)
    if key in FIGURAS and kind=='e':
        fg=figura(key,source)
        fg.thumbnail((480,300),R)
        # Contorno de tinta alrededor de la figura.
        al=fg.getchannel('A'); outline=al.filter(ImageFilter.MaxFilter(7))
        ink=Image.new('RGBA',fg.size,'#233323'); ink.putalpha(outline)
        x=1190-fg.width; y=H-15-fg.height
        im.alpha_composite(ink,(x,y)); im.alpha_composite(fg,(x,y))
    else:
        cuerpo(im)
        fg=head.copy(); fg.thumbnail((490,310),R)
        im.alpha_composite(fg,(1192-fg.width,15))
    texto(im,title,sub); marco(im)
    return im

if __name__=='__main__':
    p=argparse.ArgumentParser(); p.add_argument('--entrada',type=Path,required=True)
    p.add_argument('--salida',type=Path,required=True); args=p.parse_args()
    args.salida.mkdir(parents=True,exist_ok=True)
    head=dragon()
    for f in sorted(args.entrada.glob('*.png')):
        if f.name=='bienvenida.png':
            Image.open(REF).convert('RGB').resize((1400,560),R).save(args.salida/f.name); continue
        if not f.name.startswith(('e_','p_')): continue
        kind,key=f.stem.split('_',1)
        if key not in (ESCENAS if kind=='e' else PANELS): continue
        with Image.open(f) as src:
            out=render(key,kind,src,sum(map(ord,f.name)),head)
            out.convert('RGB').resize(src.size,R).save(args.salida/f.name)
    print('Carteles clásicos preparados en',args.salida)
