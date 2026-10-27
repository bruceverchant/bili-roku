# Bilibili API implementation reference

Research snapshot: 2026-10-26 UTC. No login, credential request, account write, or social action was performed. This is source/API research; it does not establish that a Roku has fetched or played a stream.

## Sources and trust

The first-party `api.bilibili.com` responses tested below are direct evidence. [BiliTVNative endpoint source](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/network/BiliApiEndpoints.kt) and its implementation are primary evidence of that client's behavior, not an official Bilibili API contract. The supplied [API collection](https://github.com/ILoveScratch2/bilibili-api-collect-new) is a community documentation reference and can drift. Local source checkout: `/data/workspace/BiliTVNative`, commit `ef2be93`; API docs checkout `/data/workspace/bilibili-api-collect-new`, commit `bee4521`.

## Live unauthenticated checks

Bounded Python urllib HTTPS GETs from this cloud environment; `User-Agent: Mozilla/5.0`, `Referer: https://www.bilibili.com/`, `Accept-Encoding: identity`.

| Request | Result |
|---|---|
| `/x/web-interface/nav` | HTTP 200, code -101 (not logged in), but `data.wbi_img.img_url/sub_url` present. Do not discard WBI keys just because nav code is -101. |
| `/x/web-interface/popular?pn=1&ps=2` | HTTP 200, code 0; `data.list`, `data.no_more`. |
| `/x/web-interface/newlist?rid=17&pn=1&ps=2` | HTTP 200, code 0; `data.archives`, `data.page`. |
| `/x/web-interface/wbi/search/type?search_type=video&keyword=roku&page=1&pagesize=2` | HTTP 200, code 0 even unsigned in this test. Do not rely on unsigned requests always succeeding. |
| signed `/x/web-interface/wbi/index/top/feed/rcmd` with `fresh_idx=0&fresh_type=4&ps=2` | code 0. |
| `/x/web-interface/view?bvid=BV1xx411c7mD` | HTTP 412. Anti-abuse-style HTTP failure; this alone is not evidence of a geographic restriction. |
| signed `/x/player/wbi/playurl` for `bvid=BV19wnQ6sExk&cid=43053026889&qn=32&fnver=0&fourk=1&fnval=1` | HTTP 200, code 0, one `data.durl`, muxed MP4; reported duration 3,030,093ms. |
| same signed playurl with `fnval=16` | HTTP 200, code 0; `dash.audio` count 3 and `dash.video` count 4, with H.264/AAC representations. |

No geography restriction has been established by these tests. Cloud connectivity does not prove TV connectivity. Do not persist signed CDN URLs: they expire and may be tied to request conditions. API failure/HTML/412 must be surfaced as an error, not displayed as an empty successful feed.

**Important for BrightScript:** current CID values can exceed 32-bit integers (observed `43053026889`), as can AIDs. Preserve IDs as strings/LongInteger and avoid lossy integer casts.

## Endpoint map

All paths below use `https://api.bilibili.com` unless another host is shown. Network GETs can use normal valid HTTPS CA checks and a bounded timeout. Copy only the minimal fields the UI uses into nodes; do not keep every JSON response alive.

| Feature | Request and response shape | Source |
|---|---|---|
| WBI keys | GET `/x/web-interface/nav`; `data.wbi_img.img_url`, `sub_url`; basename without `.png` yields two 32-char keys. | [WbiKeyRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/auth/WbiKeyRepository.kt) |
| Recommendation | GET `/x/web-interface/wbi/index/top/feed/rcmd`, `fresh_idx`, `fresh_type=4`, `ps=20`, WBI; `data.item[]`. Filter entries without bvid. | [HomeVideoRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/network/HomeVideoRepository.kt) |
| Popular | GET `/x/web-interface/popular`, `pn`, `ps`; `data.list[]`, `data.no_more`. | same |
| Region | GET `/x/web-interface/newlist`, `rid`, `pn`, `ps`; `data.archives[]`. Region IDs come from API collection docs/video/video_zone.md. | same |
| Related | GET `/x/web-interface/archive/related?bvid=...`; root `data[]`. | same |
| Search | GET `/x/web-interface/wbi/search/type`, `keyword`, `search_type=video`, `page`, `pagesize=20`, `order`; WBI. `data.result[]`, numPages/numResults. Orders: totalrank, click, pubdate, dm, stow (check collection docs before exposing). Search title includes HTML highlighting: strip tags. | [SearchVideoRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/network/SearchVideoRepository.kt) |
| Suggestions | GET `https://s.search.bilibili.com/main/suggest?term=...&main_ver=v1&highlight=`; `result.tag[].value`. | same |
| Video details/parts | GET `/x/web-interface/view?bvid=...`; `data.aid`, cid, title, pic, owner, stat, duration, pages[]. Each page has cid/page/part/duration. | [PlaybackRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/player/PlaybackRepository.kt) |
| Stream URL | GET `/x/player/wbi/playurl`, `bvid`, `cid`, `qn`, `fnval`, `fourk=1`, WBI. Cookie affects allowed quality. | same |
| Dynamic videos | GET `/x/polymer/web-dynamic/v1/feed/all?type=all[&offset=...]`, session Cookie. `data.items[]`, offset, has_more. Video item path `modules.module_dynamic.major`, type `MAJOR_TYPE_ARCHIVE`, nested archive; author under modules.module_author. | [UserFeedRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/network/UserFeedRepository.kt) |
| History | GET `/x/web-interface/history/cursor`, ps, view_at, max, session Cookie. `data.list[]`, `data.cursor.view_at/max`. bvid under `item.history.bvid`; progress/item cover/author_name outer fields. | same |
| Progress sync | POST `/x/v2/history/report`, form aid/cid/progress seconds/platform/csrf with session Cookie; or reference client's web heartbeat below. Only after user-enabled sync and actual playback. | [collection report.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/video/report.md) |
| Heartbeat | POST `/x/click-interface/web/heartbeat`, session Cookie and CSRF; bvid or aid, cid, played_time, type=3, realtime, start_ts, etc. Do not invent watched duration. Reference client implements its metadata in PlaybackRepository. | same + PlaybackRepository |
| Subtitles | GET `/x/player/wbi/v2` or `/x/player/v2`, bvid/aid + cid; `data.subtitle.subtitles[]` with lan/lan_doc/subtitle_url. Login may be required; subtitle URL may start `//`. Payload body[] has from/to/content; convert to local SRT/VTT if Roku requires. | [collection player.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/video/player.md) |
| Comments | GET `/x/v2/reply/main`, type=1, oid=aid, mode=3, ps=20, plat=1, web_location=1315875, seek_rpid=0, pagination_str={"offset":""}; `data.hots` and replies, dedupe rpid. Fallback `/x/v2/reply?type=1&oid=...&sort=2&pn=1&ps=20`. | [CommentRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/player/CommentRepository.kt) |
| Danmaku | GET `/x/v1/dm/list.so?type=1&oid=cid`, XML, fallback `https://comment.bilibili.com/{cid}.xml`. Responses may be raw deflate/gzip/zlib regardless of apparent XML endpoint. `<d p="time,mode,font,color,...">text</d>`; sort by time and cap entries. | [DanmakuRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/player/DanmakuRepository.kt) |

Canonical card mapping differs by endpoint: archive owner.name/stat.view/duration seconds; search author/play/duration `m:ss` and HTML title; dynamic cover/duration_text/stat.play; history history.bvid/cover/author_name/progress. See [VideoSummaryMappers.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/network/VideoSummaryMappers.kt).

## WBI signing

Primary implementation: [WbiSigner.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/auth/WbiSigner.kt). Combine imgKey + subKey; take indices `[46,47,18,2,53,8,23,32,15,50,10,31,58,3,45,35,27,43,5,49,33,9,42,19,29,28,14,39,12,38,41,13]` to produce 32-char mixinKey. Add wts=Unix seconds; remove `!'()*` from each parameter value; sort keys; percent-encode UTF-8 values with spaces as `%20`; form `key=value&...`; w_rid=lowercase MD5(query + mixinKey). Do not encode spaces as `+` in the signed query. Nav's img URLs are key material, not images to download. Refresh cached keys on age/failure; avoid one nav request per card.

## MP4 versus DASH

`fnval=1` asks for muxed MP4 `durl[]`; URL under durl[].url, length is ms. Several entries mean segmented content, not alternate URLs; do not silently play only the first and claim full-video support. `fnval=16` asks for DASH: data.dash.duration seconds, audio/video representations, baseUrl/base_url, backupUrl/backup_url, bandwidth, codecs, mimeType/mime_type. Construct a standards-compliant MPD for a chosen audio/video pair if Roku needs one; separate raw m4s URLs are not a multiplexed MP4.

Observed video H.264 sample: id 32, codecs `avc1.64001F`, width 852, height 480, bandwidth 868430, SegmentBase `{Initialization:"0-888",indexRange:"889-8200"}`. AAC sample: id 30216, codecs `mp4a.40.2`, bandwidth 129675, SegmentBase `{Initialization:"0-781",indexRange:"782-8081"}`. Lowercase duplicate form `segment_base.initialization/index_range` exists. Map to `<SegmentBase indexRange="..."><Initialization range="..."/></SegmentBase>` with XML-escaped BaseURL. Never log signed CDN URLs/session Cookie.

Reference [BiliPlaybackHeaders.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/player/BiliPlaybackHeaders.kt) consistently sends User-Agent, Referer `https://www.bilibili.com/`, Origin, and session Cookie on playback requests. Roku segment requests must preserve needed headers too. Quality options must be driven by actual API response and entitlement; requesting qn=120/fourk=1 does not grant 4K. H.264 fallback is needed when higher codecs cannot decode.

## QR login: implement on TV, user confirms in Bilibili app

No QR endpoint was called during research. The community [QR.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/login/login_action/QR.md) specifies web QR GET `https://passport.bilibili.com/x/passport-login/web/qrcode/generate`; `data.url` is encoded into a QR locally, `data.qrcode_key` is saved transiently, valid about 180s. Poll GET `/x/passport-login/web/qrcode/poll?qrcode_key=...`; outer code 0 does not mean login success: inspect `data.code` (0 success, 86101 waiting scan, 86090 scanned waiting confirmation, 86038 expired). Success response may provide Set-Cookie headers and/or a URL carrying cookie parameters. Do not send the login URL/key to a public QR image service. Parse/persist only required session values on TV; never emit them to logs or screenshots.

BiliTVNative instead uses TV signed POST endpoints `/x/passport-tv-login/qrcode/auth_code` and `/x/passport-tv-login/qrcode/poll`, with TvLoginSigner, auth_code, local_id; statuses root code 86039 waiting, 86090 scanned, 86038 expired. Success `data.cookie_info.cookies[]` names/values are mapped to SESSDATA/bili_jct/buvid3/buvid4. See [AuthRepository.kt](https://github.com/Hyper-Beast/BiliTVNative/blob/ef2be93/app/src/main/java/com/kirin/bilitv/core/auth/AuthRepository.kt). Web QR avoids shipping/relying on a third-party app signing secret, but its actual success cookie extraction needs TV testing.

## Explicit user actions only

Research did not call any state-changing endpoint. Like: POST `/x/web-interface/archive/like`, aid or bvid, like=1/2, csrf; coin: POST `/x/web-interface/coin/add`, aid, multiply=1/2, select_like optional, csrf; favorite modify: POST `/x/v3/fav/resource/deal`, rid=aid, type=2, add_media_ids/del_media_ids, csrf. These are source-documented, not verified here. Never call them automatically on opening a video; require explicit remote selection and confirm coin quantity in app. Source: [video/action.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/video/action.md) and [favorite docs](https://github.com/ILoveScratch2/bilibili-api-collect-new/tree/bee4521/docs/fav). Account credentials are not app configuration and must not enter the installation ZIP.

## Detail endpoint degradation follow-up

A second bounded unauthenticated test used the currently returned popular sample `BV19wnQ6sExk`, aid `117502839360536`, cid `43053026889`, videos=3. Legitimate GET `/x/frontend/finger/spi` returned code0 and two device-cookie fields; values were kept only transiently in process memory and not printed or persisted. Sending these device cookies to `/x/web-interface/view` did not change HTTP412. These endpoints were also tested once each and all returned HTTP412: `/x/web-interface/view?aid=...`, signed `/x/web-interface/wbi/view?bvid=...`, `/x/web-interface/view/detail?bvid=...`, signed `/x/web-interface/wbi/view/detail?bvid=...`. This is not a reason to fabricate fingerprints, retry aggressively, or treat rejection as an empty successful response.

Useful **documented and tested** decomposition without relying on full view metadata:

- GET `/x/player/pagelist?bvid=BV19wnQ6sExk`: HTTP200/code0, root `data` is an array of every part; `cid`, `page`, `part`, `duration` seconds, `dimension` width/height/rotate. First part: 第一局, cid43053026889, duration3031, 1280×720. This is the source-documented dedicated part-list API, not an undocumented renamed view route.
- GET `/x/web-interface/archive/desc?bvid=...`: HTTP200/code0, root `data` is the description string (27 characters for sample).
- GET `/x/web-interface/archive/related?bvid=...`: HTTP200/code0, root `data[]`, 40 related videos in sample.
- Popular/recommend/region row already supplies basic title, pic, owner, stat, duration, aid, bvid and often first cid. Keep that as the selected-card metadata, combine with pagelist for episode choices and dedicated description, and show a clear notice if unavailable extended details were not fetched.
- `/x/web-interface/archive/stat?bvid=...` returned HTTP404; do not depend on this legacy endpoint.

Source for dedicated pagelist, desc, full detail paths and response tables: [docs/video/info.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/video/info.md). Source for normal SPI device cookie acquisition: [docs/misc/buvid3_4.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/misc/buvid3_4.md). Because this is community-reconstructed API documentation, the direct first-party results above establish only this observed snapshot; TV requests must be verified separately.

## Danmaku transfer/decode follow-up

Sample `cid=43053026889` has danmaku: bounded GETs to both `/x/v1/dm/list.so?type=1&oid=43053026889` and `https://comment.bilibili.com/43053026889.xml` returned HTTP200, Content-Type `text/xml`, Content-Encoding `deflate`, about262329 bytes. Prefix hex `DC BD 59 6F 5C 59 76 2E` is raw deflate, not a zlib or gzip header. Python `zlib.decompress(body,-15)` yielded about733625 bytes XML with `<i>` root and7200 `<d>` nodes. XML data ordering is not chronological; first observed times were2560.242,1655.659,669.591 seconds. Sort retained entries by timestamp. A zero-node result for this sample is not proof of no comments; check decoding and XML parse success first.

`curl --compressed` decoded that transfer automatically and parsed7200 nodes. Roku's official [ifUrlTransfer](https://developer.roku.com/dev/docs/ifurltransfer) documents `EnableEncodings(true)` as enabling gzip; it does not explicitly promise raw-deflate support. Test automatic transfer decoding on device rather than assume it. The official [ifByteArray](https://developer.roku.com/dev/docs/ifbytearray) method list does **not** expose `Inflate`; do not call an invented method. Converting compressed binary to GetString/FromAsciiString is unsafe because binary NULs may truncate string conversion; [roByteArray](https://developer.roku.com/dev/docs/robytearray) explicitly documents this limitation.

### Prefer bounded segmented protobuf for this low-memory client

Documented source: [danmaku_proto.md](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/docs/danmaku/danmaku_proto.md) and schema [dm.proto](https://github.com/ILoveScratch2/bilibili-api-collect-new/blob/bee4521/grpc_api/bilibili/community/service/dm/v1/dm.proto).

Bounded GET `/x/v2/dm/web/seg.so?type=1&oid=43053026889&segment_index=1`, Accept-Encoding identity, returned HTTP200, `application/octet-stream`, **no Content-Encoding**,82037 raw bytes. It decoded directly as protobuf without compression, with740 top-level field1 wire2 elements. Segment1 covers0–360000ms; the source documents six-minute segments and max6000 entries per segment. The API may give only a subset without login.

`DmSegMobileReply.elems` = repeated top-level field1 length-delimited `DanmakuElem`. Minimal fields to decode:

| Element field | Wire | Meaning |
|---|---|---|
| 2 | varint | progress milliseconds; observed2367,7265,221395 |
| 3 | varint | mode; observed1 |
| 4 | varint | fontsize; observed25 |
| 5 | varint | RGB color; observed16777215 |
| 7 | length-delimited | UTF-8 content |

Unknown fields must be skipped correctly by wire type. In current responses, id field1 is huge int64, field26 contains CID43053026889, and many additional fields exist. Avoid accumulating unknown int64 values into 32-bit BrightScript integers: skip their varint bytes until the continuation bit clears. Limit varint length to10 bytes; validate length-delimited bounds before slicing. Decode only the fields needed, cap retained entries, sort by progress, and fetch the current/next six-minute segment instead of keeping the whole-video XML. Download binary using AsyncGetToFile then roByteArray.ReadFile to preserve NUL bytes; do not route protobuf through strings.
