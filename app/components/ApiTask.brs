sub init()
    m.top.functionName = "runRequest"
end sub

function S(value as Dynamic) as String
    if value = invalid then return ""
    if type(value) = "roString" or type(value) = "String" then return value
    return value.ToStr()
end function

function Arr(value as Dynamic) as Object
    if type(value) = "roArray" then return value
    return []
end function

function Obj(value as Dynamic) as Object
    if type(value) = "roAssociativeArray" then return value
    return {}
end function

function fallback(value as Dynamic, alternate as Dynamic) as Dynamic
    if value = invalid then return alternate
    return value
end function

function encode(value as Dynamic) as String
    return CreateObject("roUrlTransfer").Escape(S(value))
end function

function query(params as Object) as String
    keys = params.Keys()
    keys.Sort()
    parts = []
    for each key in keys
        parts.Push(encode(key) + "=" + encode(params[key]))
    end for
    return parts.Join("&")
end function

function md5(value as String) as String
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(value)
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    return LCase(digest.Process(bytes))
end function

function cookieHeader() as String
    parts = []
    for each key in ["SESSDATA", "bili_jct", "DedeUserID", "buvid3", "buvid4"]
        if m.auth.DoesExist(key) and S(m.auth[key]) <> "" then parts.Push(key + "=" + S(m.auth[key]))
    end for
    return parts.Join("; ")
end function

function http(url as String, params = invalid as Dynamic, post = false as Boolean, raw = false as Boolean, filename = "" as String) as Object
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.EnableEncodings(true)
    transfer.AddHeader("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/131.0.0.0 Safari/537.36")
    transfer.AddHeader("Referer", "https://www.bilibili.com/")
    transfer.AddHeader("Accept", "application/json")
    transfer.AddHeader("Accept-Encoding", "identity")
    cookies = cookieHeader()
    firstParty = Left(url, Len("https://api.bilibili.com/")) = "https://api.bilibili.com/" or Left(url, Len("https://passport.bilibili.com/")) = "https://passport.bilibili.com/" or Left(url, Len("https://app.bilibili.com/")) = "https://app.bilibili.com/"
    if cookies <> "" and firstParty then transfer.AddHeader("Cookie", cookies)
    body = ""
    if params <> invalid then body = query(params)
    if not post and body <> "" then url = url + "?" + body
    transfer.SetUrl(url)
    if filename <> ""
        started = transfer.AsyncGetToFile(filename)
    else if post
        transfer.AddHeader("Content-Type", "application/x-www-form-urlencoded")
        started = transfer.AsyncPostFromString(body)
    else
        started = transfer.AsyncGetToString()
    end if
    if not started then return {code: -999, message: "Network request could not start"}
    event = wait(18000, port)
    if event = invalid
        transfer.AsyncCancel()
        return {code: -999, message: "Network timeout"}
    end if
    code = event.GetResponseCode()
    m.replyCookies = {}
    for each header in event.GetResponseHeadersArray()
        for each name in header
            if LCase(name) = "set-cookie"
                firstPart = S(header[name]).Split(";")[0]
                equalsAt = Instr(1, firstPart, "=")
                if equalsAt > 0
                    cookieName = Left(firstPart, equalsAt - 1)
                    for each allowed in ["SESSDATA", "bili_jct", "DedeUserID", "buvid3", "buvid4"]
                        if cookieName = allowed then m.replyCookies[allowed] = Mid(firstPart, equalsAt + 1)
                    end for
                end if
            end if
        end for
    end for
    if code < 200 or code >= 300 then return {code: -999, message: "HTTP " + S(code)}
    if filename <> "" then return {code: 0, file: filename}
    if raw then return {code: 0, body: event.GetString()}
    json = ParseJson(event.GetString())
    if json = invalid then return {code: -999, message: "Invalid API response"}
    if type(json) = "roArray" then return {code: 0, data: json}
    return json
end function

' TV application signing mirrors the MIT-licensed BiliTVNative TvLoginSigner.
function tvSigned(params as Object) as Object
    params.appkey = "4409e2ce8ffd12b8"
    params.ts = S(CreateObject("roDateTime").AsSeconds())
    params.sign = md5(query(params) + "59b43e04ad6965f34319062b478f83dd")
    return params
end function

function signed(params as Object) as Object
    if m.wbi = invalid or not m.wbi.DoesExist("img")
        nav = http("https://api.bilibili.com/x/web-interface/nav")
        data = Obj(nav.data)
        images = Obj(data.wbi_img)
        a = S(images.img_url).Split("/")
        b = S(images.sub_url).Split("/")
        if a.Count() > 0 and b.Count() > 0
            m.wbi = {img: a.Peek().Split(".")[0], sub: b.Peek().Split(".")[0]}
        end if
    end if
    if m.wbi = invalid then return params
    raw = S(m.wbi.img) + S(m.wbi.sub)
    mixTable = [46,47,18,2,53,8,23,32,15,50,10,31,58,3,45,35,27,43,5,49,33,9,42,19,29,28,14,39,12,38,41,13]
    mix = ""
    for each index in mixTable
        mix = mix + Mid(raw, index + 1, 1)
    end for
    params.wts = S(CreateObject("roDateTime").AsSeconds())
    for each key in params
        value = S(params[key])
        for each char in ["!", "'", "(", ")", "*"]
            value = value.Replace(char, "")
        end for
        params[key] = value
    end for
    params.w_rid = md5(query(params) + mix)
    return params
end function

function videoItem(item as Object) as Object
    owner = Obj(item.owner)
    history = Obj(item.history)
    bvid = S(item.bvid)
    if bvid = "" then bvid = S(history.bvid)
    title = S(item.title).Replace("<em class=" + Chr(34) + "keyword" + Chr(34) + ">", "").Replace("</em>", "")
    title = title.Replace("&amp;", "&").Replace("&quot;", Chr(34)).Replace("&lt;", "<").Replace("&gt;", ">")
    cover = S(fallback(item.pic, item.cover))
    if Left(cover, 2) = "//" then cover = "https:" + cover
    author = S(owner.name)
    if author = "" then author = S(fallback(item.author, fallback(item.author_name, item.name)))
    return {bvid: bvid, aid: S(fallback(item.aid, history.oid)), cid: S(fallback(item.cid, history.cid)), title: title, cover: cover, author: author, mid: S(fallback(owner.mid, fallback(item.mid, item.author_mid))), duration: S(item.duration), views: fallback(Obj(item.stat).view, item.play), progress: fallback(item.progress, 0)}
end function

function mapped(items as Dynamic) as Object
    output = []
    for each item in Arr(items)
        entry = videoItem(Obj(item))
        if entry.bvid <> "" then output.Push(entry)
        if output.Count() >= 20 then exit for
    end for
    return output
end function

function xml(value as Dynamic) as String
    return S(value).Replace("&", "&amp;").Replace(Chr(34), "&quot;").Replace("<", "&lt;").Replace(">", "&gt;")
end function

function dashRepresentation(rep as Object, kind as String) as String
    base = S(fallback(rep.baseUrl, rep.base_url))
    segment = Obj(fallback(rep.SegmentBase, rep.segment_base))
    initRange = S(fallback(segment.Initialization, segment.initialization))
    indexRange = S(fallback(segment.indexRange, segment.index_range))
    ' Bilibili may declare Level 5.1 even for ordinary 1080p AVC.
    ' A generic AVC declaration lets Roku inspect the actual initialization data.
    codec = S(rep.codecs)
    if kind = "video" and Left(codec, 5) = "avc1." then codec = "avc1"
    attrs = " id=" + Chr(34) + xml(rep.id) + Chr(34) + " bandwidth=" + Chr(34) + xml(rep.bandwidth) + Chr(34) + " codecs=" + Chr(34) + xml(codec) + Chr(34)
    if kind = "video" then attrs = attrs + " width=" + Chr(34) + xml(rep.width) + Chr(34) + " height=" + Chr(34) + xml(rep.height) + Chr(34)
    return "<AdaptationSet contentType=" + Chr(34) + kind + Chr(34) + " mimeType=" + Chr(34) + kind + "/mp4" + Chr(34) + "><Representation" + attrs + "><BaseURL>" + xml(base) + "</BaseURL><SegmentBase indexRange=" + Chr(34) + xml(indexRange) + Chr(34) + "><Initialization range=" + Chr(34) + xml(initRange) + Chr(34) + "/></SegmentBase></Representation></AdaptationSet>"
end function

sub runRequest()
    req = m.top.request
    m.auth = Obj(req.auth)
    m.wbi = req.wbi
    p = Obj(req.params)
    action = req.action
    r = {action: action, id: req.id, ok: true, background: req.background}
    if p.generation <> invalid then r.generation = p.generation
    api = "https://api.bilibili.com"
    response = {code: 0}
    if action = "bootstrap"
        device = CreateObject("roDeviceInfo")
        r.device = {model: device.GetModel(), name: device.GetModelDisplayName(), os: device.GetOSVersion(), videoMode: device.GetVideoMode(), locale: device.GetCurrentLocale()}
        r.device.h2644k = device.CanDecodeVideo({codec: "h264", profile: "high", level: "5.1", width: 3840, height: 2160, framerate: 30})
        r.device.hevc4k = device.CanDecodeVideo({codec: "hevc", profile: "main", level: "5.1", width: 3840, height: 2160, framerate: 30})
        response = http(api + "/x/web-interface/popular", {pn: "1", ps: "18"})
        r.items = mapped(Obj(response.data).list)
    else if action = "recommend"
        response = http(api + "/x/web-interface/wbi/index/top/feed/rcmd", signed({fresh_idx: S(p.page), fresh_type: "4", ps: "18"}))
        r.items = mapped(Obj(response.data).item)
    else if action = "popular"
        response = http(api + "/x/web-interface/popular", {pn: S(p.page), ps: "18"})
        r.items = mapped(Obj(response.data).list)
    else if action = "region"
        response = http(api + "/x/web-interface/newlist", {rid: S(p.rid), pn: S(p.page), ps: "18"})
        r.items = mapped(Obj(response.data).archives)
    else if action = "search"
        response = http(api + "/x/web-interface/wbi/search/type", signed({search_type: "video", keyword: S(p.keyword), page: S(p.page), page_size: "18", order: S(p.order)}))
        r.items = mapped(Obj(response.data).result)
    else if action = "related"
        response = http(api + "/x/web-interface/archive/related", {bvid: S(p.bvid)})
        r.items = mapped(response.data)
    else if action = "up"
        response = http(api + "/x/space/wbi/arc/search", signed({mid: S(p.mid), pn: S(p.page), ps: "18"}))
        r.items = mapped(Obj(Obj(response.data).list).vlist)
    else if action = "history"
        response = http(api + "/x/web-interface/history/cursor", {ps: "18", max: S(p.max), view_at: S(p.view_at), type: "archive"})
        r.items = mapped(Obj(response.data).list)
        r.cursor = Obj(response.data).cursor
    else if action = "dynamic"
        response = http(api + "/x/polymer/web-dynamic/v1/feed/all", {type: "video", offset: S(p.offset)})
        items = []
        for each entry in Arr(Obj(response.data).items)
            modules = Obj(entry.modules)
            archive = Obj(Obj(Obj(modules.module_dynamic).major).archive)
            if archive.bvid <> invalid
                v = videoItem(archive)
                v.author = S(Obj(modules.module_author).name)
                items.Push(v)
            end if
        end for
        r.items = items
        r.offset = Obj(response.data).offset
    else if action = "detail"
        response = http(api + "/x/web-interface/view", {bvid: S(p.bvid)})
        data = Obj(response.data)
        if response.code = 0
            r.video = videoItem(data)
            r.pages = data.pages
            r.description = data.desc
            r.stats = data.stat
        else if p.summary <> invalid
            originalError = S(response.message)
            response = http(api + "/x/player/pagelist", {bvid: S(p.bvid)})
            r.video = videoItem(Obj(p.summary))
            r.pages = response.data
            r.description = ""
            r.notice = "Detailed metadata unavailable: " + originalError
            if Arr(r.pages).Count() > 0 then r.video.cid = S(r.pages[0].cid)
            if r.video.title = "" and Arr(r.pages).Count() > 0 then r.video.title = S(r.pages[0].part)
            if r.video.title = "" then r.video.title = S(p.bvid)
            descriptionResult = http(api + "/x/web-interface/archive/desc", {bvid: S(p.bvid)})
            if descriptionResult.code = 0 then r.description = S(descriptionResult.data)
        end if
    else if action = "play"
        fnval = "16"
        if p.forceMp4 = true then fnval = "1"
        response = http(api + "/x/player/wbi/playurl", signed({bvid: S(p.bvid), cid: S(p.cid), qn: S(p.qn), fnval: fnval, fourk: "1"}))
        data = Obj(response.data)
        r.qualities = data.accept_description
        r.qualityIds = data.accept_quality
        r.quality = data.quality
        r.supportFormats = data.support_formats
        r.headers = {referer: "https://www.bilibili.com/", userAgent: "Mozilla/5.0"}
        urls = Arr(data.durl)
        if urls.Count() > 0
            r.url = urls[0].url
            r.format = "mp4"
            r.length = urls[0].length / 1000
        else
            dash = Obj(data.dash)
            videos = Arr(dash.video)
            audios = Arr(dash.audio)
            chosen = invalid
            for each rep in videos
                supported = S(rep.codecid) = "7" and rep.id <= 80
                if p.allow4k = true and rep.id >= 120 and S(rep.codecid) = "12" then supported = true
                if supported
                    if S(p.quality) = "auto"
                        if rep.id <= 80
                            if chosen = invalid
                                chosen = rep
                            else if rep.id > chosen.id
                                chosen = rep
                            end if
                        end if
                    else
                        if rep.id <= Val(S(p.qn))
                            if chosen = invalid
                                chosen = rep
                            else if rep.id > chosen.id
                                chosen = rep
                            end if
                        end if
                        if S(rep.id) = S(p.qn) then exit for
                    end if
                end if
            end for
            if chosen <> invalid and audios.Count() > 0
                r.quality = chosen.id
                mpd = "<?xml version=" + Chr(34) + "1.0" + Chr(34) + "?><MPD xmlns=" + Chr(34) + "urn:mpeg:dash:schema:mpd:2011" + Chr(34) + " type=" + Chr(34) + "static" + Chr(34) + " profiles=" + Chr(34) + "urn:mpeg:dash:profile:isoff-on-demand:2011" + Chr(34) + " minBufferTime=" + Chr(34) + "PT1.5S" + Chr(34) + " mediaPresentationDuration=" + Chr(34) + "PT" + xml(dash.duration) + "S" + Chr(34) + "><Period>"
                mpd = mpd + dashRepresentation(chosen, "video") + dashRepresentation(audios[0], "audio") + "</Period></MPD>"
                filename = "tmp:/bili-" + S(req.id) + ".mpd"
                WriteAsciiFile(filename, mpd)
                r.url = filename
                r.format = "dash"
                r.length = dash.duration
            else
                r.ok = false
                r.error = "No supported video stream returned for this account"
            end if
        end if
    else if action = "qr"
        if p.method = "web"
            response = http("https://passport.bilibili.com/x/passport-login/web/qrcode/generate")
        else
            response = http("https://passport.bilibili.com/x/passport-tv-login/qrcode/auth_code", tvSigned({local_id: "0"}), true)
        end if
        r.data = response.data
    else if action = "poll"
        if p.method = "web"
            response = http("https://passport.bilibili.com/x/passport-login/web/qrcode/poll", {qrcode_key: S(p.key)})
            data = Obj(response.data)
            r.status = data.code
            r.message = data.message
        else
            response = http("https://passport.bilibili.com/x/passport-tv-login/qrcode/poll", tvSigned({local_id: "0", auth_code: S(p.key)}), true)
            data = Obj(response.data)
            r.status = response.code
            r.message = response.message
            if response.code = 86039 then r.status = 86101
            if response.code = 86038 or response.code = 86090 or response.code = 86039 then response.code = 0
        end if
        if r.status = 0
            auth = Obj(m.replyCookies)
            resultUrl = S(data.url)
            parts = resultUrl.Split("?")
            if parts.Count() > 1
                for each pair in parts[1].Split("&")
                    equalAt = Instr(1, pair, "=")
                    if equalAt > 0
                        key = Left(pair, equalAt - 1)
                        if not auth.DoesExist(key)
                            if key = "SESSDATA" or key = "bili_jct" or key = "DedeUserID" then auth[key] = CreateObject("roUrlTransfer").Unescape(Mid(pair, equalAt + 1))
                        end if
                    end if
                end for
            end if
            for each entry in Arr(Obj(data.cookie_info).cookies)
                key = S(entry.name)
                for each allowed in ["SESSDATA", "bili_jct", "DedeUserID", "buvid3", "buvid4"]
                    if key = allowed then auth[key] = S(entry.value)
                end for
            end for
            r.auth = auth
        end if
    else if action = "profile" or action = "session"
        response = http(api + "/x/web-interface/nav")
        data = Obj(response.data)
        r.profile = {name: data.uname, mid: S(data.mid), vip: data.vipStatus, face: data.face}
    else if action = "heartbeat"
        response = http(api + "/x/click-interface/web/heartbeat", {bvid: S(p.bvid), cid: S(p.cid), played_time: S(p.position), csrf: S(m.auth.bili_jct)}, true)
    else if action = "socialStatus"
        r.revision = p.revision
        r.bvid = S(p.bvid)
        r.social = {}
        liked = http(api + "/x/web-interface/archive/has/like", {bvid: S(p.bvid)})
        if liked.code = 0 then r.social.like = liked.data = 1
        coins = http(api + "/x/web-interface/archive/coins", {bvid: S(p.bvid)})
        if coins.code = 0 then r.social.coin = Val(S(Obj(coins.data).multiply)) > 0
        favoriteId = S(p.aid)
        if favoriteId = "" then favoriteId = S(p.bvid)
        favourite = http(api + "/x/v2/fav/video/favoured", {aid: favoriteId})
        if favourite.code = 0 then r.social.favorite = Obj(favourite.data).favoured = true
    else if action = "like"
        likeValue = "1"
        if p.unlike = true then likeValue = "2"
        response = http(api + "/x/web-interface/archive/like", {bvid: S(p.bvid), like: likeValue, csrf: S(m.auth.bili_jct)}, true)
        r.liked = likeValue = "1"
    else if action = "coin"
        response = http(api + "/x/web-interface/coin/add", {bvid: S(p.bvid), multiply: "1", select_like: "0", csrf: S(m.auth.bili_jct)}, true)
    else if action = "triple"
        if S(m.auth.buvid3) = ""
            deviceCookie = http(api + "/x/frontend/finger/spi")
            if deviceCookie.code = 0
                m.auth.buvid3 = Obj(deviceCookie.data).b_3
                m.auth.buvid4 = Obj(deviceCookie.data).b_4
            end if
        end if
        if S(m.auth.buvid3) = ""
            response = {code: -999, message: "Device cookie unavailable; no triple request sent"}
        else
            response = http(api + "/x/web-interface/archive/like/triple", {bvid: S(p.bvid), csrf: S(m.auth.bili_jct)}, true)
            r.social = Obj(response.data)
        end if
    else if action = "favfolders"
        response = http(api + "/x/v3/fav/folder/created/list-all", {up_mid: S(m.auth.DedeUserID)})
        r.folders = Obj(response.data).list
    else if action = "favorite"
        response = http(api + "/x/v3/fav/resource/deal", {rid: S(p.aid), type: "2", add_media_ids: S(p.folder), csrf: S(m.auth.bili_jct)}, true)
    else if action = "comments"
        response = http(api + "/x/v2/reply", {oid: S(p.aid), type: "1", pn: S(p.page), ps: "10", sort: "2"})
        lines = []
        for each reply in Arr(Obj(response.data).replies)
            lines.Push(S(Obj(reply.member).uname) + ": " + S(Obj(reply.content).message))
        end for
        r.lines = lines
    else if action = "danmaku"
        segment = S(fallback(p.segment, 1))
        filename = "tmp:/dm-" + S(req.id) + ".bin"
        response = http(api + "/x/v2/dm/web/seg.so", {type: "1", oid: S(p.cid), segment_index: segment}, false, false, filename)
        r.entries = []
        if response.code = 0 then r.entries = parseDanmakuSegment(filename)
        CreateObject("roFileSystem").Delete(filename)
        r.cid = S(p.cid)
        r.segment = segment
    else if action = "subtitleList"
        response = http(api + "/x/player/wbi/v2", signed({bvid: S(p.bvid), cid: S(p.cid)}))
        r.subtitles = Arr(Obj(Obj(response.data).subtitle).subtitles)
    else if action = "videoshot"
        response = http(api + "/x/player/videoshot", {bvid: S(p.bvid), cid: S(p.cid)})
        r.videoshot = Obj(response.data)
        r.cid = S(p.cid)
        r.videoshot.timestamps = []
        dataUrl = S(r.videoshot.pvdata)
        if Left(dataUrl, 2) = "//" then dataUrl = "https:" + dataUrl
        if Left(dataUrl, 7) = "http://" then dataUrl = "https://" + Mid(dataUrl, 8)
        if dataUrl <> "" and response.code = 0
            filename = "tmp:/preview-" + S(req.id) + ".bin"
            timestamps = http(dataUrl, invalid, false, false, filename)
            if timestamps.code = 0
                bytes = CreateObject("roByteArray")
                if bytes.ReadFile(filename)
                    for i = 0 to MinProto(bytes.Count() - 2, 12000) step 2
                        r.videoshot.timestamps.Push((bytes[i] << 8) or bytes[i + 1])
                    end for
                end if
            end if
            CreateObject("roFileSystem").Delete(filename)
        end if
    else if action = "subtitle"
        url = S(p.url)
        if Left(url, 2) = "//" then url = "https:" + url
        response = http(url)
        if type(response.body) = "roArray"
            r.cues = response.body
            response.code = 0
        else if response.code = invalid
            response.code = -999
            response.message = "No subtitle data"
        end if
    else if action = "airjump"
        response = http("https://bsbsb.top/api/skipSegments?videoID=" + encode(p.bvid) + "&category=sponsor&category=intro&category=outro&category=interaction&category=selfpromo")
        r.segments = Arr(response.data)
        if response.code = -999 then response.code = 0
    else if action = "suggest"
        response = http("https://s.search.bilibili.com/main/suggest", {term: S(p.keyword), main_ver: "v1", highlight: "", func: "suggest", suggest_type: "accurate", sub_type: "tag", tag_num: "8"})
        tags = Arr(Obj(response.result).tag)
        r.suggestions = []
        r.keyword = S(p.keyword)
        for each tag in tags
            r.suggestions.Push(S(tag.value))
        end for
        if response.code = invalid then response.code = 0
    else if action = "hotSearch"
        response = http(api + "/x/web-interface/search/square", {limit: "10", platform: "web"})
        r.terms = []
        for each term in Arr(Obj(Obj(response.data).trending).list)
            r.terms.Push(S(term.keyword))
        end for
    else
        r.ok = false
        r.error = "Unsupported request"
    end if
    if response.code <> 0
        r.ok = false
        r.error = S(response.message) + " (" + S(response.code) + ")"
    end if
    r.wbi = m.wbi
    m.top.result = r
end sub
