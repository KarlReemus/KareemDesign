import numpy as np, math
from PIL import Image, ImageDraw
OUTDIR='assets/art/sir_bill/'
import os; os.makedirs(OUTDIR,exist_ok=True)

def C(h): h=h.lstrip('#'); return tuple(int(h[i:i+2],16) for i in (0,2,4))+(255,)
NAVY=C('#091F32'); N_DARK=C('#04121F'); N_MID=C('#123A5E'); N_HI=C('#1F4F7E'); N_HI2=C('#3A78B0'); OUT=C('#030B14')
WHITE=C('#F0F3F8'); W2=C('#B8C4D8'); W3=C('#8393AC')
ST1=C('#E6EEF8'); ST2=C('#9FB1C8'); ST3=C('#5B6F8A')
BLUE=C('#6C9BD1'); BLUE2=C('#A9CBEE'); BLUE3=C('#2F5F94')
SKIN=C('#F4BE9C'); SKIN2=C('#DC9372'); SKIN3=C('#B26A58'); BLUSH=C('#EE8F86')
HAIR=C('#3B2A2E'); HAIR2=C('#5C4349'); HAIR3=C('#7B6068')
MOUTH=C('#8A3A3A'); LIP=C('#D9857F'); TEETH=C('#FAFAF6'); TONGUE=C('#D6605E'); DEEP=C('#5E1F2A')
BAYER=np.array([[0,8,2,10],[12,4,14,6],[3,11,1,9],[15,7,13,5]])/16.0

class Cv:
    def __init__(s,w,h): s.w,s.h=w,h; s.im=Image.new('RGBA',(w,h),(0,0,0,0)); s.d=ImageDraw.Draw(s.im)
    def px(s,x,y,c):
        if 0<=x<s.w and 0<=y<s.h: s.im.putpixel((int(x),int(y)),c)
    def poly(s,pts,c): s.d.polygon([(int(round(x)),int(round(y))) for x,y in pts],fill=c)
    def ell(s,cx,cy,rx,ry,c): s.d.ellipse([int(round(cx-rx)),int(round(cy-ry)),int(round(cx+rx)),int(round(cy+ry))],fill=c)
    def rect(s,x0,y0,x1,y1,c): s.d.rectangle([x0,y0,x1,y1],fill=c)
    def line(s,pts,c,w=1): s.d.line([(int(round(x)),int(round(y))) for x,y in pts],fill=c,width=w)

def shade_navy(im,x0,x1,bevel=True):
    """Retro shading for pure NAVY pixels: left-to-right dithered gradient + edge light."""
    a=np.array(im); H,W=a.shape[:2]; base=np.array(NAVY); out=a.copy()
    op=a[...,3]>0
    for y in range(H):
        for x in range(W):
            if tuple(a[y,x])!=NAVY: continue
            t=(x-x0)/max(1,(x1-x0)); v=t+(BAYER[y%4][x%4]-.5)*.32
            col=N_HI if v<.14 else N_MID if v<.42 else NAVY if v<.82 else N_DARK
            if bevel:
                l=x>0 and not op[y,x-1]; u=y>0 and not op[y-1,x]
                if l or u: col=N_HI2 if v<.5 else N_HI
            out[y,x]=col
    return Image.fromarray(out,'RGBA')

def outline(im,color=OUT):
    a=np.array(im); al=a[...,3]>0; p=np.pad(al,1)
    nb=p[:-2,1:-1]|p[2:,1:-1]|p[1:-1,:-2]|p[1:-1,2:]; e=nb&~al
    a[e]=color; return Image.fromarray(a,'RGBA')

def stack(base,*layers):
    for l in layers: base=Image.alpha_composite(base,l)
    return base

def up(im,k): return im.resize((im.width*k,im.height*k),Image.NEAREST)

# ========================= IN-GAME BODY (140x190, faces left, 8x -> 1120x1520) =========================
def make_body():
    W,H=140,190
    coat=Cv(W,H)
    coat.poly([(62,76),(85,76),(100,79),(110,85),(116,91),(119,101),(118,116),(114,130),(116,150),(119,170),(118,190),(26,190),(29,170),(32,150),(34,130),(30,116),(28,101),(31,91),(38,83),(50,78)],NAVY)
    coat_i=shade_navy(coat.im,28,119)
    cd=Cv(W,H); cd.im=coat_i; cd.d=ImageDraw.Draw(cd.im)
    for y in range(84,130): cd.px(74,y,N_HI)
    for x in range(33,116): cd.px(x,130,N_HI)
    for y in range(131,190): cd.px(74,y,N_HI)
    cd.line([(74,133),(52,189)],N_MID); cd.line([(74,133),(97,189)],N_MID)
    for x in range(48,101): cd.px(x,89+int(((x-74)/26)**2*4),N_HI)
    cd.line([(37,100),(41,128)],N_HI); cd.line([(111,100),(107,128)],N_HI)
    # far arm hanging (right side) + glove
    arm=Cv(W,H); arm.poly([(109,87),(116,91),(119,101),(121,122),(121,141),(113,142),(112,118),(110,101)],NAVY)
    arm_i=shade_navy(arm.im,109,121,bevel=False); ad=Cv(W,H); ad.im=arm_i; ad.d=ImageDraw.Draw(ad.im)
    for y in range(92,141): ad.px(110+ (1 if y>118 else 0),y,N_DARK)
    ad.rect(113,141,121,144,WHITE); ad.rect(113,144,121,144,W2)
    ad.poly([(113,145),(121,145),(122,152),(119,157),(114,155),(113,150)],WHITE)
    for y in range(146,155): ad.px(121,y,W2)
    ad.px(116,150,W2); ad.px(118,152,W2)
    # neck + collar
    nk=Cv(W,H); nk.poly([(66,71),(82,71),(85,80),(63,80)],SKIN2); nk.poly([(63,76),(86,76),(88,81),(61,81)],WHITE); nk.rect(61,80,88,80,W2)
    # head (profile, faces left; reference: full round face, short dark hair, thick brows, closed smile)
    hd=Cv(W,H)
    hd.poly([(58,46),(57,50),(56,53),(53,57),(51,60),(52,62),(55,63),(55,66),(56,69),(58,73),(62,76),(70,78),(80,77),(87,71),(90,60),(90,46)],SKIN)
    for x in range(56,90):
        for y in range(73,79):
            if hd.im.getpixel((x,y))[3] and ((x+y)%2==0 or y>=75): hd.px(x,y,SKIN2)
    for y in range(48,72):
        for x in range(86,91):
            if hd.im.getpixel((x,y))[3] and (x>=88 or (x+y)%2==0): hd.px(x,y,SKIN2)
    for x in range(54,92):
        for y in (50,51):
            if hd.im.getpixel((x,y))[3]: hd.px(x,y,SKIN3 if y==50 else SKIN2)   # brim shadow on forehead
    hd.ell(63,63,3,2,BLUSH); hd.ell(66,66,1,1,BLUSH)
    hd.rect(59,54,61,55,WHITE); hd.px(59,54,HAIR); hd.px(59,55,C('#10080A')); hd.px(60,55,C('#5B3A2A')); hd.px(60,54,C('#5B3A2A'))
    hd.rect(57,51,63,51,HAIR); hd.rect(58,50,64,50,HAIR); hd.px(56,52,HAIR)
    hd.px(53,61,SKIN3); hd.px(54,60,SKIN2); hd.px(55,57,SKIN2); hd.px(55,58,SKIN2)
    for p in [(56,66),(57,67),(58,67),(59,67),(60,66),(61,65)]: hd.px(*p,MOUTH)
    hd.px(58,68,LIP); hd.px(59,68,LIP); hd.px(62,64,SKIN2)
    hd.ell(79,60,2,3,SKIN2); hd.px(79,60,SKIN3); hd.px(79,61,SKIN3)
    hd.poly([(62,46),(90,46),(90,63),(87,71),(84,68),(82,62),(79,56),(73,52),(67,50)],HAIR)
    for p in [(66,47),(68,48),(71,47),(75,47),(79,48),(83,49),(86,52),(86,56),(84,60)]: hd.px(*p,HAIR2)
    for p in [(70,49),(77,51),(81,54)]: hd.px(*p,HAIR3)
    # hat
    ht=Cv(W,H); ht.ell(73,46,23,4,NAVY); ht.poly([(59,10),(61,8),(85,8),(87,10),(89,45),(57,45)],NAVY)
    ht_i=shade_navy(ht.im,56,90); hh=Cv(W,H); hh.im=ht_i; hh.d=ImageDraw.Draw(hh.im)
    hh.rect(57,36,89,40,N_HI); hh.rect(57,36,89,36,N_HI2); hh.rect(57,40,89,40,N_MID)
    hh.ell(73,8,13,2,N_HI2); hh.ell(73,8,10,1,N_MID)
    hh.line([(61,13),(60,33)],N_HI2); hh.line([(62,13),(61,33)],N_HI)
    for x in range(51,96): hh.px(x,49,N_DARK)
    body=stack(Image.new('RGBA',(W,H),(0,0,0,0)),coat_i,arm_i if False else ad.im,nk.im,hd.im,hh.im)
    return outline(body)

# ========================= ARM + WAND (165x75, points LEFT, pivot (152,38), 8x -> 1320x600) =========================
PIV=(152,38)
def make_arm():
    W,H=165,75; px0,py0=PIV
    sl=Cv(W,H); sl.poly([(px0,27),(124,31),(124,45),(px0,49)],NAVY); sl.ell(px0,py0,11,11,NAVY)
    sl_i=shade_navy(sl.im,112,164); s=Cv(W,H); s.im=sl_i; s.d=ImageDraw.Draw(s.im)
    s.line([(146,31),(128,34)],N_HI); s.line([(146,45),(128,42)],N_MID); s.line([(140,38),(126,38)],N_MID)
    s.rect(120,32,123,44,WHITE); s.rect(120,44,123,44,W2); s.rect(120,32,120,44,W2)
    # gun body + grip + trigger
    g=Cv(W,H); g.rect(90,34,112,41,NAVY); g.poly([(104,41),(98,41),(95,56),(97,59),(102,59),(106,53)],NAVY); g.line([(94,42),(93,45),(94,47)],NAVY)
    g_i=shade_navy(g.im,90,112); gd=Cv(W,H); gd.im=g_i; gd.d=ImageDraw.Draw(gd.im)
    gd.rect(92,36,98,37,BLUE); gd.px(93,38,BLUE2); gd.circle=None
    gd.ell(100,58,2,2,ST3); gd.px(100,58,BLUE2)
    # glove over the grip
    gl=Cv(W,H); gl.ell(112,38,8,7,WHITE); gl.ell(116,33,4,2,WHITE)
    for x in (106,109,112): gl.line([(x,34),(x,43)],W2)
    gl.rect(106,44,118,44,W2)
    # wand
    wd=Cv(W,H); wd.rect(36,37,92,37,ST1); wd.rect(36,38,92,38,ST2)
    for xx in (66,48): wd.rect(xx,35,xx+2,40,W2)
    wd.rect(28,35,35,40,NAVY); nz=shade_navy(wd.im,28,35,bevel=False); wd.im=nz; wd.d=ImageDraw.Draw(wd.im)
    wd.rect(28,35,35,35,N_HI2); wd.rect(26,36,27,39,BLUE); wd.rect(24,37,25,38,BLUE2)
    arm=stack(Image.new('RGBA',(W,H),(0,0,0,0)),wd.im,gd.im,sl_i if False else s.im,gl.im)
    # re-order: sleeve under glove, gun under glove
    return outline(arm)

# ========================= PORTRAITS (150x190, 8x -> 1200x1520) =========================
def make_portrait(expr):
    W,H=150,190
    body=Cv(W,H); body.poly([(14,190),(17,162),(30,143),(55,131),(75,150),(95,131),(120,143),(133,162),(136,190)],NAVY)
    b_i=shade_navy(body.im,14,136); bd=Cv(W,H); bd.im=b_i; bd.d=ImageDraw.Draw(bd.im)
    bd.poly([(56,131),(75,164),(66,178),(46,152)],N_MID); bd.poly([(94,131),(75,164),(84,178),(104,152)],N_DARK)
    bd.line([(56,131),(66,178)],N_HI2); bd.line([(94,131),(84,178)],N_HI)
    nk=Cv(W,H); nk.poly([(64,116),(86,116),(88,130),(62,130)],SKIN2)
    nk.poly([(62,124),(75,152),(88,124),(88,128),(75,140),(62,128)],WHITE); nk.poly([(60,124),(75,134),(64,132)],WHITE); nk.poly([(90,124),(75,134),(86,132)],WHITE)
    for y in range(128,148): nk.px(75,y,W2)
    nk.poly([(75,135),(62,129),(62,142)],NAVY); nk.poly([(75,135),(88,129),(88,142)],NAVY); nk.rect(73,131,77,139,N_MID)
    nk.line([(64,131),(73,135)],N_HI2); nk.line([(77,135),(86,131)],N_HI)
    fc=Cv(W,H)
    fc.poly([(51,64),(49,80),(49,94),(54,106),(62,116),(75,121),(88,116),(96,106),(101,94),(101,80),(99,64)],SKIN)
    fc.ell(47,88,3,6,SKIN2); fc.ell(103,88,3,6,SKIN2); fc.px(47,88,SKIN3); fc.px(103,88,SKIN3)
    for y in range(110,122):
        for x in range(56,96):
            if fc.im.getpixel((x,y))[3] and (y>=117 or (x+y)%2==0): fc.px(x,y,SKIN2)
    for y in range(70,112):
        for x in list(range(49,53))+list(range(98,102)):
            if fc.im.getpixel((x,y))[3] and (x+y)%2==0: fc.px(x,y,SKIN2)
    strong = expr=='win'
    fc.ell(57,100,4,2,BLUSH); fc.ell(93,100,4,2,BLUSH)
    if strong: fc.ell(56,99,5,3,BLUSH); fc.ell(94,99,5,3,BLUSH)
    # nose
    for y in range(90,100): fc.px(73,y,SKIN2)
    fc.px(72,100,SKIN3); fc.px(78,100,SKIN3); fc.px(73,101,SKIN2); fc.px(77,101,SKIN2); fc.rect(74,99,76,99,C('#F8CDB0'))
    # eyes + brows
    for cx in (63,87):
        if expr=='win':
            for dx,dy in [(-3,2),(-2,1),(-1,0),(0,0),(1,0),(2,1),(3,2)]: fc.px(cx+dx,86+dy-1,C('#2A1A1C')); fc.px(cx+dx,86+dy,C('#2A1A1C'))
        else:
            fc.rect(cx-3,84,cx+3,87,WHITE); fc.rect(cx-1,84,cx+1,87,C('#5B3A2A')); fc.rect(cx,85,cx,86,C('#10080A')); fc.px(cx-1,84,WHITE)
            fc.rect(cx-4,83,cx+4,83,C('#2A1A1C')); fc.px(cx-4,84,C('#2A1A1C')); fc.px(cx+4,84,C('#2A1A1C'))
            fc.rect(cx-3,88,cx+3,88,SKIN2)
    if expr=='oops':
        fc.line([(56,82),(68,77)],HAIR,3); fc.line([(94,82),(82,77)],HAIR,3)
    else:
        dy=-3 if expr=='win' else 0
        fc.line([(56,80+dy),(62,78+dy),(68,79+dy)],HAIR,3); fc.line([(82,79+dy),(88,78+dy),(94,80+dy)],HAIR,3)
    # mouth
    if expr=='smile':
        for x in range(66,85):
            y=107+round(3*(1-((x-75)/9.5)**2)); fc.px(x,y,MOUTH)
        for x in range(70,81): fc.px(x,107+round(3*(1-((x-75)/9.5)**2))+1,LIP)
        fc.px(64,106,SKIN2); fc.px(86,106,SKIN2)
    elif expr=='win':
        fc.poly([(64,106),(86,106),(84,114),(78,118),(72,118),(66,114)],DEEP)
        fc.rect(66,106,84,108,TEETH); fc.rect(66,109,84,109,W2); fc.ell(75,115,5,2,TONGUE)
        fc.px(63,105,SKIN2); fc.px(87,105,SKIN2)
    else:
        for x in range(67,84):
            y=111-round(3*(1-((x-75)/8.5)**2)); fc.px(x,y,MOUTH)
        fc.px(66,112,SKIN2); fc.px(84,112,SKIN2)
    hr=Cv(W,H)
    hr.poly([(50,68),(50,60),(56,55),(94,55),(100,60),(100,68),(97,66),(94,62),(75,61),(56,62),(53,66)],HAIR)
    hr.rect(50,60,52,76,HAIR); hr.rect(98,60,100,76,HAIR)
    for x in range(58,93,4): hr.px(x,57+(x//4)%2,HAIR2)
    for x in (64,76,88): hr.px(x,58,HAIR3)
    ht=Cv(W,H); ht.ell(75,54,45,5,NAVY); ht.poly([(52,12),(54,9),(96,9),(98,12),(100,54),(50,54)],NAVY)
    h_i=shade_navy(ht.im,50,100); hh=Cv(W,H); hh.im=h_i; hh.d=ImageDraw.Draw(hh.im)
    hh.rect(50,44,100,49,N_HI); hh.rect(50,44,100,44,N_HI2); hh.rect(50,49,100,49,N_MID)
    hh.ell(75,10,22,3,N_HI2); hh.ell(75,10,18,2,N_MID); hh.line([(56,16),(55,42)],N_HI2); hh.line([(57,16),(56,42)],N_HI)
    for x in range(32,119): hh.px(x,59,N_DARK)
    sweat=Cv(W,H)
    if expr=='oops':
        sweat.poly([(105,72),(108,78),(107,81),(103,81),(102,78)],BLUE2); sweat.px(104,79,WHITE); sweat.px(104,80,BLUE)
    im=stack(Image.new('RGBA',(W,H),(0,0,0,0)),b_i if False else bd.im,nk.im,fc.im,hr.im,hh.im,sweat.im)
    return outline(im)

# ========================= LOGO POSE (pixelised from the supplied logo) =========================
def classify(rgb):
    r,g,b=[int(v) for v in rgb]; lum=(r+g+b)/3
    if lum<80: return NAVY
    if b-r>28 and lum>120: return BLUE2 if lum>185 else BLUE
    if lum>=205: return WHITE
    if lum>=150: return ST2
    return ST3
def make_logo_pose():
    src=Image.open('tools/logo_source.png').convert('RGBA')
    sm=src.resize((111,186),Image.BOX); a=np.array(sm); W,H=111,186
    out=np.zeros((H,W,4),np.uint8)
    for y in range(H):
        for x in range(W):
            if a[y,x,3]>=96: out[y,x]=classify(a[y,x,:3])
    im=Image.fromarray(out,'RGBA'); im=shade_navy(im,20,100)
    c=Cv(W,H); c.im=im; c.d=ImageDraw.Draw(c.im)
    # --- face from the reference photo (round, full cheeks, dark swept hair, thick brows, closed smile)
    c.poly([(62,25),(80,25),(81,30),(80,36),(77,39),(65,39),(62,34)],SKIN)
    c.rect(62,24,80,26,HAIR); c.rect(62,27,63,29,HAIR); c.rect(79,27,80,29,HAIR)
    for p in [(65,24),(69,24),(73,24),(77,25)]: c.px(*p,HAIR2)
    c.rect(65,28,68,28,HAIR); c.rect(74,28,77,28,HAIR); c.px(64,29,HAIR); c.px(78,29,HAIR)
    c.px(66,30,WHITE); c.px(67,30,C('#2A1A1C')); c.px(75,30,WHITE); c.px(74,30,C('#2A1A1C'))
    c.px(70,32,SKIN2); c.px(71,33,SKIN2); c.px(70,33,SKIN3)
    for p in [(67,35),(68,36),(69,36),(70,36),(71,36),(72,36),(73,36),(74,35)]: c.px(*p,MOUTH)
    c.px(65,34,BLUSH); c.px(66,34,BLUSH); c.px(76,34,BLUSH); c.px(77,34,BLUSH)
    for x in range(64,79): c.px(x,38,SKIN2)
    c.px(62,32,SKIN2); c.px(62,33,SKIN2); c.px(80,32,SKIN2); c.px(80,33,SKIN2)
    return outline(c.im)

if __name__=='__main__':
    body=make_body(); arm=make_arm(); logo=make_logo_pose(); ports={k:make_portrait(k) for k in ('smile','win','oops')}
    up(body,8).save(OUTDIR+'sir_bill_body.png'); up(arm,8).save(OUTDIR+'sir_bill_arm_wand.png'); up(logo,6).save(OUTDIR+'sir_bill_logo_pose.png')
    for k,v in ports.items(): up(v,8).save(OUTDIR+f'sir_bill_portrait_{k}.png')
    sheet=Image.new('RGBA',(1800,640),(40,86,128,255))
    sheet.alpha_composite(up(logo,3),(10,20))
    for i,k in enumerate(('smile','win','oops')): sheet.alpha_composite(up(ports[k],3),(350+i*450,20))
    sheet.convert('RGB').save(OUTDIR+'preview_sprites.png')
    print('ok',body.size,arm.size,logo.size)
