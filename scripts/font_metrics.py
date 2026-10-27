"""Extract compact advance widths from the exact bundled font."""
from pathlib import Path
from collections import Counter
import json
from fontTools.ttLib import TTFont
root=Path(__file__).resolve().parent.parent
font=TTFont(root/'app/fonts/NotoSansSC.ttf')
widths={code:font['hmtx'][name][0] for code,name in font.getBestCmap().items()}
default=Counter(widths.values()).most_common(1)[0][0]
metrics={'unitsPerEm':font['head'].unitsPerEm,'defaultAdvance':default,'advances':{str(code):width for code,width in widths.items() if width!=default}}
path=root/'app/fontmetrics.json';path.write_text(json.dumps(metrics,separators=(',',':')))
print('Font metrics:',path.stat().st_size,'bytes;',len(metrics['advances']),'non-default glyphs')
