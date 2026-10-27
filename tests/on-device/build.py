"""Build opt-in diagnostics in a temporary copy, without changing release app/."""
from pathlib import Path
import argparse,shutil,tempfile,zipfile,json
root=Path(__file__).resolve().parents[2]
p=argparse.ArgumentParser(description=__doc__)
p.add_argument('--mode',choices=['suite','authsuite','visualsuite','dmproof','login','detail','about','dash','play'],default='visualsuite')
a=p.parse_args()
with tempfile.TemporaryDirectory(prefix='bili-test-') as temporary:
 stage=Path(temporary)/'app';shutil.copytree(root/'app',stage)
 source=stage/'components/BiliScene.brs';text=source.read_text()
 text=text.replace('    m.top.AppendChild(m.body)', '    m.top.AppendChild(m.body)\n    m.diagnostics = ParseJson(ReadAsciiFile("pkg:/diagnostics.json"))\n    m.testPhase = -1\n    m.testTicks = 0\n    m.testWriteCount = 0',1)
 text=text.replace('sub request(action as String, params as Object, background = false as Boolean)', '''sub request(action as String, params as Object, background = false as Boolean)
    if action = "triple" or action = "coin" or action = "like" or action = "favorite"
        m.lastTestAction = action
        m.testWriteCount = m.testWriteCount + 1
        return
    end if''',1)
 needle='        if loggedIn() then request("session", {}, true)'
 assert needle in text
 text=text.replace(needle,needle+'\n'+(root/'tests/on-device/bootstrap.brs').read_text(),1)
 text=text.replace('sub tick()','sub tick()\n    if m.testPhase >= 0 then diagnosticTick()',1)
 source.write_text(text)
 shutil.copy(root/'tests/on-device/Diagnostics.brs',stage/'components/Diagnostics.brs')
 xml=stage/'components/BiliScene.xml';xml.write_text(xml.read_text().replace('  <children>', '  <script type="text/brightscript" uri="pkg:/components/Diagnostics.brs" />\n  <children>',1))
 (stage/'diagnostics.json').write_text(json.dumps({'mode':a.mode}))
 output=root/'dist/bili-roku-diagnostics.zip';output.parent.mkdir(exist_ok=True)
 with zipfile.ZipFile(output,'w',zipfile.ZIP_DEFLATED) as z:
  for path in sorted(stage.rglob('*')):
   if path.is_file():z.write(path,path.relative_to(stage))
 print(output)
