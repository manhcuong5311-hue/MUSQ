from PIL import Image, ImageDraw, ImageFilter, ImageChops
src=Image.open('/private/tmp/claude-501/-Users-sammanhcuong-Developer/2105c162-c7f1-4147-9283-e897fbcf1e7a/images/1.webp').convert('RGB')
m=Image.open('mask_1.png').convert('L')
cx,cy,rx,ry=318,228,163,162
def ell(grow,feather):
    e=Image.new('L',src.size,0); ImageDraw.Draw(e).ellipse((cx-rx-grow,cy-ry-grow,cx+rx+grow,cy+ry+grow),fill=255)
    return e.filter(ImageFilter.GaussianBlur(feather)) if feather else e
top_r=Image.new('L',src.size,0); ImageDraw.Draw(top_r).rectangle((0,0,src.size[0],345),fill=255)
head=src.copy(); head.putalpha(ImageChops.multiply(m,ImageChops.lighter(ell(0,1.0),top_r)))
body_a=ImageChops.subtract(m,ImageChops.multiply(m,ImageChops.lighter(ell(4,0),top_r)))
# neck column behind the chin, shaded from the visible neck
samp=[src.getpixel((x,y)) for x in range(330,395,4) for y in range(388,398,3)]
base=tuple(sum(c[i] for c in samp)//len(samp) for i in range(3))
neck=Image.new('RGB',src.size,base); shade=Image.new('L',src.size,0); sd=ImageDraw.Draw(shade)
top=cy+60
for y in range(int(top),400):                       # darker toward the chin (shadow under the head)
    t=(y-top)/(400-top); sd.line((0,y,src.size[0],y),fill=int(150*(1-t)))
neck=Image.composite(Image.new('RGB',src.size,(20,20,22)),neck,shade)
na=Image.new('L',src.size,0); ImageDraw.Draw(na).polygon([(cx-62,top),(cx+62,top),(cx+92,402),(cx-92,402)],fill=255)
na=ImageChops.multiply(na.filter(ImageFilter.GaussianBlur(3)),ImageChops.invert(body_a))
body=src.copy(); body.putalpha(body_a)
nl=neck.copy(); nl.putalpha(na)
out=Image.new('RGBA',src.size,(0,0,0,0)); out.alpha_composite(nl); out.alpha_composite(body)
head.save('head_full.png'); out.save('body_full.png')
bg=Image.new('RGBA',src.size,(255,0,255,255)); bg.alpha_composite(out)
bg.crop((130,230,520,460)).resize((780,460)).save('neck_check.png')
# test tilt composite
for ang,dy,name in ((6,-6,'tiltL'),(-6,4,'tiltR')):
    h=head.rotate(ang,center=(cx,cy+ry*0.85),resample=Image.BICUBIC,translate=(0,dy))
    c=Image.new('RGBA',src.size,(34,34,38,255)); c.alpha_composite(out); c.alpha_composite(h)
    c.crop((20,40,620,1000)).resize((300,480)).save(name+'.png')
a=Image.open('tiltL.png'); b=Image.open('tiltR.png'); c=Image.new('RGB',(610,480),'white'); c.paste(a,(0,0)); c.paste(b,(310,0)); c.save('tilts.png')
