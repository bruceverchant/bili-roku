# Bili Roku design

Inherited reference: Hyper-Beast/BiliTVNative, commit ef2be93. Native television Operate surface, not a new visual identity. The reference remains under /data/workspace/BiliTVNative.

1280×720 logical layout. Dark #101014 ground, #1A1A20 cards, #24242C surfaces, #302833 selected surfaces, #FB7299 focus and accent, white primary text and #B7B7C4 secondary text. Four selectable dark themes. Bundled static Noto Sans SC with Latin, CJK and punctuation; cache Font nodes by size.

Sidebar 242px, labeled icons; content starts x282. Six visible 290×163 covers, bounded 320×180 thumbnail loading. Cards display duration, creator, views and selected border. Focus changes within the current six-card window update the frames rather than rebuilding cover nodes.

Details: cover and title, adjacent Like/Coin/Favorite controls, explicit long-press cost hint, then content actions. Confirmation overlays use the app's font, cancel selected by default. Native KeyboardDialog is an explicit English-only user option; the default custom input includes an offline Pinyin candidate table.

Player: top title/creator/clock, bottom time/progress and eleven reusable icon controls, optional mini progress. Player controls open compact player-local popovers over video, without entering global Settings. Bars hide after four idle seconds, including while paused. Dedicated bottom-bar controls open direct arrow-operated sliders for danmaku speed and coverage. Playback rate uses the same interaction; no numeric control increments on repeated OK. Labels and icons are reused rather than rebuilt on focus changes. Custom native opacity animation shows media loading/buffering/seek feedback, with percentage only when provided by Video. Seek bursts are coalesced after 250ms. Video surface is not transformed, rounded or sampled. Seek preview decodes only the active 800×450 sprite and is off by default.

Danmaku: 24 reusable scrolling slots across at most six lanes, plus one fixed top and one fixed bottom slot. Explicit linear native vector interpolation, no per-frame BrightScript loop. A 4KB table extracted from the bundled font supplies glyph advance widths. Lane admission checks spacing and future catch-up; due comments have a bounded 48-entry / two-second queue. Position notifications run at 4Hz, with HUD text updates throttled to whole seconds. Shadows are simple offset black text. Segment metadata capped at 1800 entries/segment; user font/alpha/area/speed and blocking settings persist. All overlay text uses the bundled font.

Roku's developer screenshot excludes the hardware video plane; screenshot evidence covers UI and overlays. It cannot establish the quality of video pixels.

Fixed top and bottom comments use independent slots and can overlap scrolling comments. Scrolling starts at the first available row, without reserved fixed-comment rows; only scrolling comments participate in scrolling collision checks.
