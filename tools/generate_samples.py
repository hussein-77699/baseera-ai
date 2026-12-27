# توليد الصور التجريبية الجاهزة (assets/samples) برمجيًا.
# المتطلبات: pip install pillow segno ثم: python3 tools/generate_samples.py
import sys, random
sys.path.insert(0,'/tmp/pylibs')
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import segno
import os
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','samples')+os.sep
os.makedirs(OUT,exist_ok=True)
W,H=1024,768
random.seed(7)
# --- objects scene: sky gradient, sun, clouds, mountains, field, house, tree, car, road
img=Image.new('RGB',(W,H))
d=ImageDraw.Draw(img,'RGBA')
for y in range(H):
    t=y/H
    if y<470: c=(int(70+90*t),int(140+70*t),int(220-40*t))
    else: c=(int(60+30*t),int(150-40*t),int(60))
    d.line([(0,y),(W,y)],fill=c)
# sun with glow
for r,a in [(120,40),(95,70),(72,255)]:
    d.ellipse([830-r,60-r+70,830+r,60+r+70],fill=(255,214,64,a))
# clouds
for cx,cy,s in [(180,120,1.0),(430,80,0.7),(640,150,0.85)]:
    for dx,dy,r in [(-70,10,48),(0,-18,62),(75,12,50),(10,22,55)]:
        d.ellipse([cx+dx*s-r*s,cy+dy*s-r*0.62*s,cx+dx*s+r*s,cy+dy*s+r*0.62*s],fill=(255,255,255,235))
# mountains with snow
d.polygon([(0,470),(230,210),(470,470)],fill=(96,110,140))
d.polygon([(300,470),(560,170),(820,470)],fill=(80,96,128))
d.polygon([(560,170),(505,245),(535,232),(560,258),(588,230),(618,248)],fill=(245,248,255))
d.polygon([(230,210),(190,268),(215,256),(232,278),(252,254),(272,270)],fill=(245,248,255))
# field texture
for _ in range(2600):
    x,y=random.randint(0,W),random.randint(475,H)
    d.line([(x,y),(x+random.randint(-3,3),y-random.randint(4,11))],fill=(40,120,45,160),width=2)
# road
d.polygon([(430,H),(560,540),(640,540),(820,H)],fill=(70,70,76))
for i in range(6):
    y=560+i*36; w=3+i*2; x=600+ (y-540)*0.28
    d.polygon([(x-w,y),(x+w,y),(x+w+2,y+20),(x-w-2,y+20)],fill=(250,220,90))
# house
hx,hy=110,430
d.rectangle([hx,hy,hx+300,hy+210],fill=(243,226,196),outline=(150,110,70),width=4)
d.polygon([(hx-35,hy+8),(hx+150,hy-125),(hx+335,hy+8)],fill=(178,58,44),outline=(120,36,28))
for i in range(7): d.line([(hx-20+i*48,hy-2-i*0),(hx+130,hy-118)],fill=(150,45,36),width=3)
d.rectangle([hx+118,hy+92,hx+182,hy+210],fill=(110,66,38),outline=(70,40,20),width=3)
d.ellipse([hx+162,hy+148,hx+174,hy+160],fill=(240,200,80))
for wx in (hx+28,hx+212):
    d.rectangle([wx,hy+48,wx+62,hy+112],fill=(170,215,245),outline=(90,90,90),width=4)
    d.line([(wx+31,hy+48),(wx+31,hy+112)],fill=(90,90,90),width=3)
    d.line([(wx,hy+80),(wx+62,hy+80)],fill=(90,90,90),width=3)
d.rectangle([hx+228,hy-108,hx+262,hy-40],fill=(160,90,80),outline=(110,60,52),width=3)
# tree
tx,ty=880,640
d.polygon([(tx-16,ty),(tx+16,ty),(tx+8,ty-150),(tx-8,ty-150)],fill=(105,68,40))
for dx,dy,r in [(0,-235,105),(-80,-175,75),(80,-175,75),(-45,-285,70),(50,-290,72)]:
    d.ellipse([tx+dx-r,ty+dy-r,tx+dx+r,ty+dy+r],fill=(46,128,52))
for _ in range(240):
    x=tx+random.randint(-130,130); y=ty-235+random.randint(-105,105)
    d.ellipse([x,y,x+9,y+9],fill=(70,165,75,200))
for _ in range(26):
    x=tx+random.randint(-110,110); y=ty-235+random.randint(-90,90)
    d.ellipse([x,y,x+13,y+13],fill=(215,45,45))
# car
cx,cy=520,665
d.rounded_rectangle([cx,cy,cx+300,cy+72],28,fill=(36,92,190),outline=(20,55,120),width=4)
d.polygon([(cx+55,cy+4),(cx+105,cy-58),(cx+205,cy-58),(cx+248,cy+4)],fill=(36,92,190),outline=(20,55,120))
d.polygon([(cx+112,cy-50),(cx+148,cy-50),(cx+148,cy-2),(cx+82,cy-2)],fill=(175,220,250))
d.polygon([(cx+158,cy-50),(cx+200,cy-50),(cx+232,cy-2),(cx+158,cy-2)],fill=(175,220,250))
for wx in (cx+58,cx+238):
    d.ellipse([wx-34,cy+38,wx+34,cy+106],fill=(25,25,28))
    d.ellipse([wx-16,cy+56,wx+16,cy+88],fill=(190,195,200))
d.ellipse([cx+278,cy+22,cx+300,cy+44],fill=(255,230,120))
img=img.filter(ImageFilter.GaussianBlur(0.6))
img.save(OUT+'sample_objects.png')
# --- text sample
t=Image.new('RGB',(1024,768),(252,252,248)); td=ImageDraw.Draw(t)
fb='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; fr='/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
td.rounded_rectangle([40,40,984,728],28,outline=(30,90,160),width=8)
td.text((512,150),'BASEERA AI',font=ImageFont.truetype(fb,110),fill=(18,60,120),anchor='mm')
td.text((512,300),'Smart Vision Assistant',font=ImageFont.truetype(fb,64),fill=(25,25,25),anchor='mm')
td.text((512,420),'Hello World',font=ImageFont.truetype(fr,72),fill=(25,25,25),anchor='mm')
td.text((512,540),'Offline Demo 2026',font=ImageFont.truetype(fr,64),fill=(25,25,25),anchor='mm')
td.text((512,650),'Camera  •  Text  •  Barcode',font=ImageFont.truetype(fr,44),fill=(80,80,80),anchor='mm')
t.save(OUT+'sample_text.png')
# --- QR sample
qr=segno.make('BASEERA AI - Offline Demo - Smart Vision Assistant',error='m')
qr.save(OUT+'sample_qr.png',scale=18,border=4,dark='#10243e',light='white')
print('generated')
