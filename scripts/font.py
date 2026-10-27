from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools import subset
font=TTFont('vendor/NotoSansSC-variable.ttf')
font=instantiateVariableFont(font,{'wght':400},inplace=True)
options=subset.Options()
options.name_IDs=['*']
options.layout_features=['*']
s=subset.Subsetter(options=options)
s.populate(unicodes=list(range(32,127))+list(range(0xa0,0x250))+list(range(0x2190,0x2300))+list(range(0x3040,0x3100))+list(range(0x31f0,0x3200))+list(range(0x2000,0x2070))+list(range(0x3000,0x3040))+list(range(0x4e00,0xa000))+list(range(0xff00,0xfff0)))
s.subset(font)
font.save('app/fonts/NotoSansSC.ttf')
print('Font ready')

# Keep the renderer width table in sync with any regenerated font.
import runpy
from pathlib import Path
runpy.run_path(str(Path(__file__).with_name("font_metrics.py")))
