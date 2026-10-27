import socket,time,re
from pathlib import Path
end=time.monotonic()+180
out=Path('evidence/runtime.log').open('w')
s=socket.create_connection(('100.78.120.106',18085),timeout=5);s.settimeout(2)
buffer=''
while time.monotonic()<end:
 try:
  data=s.recv(8192)
  if not data:break
  buffer+=data.decode(errors='replace')
  while '\n' in buffer:
   line,buffer=buffer.split('\n',1)
   line=re.sub(r'https?://[^\s\"<>]+','<URL>',line)
   if any(x in line.lower() for x in ('sessdata','bili_jct','authorization:','cookie:')): line='<REDACTED>'
   out.write(line+'\n');out.flush()
   if any(x in line for x in ('BILI-TEST','runtime error','Type Mismatch','VODStart','Tried to','Backtrace','pkg:/components/')):print(line,flush=True)
 except socket.timeout:pass
s.close();out.close()
