from PIL import Image, ImageDraw, ImageFilter
import math, random, struct, os
ROOT=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),"package")
def mkdir(p): os.makedirs(os.path.dirname(p),exist_ok=True)
def scene(path,w=1920,h=1080,variant=0):
    im=Image.new("RGB",(w,h)); px=im.load()
    for y in range(h):
        t=y/h
        c=(int(9+13*t),int(13+8*t),int(34+26*t))
        for x in range(w): px[x,y]=c
    d=ImageDraw.Draw(im,"RGBA")
    # distant aurora haze
    haze=Image.new("RGBA",(w,h),(0,0,0,0)); hd=ImageDraw.Draw(haze)
    hd.ellipse((250,-420,1750,620),fill=(82,36,76,34))
    hd.ellipse((850,-250,2050,700),fill=(25,88,115,28))
    haze=haze.filter(ImageFilter.GaussianBlur(95)); im=Image.alpha_composite(im.convert("RGBA"),haze); d=ImageDraw.Draw(im,"RGBA")
    random.seed(130+variant)
    for i in range(250):
        x=random.randrange(w); y=random.randrange(40,800); r=random.choice([1,1,2,3])
        d.ellipse((x-r,y-r,x+r,y+r),fill=(220,232,255,random.randrange(70,180)))
    # moon
    d.ellipse((1480,125,1600,245),fill=(255,230,184,220))
    d.ellipse((1515,105,1625,220),fill=(14,20,43,255))
    # distant snowy hills
    d.polygon([(0,760),(260,630),(520,760),(820,590),(1120,770),(1450,610),(1920,760),(1920,1080),(0,1080)],fill=(24,37,60,255))
    # castle main body and towers
    d.rectangle((560,470,1370,930),fill=(48,42,62,255),outline=(178,143,112,255),width=5)
    d.polygon([(520,485),(965,330),(1410,485)],fill=(26,29,48,255),outline=(212,190,165,255))
    # central keep
    d.rectangle((825,330,1110,900),fill=(57,48,65,255),outline=(204,172,130,255),width=5)
    d.polygon([(790,345),(968,145),(1145,345)],fill=(37,38,57,255),outline=(222,199,167,255))
    # side towers
    for x,base,top in [(590,480,270),(1240,480,250)]:
        d.rectangle((x,base,x+145,900),fill=(52,45,64,255),outline=(194,157,119,255),width=5)
        d.polygon([(x-18,base+8),(x+72,top),(x+163,base+8)],fill=(30,33,53,255),outline=(223,202,173,255))
    # snow caps
    d.polygon([(520,485),(965,330),(1410,485),(1355,470),(965,355),(570,470)],fill=(226,234,242,255))
    d.polygon([(790,345),(968,145),(1145,345),(1100,329),(968,175),(830,329)],fill=(237,242,246,255))
    for x in [590,1240]:
        d.polygon([(x-18,488),(x+72,270 if x<700 else 250),(x+163,488),(x+120,472),(x+72,300),(x+20,472)],fill=(232,239,245,255))
    # glowing windows
    for x,y in [(650,555),(735,555),(1190,555),(1280,555),(885,430),(1020,430),(900,570),(1035,570),(900,710),(1035,710)]:
        d.rounded_rectangle((x,y,x+38,y+65),radius=12,fill=(255,190,91,255),outline=(255,228,174,255),width=4)
        d.rectangle((x+16,y,x+21,y+65),fill=(122,77,49,255)); d.rectangle((x,y+30,x+38,y+35),fill=(122,77,49,255))
    # entrance
    d.arc((910,760,1040,950),180,360,fill=(221,187,142,255),width=8)
    d.rectangle((910,850,1040,950),fill=(22,25,42,255))
    # fir trees
    for x,y,s in [(170,900,1.1),(330,920,.8),(1540,920,1.0),(1730,890,1.2),(450,1000,.65),(1450,1020,.7)]:
        d.rectangle((int(x-8*s),int(y),int(x+8*s),int(y+90*s)),fill=(54,39,34,255))
        for j in range(4):
            yy=y-j*48*s
            d.polygon([(x,yy-95*s),(x-48*s,yy+10*s),(x+48*s,yy+10*s)],fill=(13,54+8*j,48,255))
            d.line((x-25*s,yy-5*s,x+25*s,yy-5*s),fill=(220,232,239,230),width=max(2,int(4*s)))
    # foreground snow
    d.polygon([(0,980),(300,940),(620,1000),(920,950),(1240,1010),(1600,940),(1920,990),(1920,1080),(0,1080)],fill=(220,229,239,255))
    for i in range(180):
        x=random.randrange(w); y=random.randrange(1080); r=random.choice([1,2,3])
        d.ellipse((x-r,y-r,x+r,y+r),fill=(255,255,255,random.randrange(90,210)))
    im.convert("RGB").save(path,quality=95)
def psf(path):
    # Retail PS4 theme SFO layout: do NOT include APP_VER / application fields.
    entries=[
        ("ATTRIBUTE",0x0404,struct.pack("<I",0)),
        ("CATEGORY",0x0204,b"ac\0"),
        ("CONTENT_ID",0x0204,b"UP9000-CUSA00000_00-CHRISTMASDREAM01\0"),
        ("FORMAT",0x0204,b"obs\0"),
        ("IRO_TAG",0x0404,struct.pack("<I",2)),
        ("CONTENT_VER",0x0204,b"01.00\0"),
        ("TITLE",0x0204,b"Christmas Dream\0"),
        ("TITLE_ID",0x0204,b"CUSA00000\0"),
        ("VERSION",0x0204,b"01.00\0"),
        ("PUBTOOLINFO",0x0204,b"c_date=20261204\0"),
    ]
    keys=b""; data=bytearray(); rows=[]
    for k,fmt,v in sorted(entries,key=lambda x:x[0]):
        ko=len(keys); keys+=k.encode()+b"\0"; data.extend(b"\0"*((-len(data))%4)); do=len(data); data+=v
        rows.append((ko,fmt,len(v),len(v),do))
    keyoff=20+16*len(rows); dataoff=(keyoff+len(keys)+3)&~3
    out=bytearray(struct.pack("<4sIIII",b"\0PSF",0x00000101,keyoff,dataoff,len(rows)))
    for row in rows: out+=struct.pack("<HHIII",*row)
    out+=keys; out+=b"\0"*(dataoff-(keyoff+len(keys))); out+=data
    open(path,"wb").write(out)

def main():
    for rel in ["texture/background/homescreen.png","texture/background/functionscreen.png","texture/preview.png","sce_sys/icon0.png","sce_sys/pic1.png"]:
        p=os.path.join(ROOT,rel); mkdir(p)
        if rel.endswith("homescreen.png"): scene(p)
        elif rel.endswith("functionscreen.png"): scene(p,variant=1)
        elif rel.endswith("preview.png"): scene(p,740,416)
        elif rel.endswith("pic1.png"): scene(p,1920,1080)
        else: scene(p,512,512)
    theme = """<?xml version="1.0" encoding="utf-8"?>\n<theme>\n  <format-version>4.0</format-version>\n  <themecolor>5</themecolor>\n  <label>Christmas-Dream</label>\n  <fontcolor>#FFFFFFFF</fontcolor>\n  <fontshadowcolor>#FF000000</fontshadowcolor>\n  <focuscolor>#FFFFD36A</focuscolor>\n  <homescreen-dimmer>#18000000</homescreen-dimmer>\n  <functionscreen-dimmer>#30000000</functionscreen-dimmer>\n  <titlename-dimmer>#30000000</titlename-dimmer>\n  <homebgm-enable>False</homebgm-enable>\n</theme>\n"""\n    with open(os.path.join(ROOT,"theme.xml"),"w",encoding="utf-8") as f: f.write(theme)\n    print("Generated PS4 theme assets at the Image0 root")
if __name__=="__main__": main()
