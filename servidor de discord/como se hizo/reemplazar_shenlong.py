"""Compone los carteles con la nueva ilustración de Shenlong."""
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageChops
from pathlib import Path
import argparse

raiz = Path(__file__).resolve().parents[2]
recursos = raiz / 'arte' / 'shenlong y ozaru'
arte = raiz / 'servidor de discord' / 'arte'
R = Image.Resampling.LANCZOS

def fondo(size):
    img = Image.open(recursos / 'altar.png').convert('RGB')
    img = img.crop((0, 0, img.width, min(img.height, int(img.width*size[1]/size[0])))).resize(size,R)
    img = ImageEnhance.Brightness(img).enhance(.48)
    return img.convert('RGBA')

def logo():
    im = Image.open(recursos / 'logo3.png').convert('RGBA')
    pix = im.load()
    mask = Image.new('L',im.size)
    m = mask.load()
    for y in range(im.height):
        for x in range(min(670,im.width)):
            r,g,b,a = pix[x,y]
            cream = 80 < y < 274 and r > 190 and g > 165 and b > 125
            red = 268 < y < 505 and x < 535 and r > 115 and r > g*1.5 and r > b*1.3
            ball = 306 < y < 460 and 160 < x < 325 and r > 130 and r > g*1.15 and g > b*1.25
            if a and (cream or red or ball): m[x,y]=255
    # Recupera el contorno oscuro del logotipo sin incluir el dragón anterior.
    outline = mask.filter(ImageFilter.MaxFilter(9))
    out = Image.new('RGBA',im.size, (17,22,22,0))
    out.putalpha(outline)
    im.putalpha(mask)
    out.alpha_composite(im)
    return out.crop(out.getbbox())

def cartel(src, dragon):
    w,h=src.size
    out=fondo((w,h))
    # Conserva textos, esfera y acabado de la parte izquierda.
    mask=Image.new('L',(w,h))
    d=ImageDraw.Draw(mask)
    d.rectangle((0,0,690,h),fill=255)
    for x in range(691,724):
        d.line((x,0,x,h),fill=round(255*(724-x)/33))
    out=Image.composite(src.convert('RGBA'),out,mask)
    dw=410 if h < 300 else 390
    dh=round(dw*dragon.height/dragon.width)
    dr=dragon.resize((dw,dh),R)
    out.alpha_composite(dr,(w-dw+10,round((h-dh)/2)))
    # Recupera las últimas letras de los títulos largos, sin traer el dragón viejo.
    crop=src.convert('RGBA').crop((680,65,835,min(h,200)))
    letras=Image.new('L',crop.size)
    lp=letras.load(); cp=crop.load()
    for y in range(crop.height):
        for x in range(crop.width):
            r,g,b,a=cp[x,y]
            if r>155 and g>140 and b>105 and r>=g and g>=b:
                lp[x,y]=255
    borde=letras.filter(ImageFilter.MaxFilter(7))
    tinta=Image.new('RGBA',crop.size,(17,22,22,255)); tinta.putalpha(borde)
    out.alpha_composite(tinta,(680,65))
    crop.putalpha(letras); out.alpha_composite(crop,(680,65))
    # Mantiene el borde fino de la colección.
    d=ImageDraw.Draw(out)
    d.rectangle((2,2,w-3,h-3),outline='#15202a',width=3)
    d.rectangle((6,6,w-7,h-7),outline='#dc9c42',width=2)
    return out.convert('RGB')

def bienvenida(src,dragon):
    w,h=src.size
    out=fondo((w,h))
    dw=860
    dr=dragon.resize((dw,round(dw*dragon.height/dragon.width)),R)
    out.alpha_composite(dr,(w-dw+25, (h-dr.height)//2))
    l=logo()
    l.thumbnail((760,430),R)
    out.alpha_composite(l,(110,(h-l.height)//2))
    return out.convert('RGB')

if __name__ == '__main__':
    p=argparse.ArgumentParser()
    p.add_argument('--entrada',type=Path,default=arte)
    p.add_argument('--salida',type=Path,required=True)
    args=p.parse_args()
    args.salida.mkdir(parents=True,exist_ok=True)
    dr=Image.open(recursos/'shenlong_clasico.png').convert('RGBA')
    archivos=sorted(args.entrada.glob('p_*.png'))
    archivos += [args.entrada/'e_bienvenida.png',args.entrada/'bienvenida.png']
    for f in archivos:
        with Image.open(f) as src:
            out=bienvenida(src,dr) if f.name=='bienvenida.png' else cartel(src,dr)
            out.save(args.salida/f.name)
    print(f'{len(archivos)} carteles preparados')
