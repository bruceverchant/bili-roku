from pathlib import Path
from PIL import Image,ImageDraw,ImageFont
import zipfile, hashlib
root=Path(__file__).resolve().parent.parent
(root/'dist').mkdir(exist_ok=True)
assert not (root/'app/diagnostics.json').exists(), 'Refusing diagnostic content in release'
assert not (root/'app/components/Diagnostics.brs').exists(), 'Refusing diagnostic content in release'
font=root/'app/fonts/NotoSansSC.ttf'
for size,name in [((290,218),'icon-hd.png'),((540,405),'icon-fhd.png')]:
 im=Image.new('RGB',size,'#101014');d=ImageDraw.Draw(im)
 d.text((size[0]/2,size[1]/2-10),'bilibili',font=ImageFont.truetype(str(font),int(size[0]*.17)),anchor='mm',fill='#FB7299')
 d.text((size[0]/2,size[1]*.79),'Roku',font=ImageFont.truetype(str(font),int(size[0]*.075)),anchor='mm',fill='#FFFFFF')
 im.save(root/'app/images'/name)
with zipfile.ZipFile(root/'dist/bili-roku.zip','w',zipfile.ZIP_DEFLATED) as z:
 for p in sorted((root/'app').rglob('*')):
  if p.is_file():z.write(p,p.relative_to(root/'app'))
p=root/'dist/bili-roku.zip'
print(p,p.stat().st_size,hashlib.sha256(p.read_bytes()).hexdigest())
