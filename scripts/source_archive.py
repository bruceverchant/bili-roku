from pathlib import Path
import zipfile,hashlib,json,shutil
root=Path(__file__).resolve().parent.parent
output=root/'dist/bili-roku-source.zip'
if output.exists():
 with zipfile.ZipFile(output) as old:
  previous=json.loads(old.read('bili-roku/package.json'))['version']
 current=json.loads((root/'package.json').read_text())['version']
 baseline=root/('evidence/baseline-'+previous+'-source.zip')
 if previous!=current and not baseline.exists():
  baseline.parent.mkdir(exist_ok=True);shutil.copy2(output,baseline)
with zipfile.ZipFile(output,'w',zipfile.ZIP_DEFLATED) as archive:
 for folder in ['app','assets','scripts','docs','tests']:
  for path in sorted((root/folder).rglob('*')):
   if path.is_file() and '__pycache__' not in path.parts:archive.write(path,Path('bili-roku')/path.relative_to(root))
 for name in ['README.md','PRODUCT.md','DESIGN.md','THIRD_PARTY.md','package.json','package-lock.json','.gitignore']:
  archive.write(root/name,Path('bili-roku')/name)
sums=[]
for name in ['bili-roku.zip','bili-roku-source.zip']:
 path=root/'dist'/name
 sums.append(hashlib.sha256(path.read_bytes()).hexdigest()+'  '+name)
 print(name,path.stat().st_size)
(root/'dist/SHA256SUMS').write_text('\n'.join(sums)+'\n')
