# Decodes captured LCD SysEx the way the MPC does and pastes the tiles together. usage: lcd_view.py out.png a.syx b.syx ...
import sys,io
from PIL import Image
def screen(path):
    im=Image.new('RGB',(160,80),(255,0,255)); d=open(path,'rb').read()
    for m in d.split(b"\xF7")[:-1]:
        assert m[:5]==bytes([0xF0,0x47,0x7F,0x4A,4]),m[:5]; b=m[7:]; assert m[5]*128+m[6]==len(b)
        o=bytearray()
        for i in range(0,len(b),8): o+=bytes(x|((b[i]>>j&1)<<7) for j,x in enumerate(b[i+1:i+8]))
        n=o[5]|o[6]<<8; png=bytes(o[7:]); assert len(png)==n and o[0]==0x20,(len(png),n)
        t=Image.open(io.BytesIO(png)); t.load(); im.paste(t.convert('RGB'),(o[1],o[3]))
    return im
f=sys.argv[2:]; S=3; sheet=Image.new('RGB',(2*(160*S+12)+12,((len(f)+1)//2)*(80*S+12)+12),(90,90,95))
for i,p in enumerate(f): sheet.paste(screen(p).resize((160*S,80*S),0),(12+i%2*(160*S+12),12+i//2*(80*S+12)))
sheet.save(sys.argv[1]); print(len(f),'screens decoded')
