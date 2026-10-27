import os,socket,time,re,urllib.request
from pathlib import Path
root=Path('evidence')
manager=urllib.request.HTTPPasswordMgrWithDefaultRealm()
base='http://100.78.120.106:18080/'
manager.add_password(None,base,'rokudev',os.environ['BILI_DEV_PASSWORD'])
opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPDigestAuthHandler(manager))
body=b'--capture\r\nContent-Disposition: form-data; name="mysubmit"\r\n\r\nScreenshot\r\n--capture--\r\n'
def capture(name):
 req=urllib.request.Request(base+'plugin_inspect',data=body,headers={'Content-Type':'multipart/form-data; boundary=capture'})
 html=opener.open(req,timeout=12).read()
 if b'Screenshot ok' not in html:raise RuntimeError('Screenshot endpoint did not confirm success')
 (root/(name+'.jpg')).write_bytes(opener.open(base+'pkgs/dev.jpg',timeout=12).read())
 print('CAPTURE '+name,flush=True)
s=socket.create_connection(('100.78.120.106',18085),timeout=5);s.settimeout(.3)
try:
 while s.recv(8192):pass
except socket.timeout:pass
s.settimeout(1)
print('CAPTURE READY',flush=True)
names={41:'current-danmaku-modes',49:'current-seek-preview',43:'current-pinyin-keyboard',44:'current-custom-confirmation',45:'current-native-keyboard',46:'current-english-keyboard',47:'current-danmaku-settings',48:'current-english-detail'}
seen=set();buffer='';end=time.monotonic()+180
with (root/'visual-validation.log').open('w') as log:
 while time.monotonic()<end:
  try:
   chunk=s.recv(8192)
   if not chunk:break
   buffer+=chunk.decode(errors='replace')
   while '\n' in buffer:
    line,buffer=buffer.split('\n',1)
    if '[BILI-TEST]' in line:
     log.write(line+'\n');log.flush();print(line,flush=True)
     match=re.search(r'phase\s+(\d+)',line)
     if match:
      phase=int(match.group(1))
      if phase in names and phase not in seen:
       seen.add(phase);time.sleep(2 if phase==41 else 1)
       try:capture(names[phase])
       except Exception as exc:print('CAPTURE FAILED '+str(exc),flush=True)
     if 'VISUAL REPORT' in line:
      time.sleep(1);capture('current-chinese-detail');s.close();raise SystemExit(0)
    elif 'runtime error' in line or 'Type Mismatch' in line or 'Tried to set nonexistent' in line:
     print(line,flush=True)
     log.write(line+'\n');log.flush()
  except socket.timeout:pass
s.close()
