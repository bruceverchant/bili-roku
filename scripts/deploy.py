"""Install on a development-enabled Roku. Password is never written to disk."""
import argparse, getpass, os, secrets, urllib.request, urllib.error
from pathlib import Path
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--host',default='192.168.0.5',help='TV address, optionally host:port')
p.add_argument('--archive',type=Path,default=Path(__file__).resolve().parent.parent/'dist/bili-roku.zip')
a=p.parse_args()
base='http://'+a.host+'/'
password=os.environ.get('BILI_DEV_PASSWORD') or getpass.getpass('Roku developer password: ')
manager=urllib.request.HTTPPasswordMgrWithDefaultRealm();manager.add_password(None,base,'rokudev',password)
digest=urllib.request.HTTPDigestAuthHandler(manager)
opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),digest)
# Challenge before uploading: this server closes unauthenticated large POSTs.
plain=urllib.request.build_opener(urllib.request.ProxyHandler({}))
challenge=None
try:
 plain.open(base,timeout=15).close()
except urllib.error.HTTPError as error:
 if error.code != 401:raise
 header=error.headers['WWW-Authenticate']
 challenge=urllib.request.parse_keqv_list(urllib.request.parse_http_list(header.split(' ',1)[1]))
 error.close()
boundary='bili-'+secrets.token_hex(12)
parts=[]
for name,value in [('mysubmit',b'Install'),('passwd',b'')]:
 parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="{name}"\r\n\r\n'.encode()+value+b'\r\n')
parts.append(f'--{boundary}\r\nContent-Disposition: form-data; name="archive"; filename="bili-roku.zip"\r\nContent-Type: application/zip\r\n\r\n'.encode()+a.archive.read_bytes()+b'\r\n')
parts.append(f'--{boundary}--\r\n'.encode())
request=urllib.request.Request(base+'plugin_install',data=b''.join(parts),headers={'Content-Type':'multipart/form-data; boundary='+boundary})
if challenge:
 request.add_header('Authorization','Digest '+digest.get_authorization(request,challenge))
html=opener.open(request,timeout=60).read().decode(errors='replace')
if 'Install Success' not in html and 'Identical to previous' not in html:raise SystemExit('Installation not confirmed. Inspect the TV developer page.')
print('Install confirmed: '+a.archive.name)
