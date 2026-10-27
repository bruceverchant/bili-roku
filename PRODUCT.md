# Bili Roku
<!-- impeccable:product-schema 1 -->

## Platform
Native Roku TV, BrightScript + SceneGraph.

## Stack
BrightScript application logic, SceneGraph UI, Roku hardware Video node, HTTPS tasks and local registry. No web wrapper or companion service. The user explicitly selected an independent television client.

## Users
The requesting user on a TCL 32S327 / Roku 8000X, using the television remote.

## Product Purpose
A Bilibili television client based on the API reference and television interaction patterns in BiliTVNative. The user requested its TV feature set, excluding Android-specific internals, tablet interaction and deferred live streaming.

## Capabilities and Constraints
Chinese/English, manual and automatic language choice; recommendation, popular, categories, search/suggestions/history/order/pagination; QR login and account persistence; following/history; native playback, episodes, related/creator videos, comments, subtitles where available; resume/sync, quality and speed, automatic next playback, optional sponsor skip and seek previews. Actual availability follows Bilibili account and API responses.

The user explicitly requires adjacent Like/Coin/Favorite icons and hold-OK triple support. Short press acts separately; hold threshold 1.2 seconds, once per hold. No account writes in development test mode. Triple can consume up to two Bilibili coins; the UI states this before the gesture.

Use custom UI with the bundled CJK font for dialogs and menus. Provide BOTH custom Pinyin/English input and optional Roku native English input. Never put Chinese app buttons into the native keyboard.

Danmaku: original colors; scrolling/top/bottom modes; opacity, size, area, speed, type switches, color suppression, duplicate and keyword filters. Match BiliTVNative's low-resource intent. Bounded segment loading and 24 reusable scrolling display slots replace Android's renderer, with font-advance widths, explicit linear motion and collision-aware same-lane continuation.

## Operating Context
The TV directly contacts Bilibili. Tailscale/YAJ forwarding is only the development installation/debug path. A loopback-only MPD task on the TV serves a small generated DASH manifest to Roku's player; it does not proxy video or require another device.

## Brand Commitments
Reference BiliTVNative's television sidebar, video grid and player structure. Bili pink #FB7299, dark viewing surfaces, consistent authored SVG icons exported to small PNGs. No Android glass effects.

## Evidence on Hand
Actual TV installation, developer-console integration tests and native screenshots under evidence/. Hardware-video planes are omitted from Roku screenshots; playback proof uses native VOD beacons and advancing position, not black screenshot pixels.

## Product Principles
Keep the remote focus deterministic. Prefer hardware decoding and bounded image resources. Preserve account credentials only on the TV. Expose upstream failures and permission limits honestly. Keep real server content in its original language.
