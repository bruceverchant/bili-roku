"""Exercise the actual settings navigation on TV without altering stored preferences."""
import argparse,os,subprocess,socket,tempfile,zipfile,shutil,time,urllib.request,re,secrets
from pathlib import Path
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser(description=__doc__);p.add_argument('--case',choices=['settings','player','social','playback','danmaku','layers'],default='settings');p.add_argument('--require-format',choices=['any','dash','mp4'],default='any');p.add_argument('--bvid',default='BV1hcno6hEcW');p.add_argument('--variant',choices=['original','browser-agent','no-media-cookie','omit-video-codec','media-ranges','generic-avc','mp4-no-cookie'],default='original');p.add_argument('--baseline',type=Path);p.add_argument('--host',default='192.168.0.5');p.add_argument('--console-host',default='192.168.0.5');p.add_argument('--console-port',type=int,default=8085);a=p.parse_args()
probe='''
sub settingsRegressionProbe()
    normalized = normalizePreferences({nextEpisode: false, sync: "bad", dmBlocked: [1]})
    if normalized.nextEpisode <> false or normalized.sync <> true or normalized.dmBlocked.Count() <> 0
        print "[SETTINGS-PROBE] FAIL preference migration"
        return
    end if
    m.nav = 7
    activateNavigation()
    for i = 1 to 22
        onKeyEvent("down", true)
    end for
    showDanmakuSettings()
    for i = 1 to 15
        onKeyEvent("down", true)
    end for
    showSettings()
    print "[SETTINGS-PROBE] PASS settings entry, scrolling, danmaku, return"
end sub
'''
if a.case in ['player','social','playback','danmaku','layers']:probe=(root/('tests/on-device/'+a.case+'_probe.brs')).read_text()
probe=probe.replace('__TARGET_BVID__',a.bvid).replace('__REQUIRE_FORMAT__',a.require_format)
run_id='[PROBE-RUN] '+secrets.token_hex(8)
with tempfile.TemporaryDirectory(prefix='bili-settings-test-') as tmp:
 stage=Path(tmp)/'app'
 if a.baseline:
  with zipfile.ZipFile(a.baseline) as baseline:
   for name in baseline.namelist():
    if name.startswith('bili-roku/app/'):
     target=stage/Path(name).relative_to('bili-roku/app');target.parent.mkdir(parents=True,exist_ok=True);target.write_bytes(baseline.read(name))
 else:shutil.copytree(root/'app',stage)
 source=stage/'components/BiliScene.brs';text=source.read_text();needle='        m.device = r.device\n        m.items = r.items\n        drawFeed()';assert needle in text
 text=text.replace(needle,needle+'\n        settingsRegressionProbe()',1)
 if a.case in ['player','social','playback','danmaku','layers']:text=text.replace('sub tick()','sub tick()\n    if m.probeRunning = true then playerRegressionTick()')
 if a.case == 'playback':text=text.replace('sub videoStateChanged()','sub videoStateChanged()\n    playbackErrorProbe()',1)
 if a.variant in ['no-media-cookie','mp4-no-cookie']:text=text.replace('    if result.cookie <> "" then agent.AddHeader("Cookie", result.cookie)\n','')
 if a.case in ['danmaku','layers']:text=text.replace('    if r.action = "heartbeat" then return','    if r.action = "danmaku" and m.probeSynthetic = true then return\n    if r.action = "heartbeat" then return',1)
 text=text.replace("sub init()", "sub init()\n    print \""+run_id+"\"",1)
 source.write_text(text+probe)
 if a.case == 'playback':
  task=stage/'components/ApiTask.brs';tasktext=task.read_text()
  tasktext=tasktext.replace('                r.quality = chosen.id','                print "[PLAYBACK-PROBE] video quality="; chosen.id; " size="; chosen.width; "x"; chosen.height; " codec="; chosen.codecs; " fps="; chosen.frame_rate\n                print "[PLAYBACK-PROBE] audio codec="; audios[0].codecs; " mime="; audios[0].mime_type\n                r.quality = chosen.id')
  task.write_text(tasktext)
 if a.variant == 'omit-video-codec':
  task=stage/'components/ApiTask.brs';tasktext=task.read_text()
  needle='    if kind = "video" then attrs = attrs + '
  override='    if kind = "video" then attrs = " id=" + Chr(34) + xml(rep.id) + Chr(34) + " bandwidth=" + Chr(34) + xml(rep.bandwidth) + Chr(34)\n'
  assert needle in tasktext
  task.write_text(tasktext.replace(needle,override+needle,1))
 if a.variant == 'media-ranges':
  task=stage/'components/ApiTask.brs';tasktext=task.read_text()
  tasktext=tasktext.replace('                r.quality = chosen.id', '''                probeMediaRange(S(fallback(chosen.baseUrl, chosen.base_url)), "video-primary")
                alternatives = Arr(fallback(chosen.backupUrl, chosen.backup_url))
                if alternatives.Count() > 0 then probeMediaRange(S(alternatives[0]), "video-backup")
                probeMediaRange(S(fallback(audios[0].baseUrl, audios[0].base_url)), "audio-primary")
                r.quality = chosen.id''',1)
  task.write_text(tasktext+'\n'+(root/'tests/on-device/media_probe.brs').read_text())
 if a.variant == 'generic-avc':
  task=stage/'components/ApiTask.brs';tasktext=task.read_text()
  tasktext=tasktext.replace('    attrs = " id="', '    codec = S(rep.codecs)\n    if kind = "video" and Left(codec, 5) = "avc1." then codec = "avc1"\n    attrs = " id="',1).replace('xml(rep.codecs)', 'xml(codec)',1)
  task.write_text(tasktext)
 if a.variant == 'mp4-no-cookie':
  task=stage/'components/ApiTask.brs';task.write_text(task.read_text().replace('        fnval = "16"','        fnval = "1"',1))
 if a.variant == 'browser-agent':
  task=stage/'components/ApiTask.brs';task.write_text(task.read_text().replace('userAgent: "Mozilla/5.0"','userAgent: "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36"'))
 archive=Path(tmp)/'settings-probe.zip'
 with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED) as z:
  for file in sorted(stage.rglob('*')):
   if file.is_file():z.write(file,file.relative_to(stage))
 console=socket.create_connection((a.console_host,a.console_port),timeout=8);console.settimeout(.2)
 try:
  while console.recv(16384):pass
 except socket.timeout:pass
 subprocess.run(['python3',str(root/'scripts/deploy.py'),'--host',a.host,'--archive',str(archive)],check=True)
 manager=urllib.request.HTTPPasswordMgrWithDefaultRealm();base='http://'+a.host+'/'
 manager.add_password(None,base,'rokudev',os.environ.get('BILI_DEV_PASSWORD',''))
 opener=urllib.request.build_opener(urllib.request.ProxyHandler({}),urllib.request.HTTPDigestAuthHandler(manager))
 seen=set()
 end=time.monotonic()+65;buffer=''
 while time.monotonic()<end:
  try:
   data=console.recv(16384)
   if not data:break
   buffer+=data.decode(errors='replace')
   if run_id not in buffer:continue
   buffer=buffer[buffer.index(run_id):]
   safe=[line for line in buffer.splitlines() if '-PROBE]' in line or 'runtime error' in line.lower() or 'if m.prefs[key]' in line]
   (root/'evidence'/(a.case+'-'+a.variant+'-regression'+('-baseline' if a.baseline else '')+'.log')).write_text('\n'.join(safe))
   for phase in re.findall(r'\[PLAYER-PROBE\] phase (\w+)',buffer):
    if phase not in seen:
     seen.add(phase)
     body=b'--capture\r\nContent-Disposition: form-data; name="mysubmit"\r\n\r\nScreenshot\r\n--capture--\r\n'
     request=urllib.request.Request(base+'plugin_inspect',data=body,headers={'Content-Type':'multipart/form-data; boundary=capture'})
     time.sleep(.5)
     assert b'Screenshot ok' in opener.open(request,timeout=12).read()
     (root/'evidence'/('player-fix-'+phase+'.jpg')).write_bytes(opener.open(base+'pkgs/dev.jpg',timeout=12).read())
     print('Captured '+phase,flush=True)
   if 'runtime error' in buffer.lower():
    lines=buffer.splitlines();print('\n'.join(x for x in lines if 'runtime error' in x.lower() or 'showsettings' in x.lower() or 'if m.prefs[key]' in x));raise SystemExit(1)
   if '[PLAYER-PROBE] FAIL' in buffer or '[SETTINGS-PROBE] FAIL' in buffer:print('\n'.join(safe));raise SystemExit(1)
   if '[PLAYER-PROBE] COMPLETE' in buffer:
    print('\n'.join(line for line in buffer.splitlines() if '-PROBE]' in line));raise SystemExit(0)
   if '[SETTINGS-PROBE] PASS' in buffer:print('[SETTINGS-PROBE] PASS settings entry, scrolling, danmaku, return');raise SystemExit(0)
  except socket.timeout:pass
 raise SystemExit('FAIL: settings probe did not complete')
