# Roku native playback and language implementation notes

Research date: 2026-10-26. Scope: official Roku documentation only. These are documented platform contracts and implementation proposals, not results from the user's television. No TV settings or apps were changed by this research.

## Important implementation gates

1. Native MPEG-DASH is supported, including separate fragmented-MP4 audio/video streams; app-generated Bilibili MPD compatibility must be tested.
2. The consulted primary documents do **not** establish that `tmp:/`, `pkg:/`, or a `data:` URI can be used as a DASH manifest URL. Do not declare local MPD playback working before a real-device test.
3. Chinese is absent from the documented system-locale list. Manual Chinese/English switching therefore needs an application-owned language setting and string lookup, rather than depending only on `tr()`.
4. A successful developer HTTP upload is insufficient to prove compilation and playback. Fetch a screenshot, then inspect runtime state and errors; the standard debug console uses another port.

## 1. Native playback and MPD composition

Roku's preferred adaptive formats are DASH and HLS. DASH supports AAC and several other audio codecs, AVC/HEVC video, and fragmented MP4/CMAF chunks. Device-specific support still matters. Roku recommends declaring representation resolution and frame rate so unsupported encodings can be filtered before media downloads. Documented codec limits include AVC through 1080p and HEVC through 2160p; do not infer 4K AVC support. [Streaming specifications](https://developer.roku.com/dev/docs/media)

A Video node takes a ContentNode containing `url` and `streamFormat`; `control = "play"` starts playback. Observe the `state` field, rather than treating the last assigned control as actual status. `error` state exposes `errorCode`, `errorMsg`, `errorStr`, and structured `errorInfo`. The latter can contain the underlying HTTP/media error. [Video](https://developer.roku.com/dev/docs/video)

```brightscript
content = CreateObject("roSGNode", "ContentNode")
content.url = manifestUrl
content.streamFormat = "dash"
m.video.content = content
m.video.control = "play"
```

Roku documents DASH-IF support and specific discrepancies. Support includes `Initialization` with `sourceURL` under `SegmentBase`, `RepresentationIndex`, and indexes in files separate from media. Seamless switching across Representations is listed as unsupported. For Bilibili-style MPDs, a separate audio and video AdaptationSet with absolute BaseURL and API-provided initialization/index ranges is a candidate, **not a verified recipe for this device**. [DASH-IF support](https://developer.roku.com/dev/docs/dash-if)

### Local manifest transport: unsettled

Official playback guides show URL-delivered content and do not promise local DASH playlist URI handling. A local-MPD attempt should be isolated as the first test. If rejected, an HTTP MPD endpoint implemented **inside the Roku app** is a plausible independent fallback: `roStreamSocket` officially accepts TCP streams and its documentation provides a listening-server example. Use a background Task, bind loopback if supported, serve only a small manifest, and let Video fetch media directly from the CDN. This design is an **inference requiring real-device verification**, not an official Roku recipe. It does not require a second device. Never assume the Video engine's loopback HTTP path is allowed merely because socket listening works. [Playing videos](https://developer.roku.com/dev/docs/playing-videos), [roStreamSocket](https://developer.roku.com/dev/docs/rostreamsocket), [roSocketAddress](https://developer.roku.com/dev/docs/rosocketaddress)

## 2. Playback request headers and HTTPS

Give the Video node its own HTTP agent so headers do not leak into an inherited/global agent. Content metadata supports `HttpHeaders` as an array of strings formatted `Name:Value`, and `HttpCookies` in Roku's domain/path cookie syntax. Setting these content metadata fields replaces the agent's corresponding existing headers/cookies. The agent governs the Video node's playback HTTP requests; CDN behavior and request propagation must still be tested with the actual content. [Content metadata](https://developer.roku.com/dev/docs/content-metadata)

```brightscript
agent = CreateObject("roHttpAgent")
m.video.SetHttpAgent(agent)
content.HttpCertificatesFile = "common:/certs/ca-bundle.crt"
content.HttpHeaders = [
    "Referer:https://www.bilibili.com/",
    "User-Agent:" + userAgent
]
' Add domain-scoped session cookies only when required and authorized.
' Assign content after configuring its playback HTTP settings.
m.video.content = content
```

`AddHeader` and `SetHeaders` are documented HTTP-agent APIs. Use either the agent API or explicit content metadata consistently; subsequent metadata assignment may replace agent values. Keep normal HTTPS certificate verification. Never print session cookies, signed media URLs, or credentials in diagnostics. [ifHttpAgent](https://developer.roku.com/dev/docs/ifhttpagent)

## 3. Device identity, output and codec checks

Use `GetModel()`, `GetModelDisplayName()`, `GetModelDetails()` and `GetOSVersion()` for model/firmware display. `GetVideoMode()` returns the current video output (including `2160p*` modes); `GetDisplayMode()`/`GetUIResolution()` describe the graphics layer, which is separate. `GetDisplayType()` only distinguishes HDTV/legacy aspect choices and is insufficient for a 4K decision. `CanDecodeVideo()` is the current capability API; `GetVideoDecodeInfo()` is deprecated. No `GetDecoderInfo()` method was located in this interface. `GetChannelClientId()` is app-specific persistent identity and need not be collected merely to choose quality. [ifDeviceInfo](https://developer.roku.com/dev/docs/ifdeviceinfo)

```brightscript
di = CreateObject("roDeviceInfo")
model = di.GetModel()
name = di.GetModelDisplayName()
os = di.GetOSVersion()
mode = di.GetVideoMode()
locale = di.GetCurrentLocale()
hevc = di.CanDecodeVideo({codec: "hevc"})
' A codec-only success is not a tested resolution/profile/framerate promise.
```

**Implementation recommendation:** show quality choices only when the account/API returns them; use actual per-stream capability checks, selected video mode, and playback error fallback together. Maintain an AVC/AAC lower-quality fallback. Advertise 4K as conditional until this TV and a permitted stream are verified. Do not hardcode capability from model-number prefixes.

## 4. Chinese and English strings

Roku package localization uses `pkg:/locale/<locale_ID>/translations.ts` (TS XML) or `translations.xml` (XLIFF). XML field values may be translated automatically. `tr("source")` retrieves the current locale translation with source-text fallback. Documentation warns that all matching XML field strings may be translated, so localizable display fields are best assigned deliberately in BrightScript. Built-in locale selection follows the device language. [SceneGraph localization](https://developer.roku.com/dev/docs/localization)

Minimal TS structure:

```xml
<?xml version="1.0" encoding="utf-8"?>
<!DOCTYPE TS>
<TS version="2.0" language="en_US" sourcelanguage="en_US">
  <defaultcodec>UTF-8</defaultcodec>
  <context><name>default</name>
    <message><source>search</source><translation>Search</translation></message>
  </context>
</TS>
```

**Project recommendation:** one string-key schema with app-owned `en`/`zh` dictionaries, English fallback, and persisted `auto/en/zh` preference. Resolve `auto` from GetCurrentLocale; unsupported device languages fall back to English. A manual `zh` choice must work even when Roku does not expose Chinese as a system language. Keep server-provided video titles/descriptions untranslated. Changing language should rebuild display labels while preserving navigation/focus state. This app-level dictionary design is our inference, not a built-in `tr()` locale override API.

## 5. Bundled Chinese font and memory

A SceneGraph Font node accepts a bundled TrueType or OpenType file URI. Only fonts included in the application are documented; runtime-downloaded font URIs should not be assumed to work. `fallbackGlyph` chooses the character used for missing glyphs. Set both URI and size; a custom Font with no URI is not a reliable replacement for a system font. [Font](https://developer.roku.com/dev/docs/font)

```xml
<Label id="title" width="800" height="80">
  <Font role="font" uri="pkg:/fonts/chinese.ttf" size="28" />
</Label>
```

`SimpleLabel` is explicitly documented as a more memory-efficient, single-line alternative to Label, with `fontUri` and `fontSize`. Use Label when wrapping/truncation is needed, rather than forcing SimpleLabel into a multiline role. [SimpleLabel](https://developer.roku.com/dev/docs/simplelabel)

**Implementation recommendation:** one static, licensed SC font with needed Latin/CJK coverage; reuse a small fixed set of sizes, virtualize visible cards, bound poster texture sizes, and release feed nodes while playing. Avoid baking every network title into PNGs. Any numeric font-memory claim needs measurement on the TV; the consulted font reference does not quantify CJK footprint. `chanperf`, `loaded_textures`, and `r2d2_bitmaps` are documented diagnostics for app/texture memory. [Debugging](https://developer.roku.com/dev/docs/debugging)

## 6. What can be verified through the developer HTTP port alone?

The developer web installer supports ZIP sideloading; the Utilities screenshot tool captures the sideloaded app UI (not video playback content). The guide also describes package inspection and profiling-data download. It does **not** document an HTTP-port-80 endpoint for full device info or the BrightScript debug console. [Activating developer mode](https://developer.roku.com/dev/docs/developer-setup)

The standard runtime console is TCP/Telnet **8085**, while SceneGraph diagnostics use **8080**. Compilation errors and runtime stack traces are documented on 8085. Thus, forwarding only TV port 80 does not expose those standard consoles. Do not claim an undocumented `plugin_*` URL provides them. [Debugging apps](https://developer.roku.com/dev/docs/debugging-1)

**With only the existing port-80 forward:** retain installer response; request a fresh screenshot; display safe model/network-result/error summaries in an app-owned diagnostics screen for screenshot inspection. Such an app screen is a proposed technique, not an HTTP device-info API. Never place secrets or full signed URLs on that screen. For detailed runtime investigation, a separately authorized forward to 8085/8080 would provide the documented console path.

## Not yet verified on the user's TV

- Hardware model, 4K output/HEVC capability, available app/texture memory.
- Bilibili API access, TLS chain and account flow from the TV itself.
- Bilibili DASH initialization/index ranges and audio-video playback.
- Local MPD file acceptance or in-app loopback HTTP manifest transport.
- CDN headers/cookies on every playback request.
- Bundled font rendering and memory cost for dynamic Chinese titles.
