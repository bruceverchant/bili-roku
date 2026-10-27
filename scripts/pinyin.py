from pathlib import Path
import json, importlib.metadata
from pypinyin import lazy_pinyin,Style
mapping={}
for lead in range(0xb0,0xf8):
 for trail in range(0xa1,0xff):
  try:char=bytes([lead,trail]).decode('gb2312')
  except UnicodeDecodeError:continue
  py=lazy_pinyin(char,style=Style.NORMAL,errors='ignore')
  if py and py[0].isascii():mapping.setdefault(py[0],[]).append(char)
common={'ni':'你','hao':'好','wo':'我','shi':'是时事视','de':'的得地','le':'了乐','ma':'吗妈马','zhong':'中种钟','guo':'国过果','ren':'人认','yi':'一以已意','bu':'不部','zai':'在再','you':'有又游','ge':'个歌','kan':'看','tian':'天','xia':'下夏','da':'大打','xiao':'小笑','xin':'新心信','zhe':'这着','na':'那哪','dui':'对','ke':'可科课','dong':'动东懂','hua':'话画花','yin':'音因','yue':'乐月越','xi':'喜戏西','mei':'美没每','shi':'是视时事食','pin':'频品','bo':'播波','bi':'哔比必','li':'哩里力'}
for key,chars in common.items():mapping[key]=list(dict.fromkeys(list(chars)+mapping.get(key,[])))
for key,phrases in {'bilibili':['哔哩哔哩'],'donghua':['动画'],'youxi':['游戏'],'yinyue':['音乐'],'keji':['科技'],'meishi':['美食'],'dongman':['动漫'],'dianying':['电影'],'lishi':['历史'],'jilu':['纪录片'],'shuma':['数码'],'wudao':['舞蹈'],'yingyu':['英语'],'zhongwen':['中文']}.items():mapping[key]=phrases+mapping.get(key,[])
Path('app/pinyin.json').write_text(json.dumps(mapping,ensure_ascii=False,separators=(',',':')))
d=importlib.metadata.distribution('pypinyin')
for file in d.files:
 if file.name.lower() in ('license','license.txt'):
  Path('app/PINYIN-LICENSE.txt').write_text(d.locate_file(file).read_text());break
print('Offline Pinyin keys:',len(mapping),'bytes:',Path('app/pinyin.json').stat().st_size)
