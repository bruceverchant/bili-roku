from pathlib import Path
import cairosvg
from PIL import Image,ImageDraw,ImageFont
root=Path(__file__).resolve().parent.parent
shapes={
'recommend':'<path d="m3 10 9-7 9 7v10H3Z"/><path d="M9 20v-7h6v7"/>',
'popular':'<path d="M12 2c1 5 6 5 6 10a6 6 0 1 1-12 0c0-3 2-5 3-6 0 3 1 4 2 4 2-2 2-5 1-8Z"/>',
'regions':'<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/>',
'search':'<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 5 5"/>',
'dynamic':'<rect x="3" y="4" width="18" height="16" rx="3"/><path d="m10 8 6 4-6 4Z"/>',
'history':'<path d="M3 10a9 9 0 1 1 1 7M3 4v6h6M12 7v5l3 2"/>',
'account':'<circle cx="12" cy="8" r="4"/><path d="M4 21v-3c0-6 16-6 16 0v3"/>',
'settings':'<path d="m10 3-1 3-3 1-3-1-1 4 3 2-1 3 2 3 3-1 2 3h4l1-3 3-1 2-3-2-3 1-3-3-2-3 1-2-3Z"/><circle cx="12" cy="12" r="3"/>',
'play':'<path d="m8 4 12 8-12 8Z"/>',
'pause':'<path d="M8 4v16M16 4v16"/>',
'rewind':'<path d="m12 5-9 7 9 7Zm9 0-9 7 9 7Z"/>',
'forward':'<path d="m3 5 9 7-9 7Zm9 0 9 7-9 7Z"/>',
'next':'<path d="m5 4 12 8-12 8ZM20 4v16"/>',
'episodes':'<rect x="3" y="3" width="18" height="18" rx="2"/><path d="M7 8h2m3 0h5M7 12h2m3 0h5M7 16h2m3 0h5"/>',
'quality':'<rect x="2" y="4" width="20" height="16" rx="3"/><path d="M6 8v8m0-4h4m0-4v8m4-8h2a4 4 0 0 1 0 8h-2Z"/>',
'danmaku':'<path d="M3 4h18v13H9l-6 4Z"/><path d="M7 8h10M7 12h6"/>',
'subtitles':'<rect x="2" y="4" width="20" height="16" rx="3"/><path d="M10 9c-5-3-5 9 0 6m9-6c-5-3-5 9 0 6"/>',
'speed':'<path d="M4 18a9 9 0 1 1 16 0M12 12l5-5"/><circle cx="12" cy="12" r="1"/>',
'like':'<path d="M8 10v11H3V10Zm0 0 5-8c3 0 2 5 1 7h6c3 0 0 9-1 12H8"/>',
'coin':'<circle cx="12" cy="12" r="9"/><path d="M12 7v10M9 9l3-2m-4 10h8"/>',
'favorite':'<path d="m12 2 3 6 7 1-5 5 1 8-6-4-6 4 1-8-5-5 7-1Z"/>',
'views':'<path d="M2 12s4-7 10-7 10 7 10 7-4 7-10 7S2 12 2 12Z"/><circle cx="12" cy="12" r="3"/>',
'clock':'<circle cx="12" cy="12" r="9"/><path d="M12 6v6l4 2"/>',
'back':'<path d="m10 5-7 7 7 7M3 12h18"/>',
'check':'<path d="m4 12 5 5L20 6"/>',
'refresh':'<path d="M20 8a8 8 0 1 0 0 8M20 3v5h-5"/>',
'error':'<circle cx="12" cy="12" r="9"/><path d="M12 6v7m0 3v1"/>',
'description':'<path d="M5 2h10l4 4v16H5ZM14 2v5h5M8 11h8m-8 4h8m-8 4h5"/>',
'logout':'<path d="M9 3H3v18h6m5-15 6 6-6 6m-7-6h13"/>',
'account-default':'<circle cx="12" cy="12" r="10"/><circle cx="12" cy="9" r="3"/><path d="M5 19c1-7 13-7 14 0"/>'}
for name,shape in shapes.items():
 svg=f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 24 24" fill="none" stroke="#f7f7fa" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round">{shape}</svg>'
 (root/'assets/icons'/f'{name}.svg').write_text(svg)
 for suffix,color in [('', '#f7f7fa'),('-pink','#fb7299'),('-muted','#aaaab7')]:
  cairosvg.svg2png(bytestring=svg.replace('#f7f7fa',color).encode(),write_to=str(root/'app/images/icons'/f'{name}{suffix}.png'),output_width=96,output_height=96)
im=Image.new('RGB',(320,180),'#24242C');icon=Image.open(root/'app/images/icons/dynamic-muted.png').convert('RGBA');im.paste(icon,(112,42),icon);im.save(root/'app/images/placeholder.jpg')
print(f'Created {len(shapes)} SVG sources, {len(shapes)*3} optimized-size PNG icons, cover placeholder')
