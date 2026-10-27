from pathlib import Path
from collections import Counter
import re,xml.etree.ElementTree as ET,zipfile,json
from fontTools.ttLib import TTFont
root=Path(__file__).resolve().parent.parent
manifest=dict(line.split('=',1) for line in (root/'app/manifest').read_text().splitlines() if '=' in line)
version='.'.join(str(int(manifest[key])) for key in ['major_version','minor_version','build_version'])
assert version==json.loads((root/'package.json').read_text())['version'], 'Manifest/package version mismatch'
text=(root/'app/components/Strings.brs').read_text()
en=text.split('en: {',1)[1].split('zh: {',1)[0]
zh=text.split('zh: {',1)[1].split('function L(',1)[0]
pattern=r'(\w+)\s*:\s*"([^"\n]*)"'
a=re.findall(pattern,en);b=re.findall(pattern,zh)
assert set(k for k,v in a)==set(k for k,v in b),'Language key mismatch'
for values in (a,b):
 duplicates=[key for key,count in Counter(k for k,v in values).items() if count>1]
 assert not duplicates,duplicates
bundled_font=TTFont(root/'app/fonts/NotoSansSC.ttf')
cmap=bundled_font.getBestCmap()
metrics=json.loads((root/'app/fontmetrics.json').read_text())
assert metrics['unitsPerEm']==bundled_font['head'].unitsPerEm
for code,glyph in cmap.items():
 assert metrics['advances'].get(str(code),metrics['defaultAdvance'])==bundled_font['hmtx'][glyph][0], 'Font metrics out of sync'
missing=sorted({ord(char) for _,value in a+b for char in value if ord(char)>32 and ord(char) not in cmap})
assert not missing,[f'U+{x:04X}' for x in missing]
for p in (root/'app').rglob('*.xml'):ET.parse(p)
for p in (root/'app').rglob('*.brs'):
 assert ('rokudev' + ':') not in p.read_text(),'Developer password found in app source'
with zipfile.ZipFile(root/'dist/bili-roku.zip') as z:
 assert z.testzip() is None
 assert 'manifest' in z.namelist()
 assert not any('diagnostic' in name.lower() for name in z.namelist()), 'Diagnostic file in release'
 for name in z.namelist():
  if name.endswith(('.brs','.xml')):
   assert b'[DEV-PLAY]' not in z.read(name) and b'[BILI-TEST]' not in z.read(name), name
 assert all(not name.startswith('/') and '..' not in Path(name).parts for name in z.namelist())
print(f'PASS: {len(a)} language keys in each locale, all interface glyphs covered, XML valid, ZIP integrity/root valid')
