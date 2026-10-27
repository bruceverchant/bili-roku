sub init()
    m.top.backgroundURI = ""
    imageAgent = CreateObject("roHttpAgent")
    imageAgent.SetCertificatesFile("common:/certs/ca-bundle.crt")
    imageAgent.InitClientCertificates()
    imageAgent.AddHeader("User-Agent", "Mozilla/5.0")
    imageAgent.AddHeader("Referer", "https://www.bilibili.com/")
    m.top.SetHttpAgent(imageAgent)
    m.strings = translations()
    m.store = CreateObject("roRegistrySection", "BiliRoku")
    m.auth = readStore("account", {})
    m.prefs = normalizePreferences(readStore("preferences", {}))
    m.confirmActive = false
    m.suggestCountdown = 0
    m.history = readStore("history", [])
    m.searchHistory = readStore("searches", [])
    m.lang = "en"
    locale = CreateObject("roDeviceInfo").GetCurrentLocale()
    if Left(locale, 2) = "zh" then m.lang = "zh"
    if m.prefs.language <> "auto" then m.lang = m.prefs.language
    m.heading = m.top.FindNode("heading")
    m.status = m.top.FindNode("status")
    m.footer = m.top.FindNode("footer")
    m.body = m.top.FindNode("body")
    m.sidebar = m.top.FindNode("sidebar")
    m.video = m.top.FindNode("video")
    m.hud = m.top.FindNode("playerHud")
    m.heading.font = font(32)
    m.status.font = font(19)
    m.footer.font = font(18)
    m.top.FindNode("playerTitle").font = font(25)
    m.top.FindNode("playerInfo").font = font(18)
    m.top.FindNode("playerAuthor").font = font(18)
    m.top.FindNode("playerClock").font = font(20)
    m.video.ObserveField("state", "videoStateChanged")
    m.video.ObserveField("position", "positionChanged")
    m.video.ObserveField("bufferingStatus", "bufferingChanged")
    m.video.notificationInterval = 0.25
    m.clock = m.top.FindNode("clock")
    m.clock.ObserveField("fire", "tick")
    m.clock.control = "start"
    m.qrTimer = m.top.FindNode("qrTimer")
    m.qrTimer.ObserveField("fire", "pollLogin")
    m.navKeys = ["recommend", "popular", "regions", "search", "dynamic", "history", "account", "settings"]
    m.nav = 1
    m.navFocus = false
    m.items = []
    m.selected = 0
    m.page = 1
    m.feed = "popular"
    m.screen = "feed"
    m.order = "totalrank"
    m.keyword = ""
    m.rid = "1"
    m.offset = ""
    m.cursor = {}
    m.historyCursors = {"1": {max: "0", view_at: "0"}}
    m.dynamicOffsets = {"1": ""}
    m.tasks = {}
    m.seq = 0
    m.busy = false
    m.hudSeconds = 0
    m.heartbeatSeconds = 0
    m.activeVideo = invalid
    m.handlingPlayError = false
    m.forceStart = false
    m.forceMp4 = false
    m.autoStart = false
    m.waitingRelated = false
    m.profile = {}
    m.loginGeneration = 0
    m.loginMethod = "tv"
    m.qrExpired = false
    m.qrStatus = 86101
    m.pendingLogin = false
    m.dmEntries = []
    m.subtitleCues = []
    m.skipSegments = []
    m.dmCursor = 0
    m.dmRequestedSegment = 0
    m.dmLastPosition = -1
    m.subtitleCursor = 0
    m.controlFocus = -1
    m.lastDmSlot = 0
    m.skipSeen = {}
    m.socialRevision = 0
    m.socialIndex = 0
    m.socialState = {like: false, coin: false, favorite: false}
    m.socialConfirmed = {like: false, coin: false, favorite: false}
    m.holdPressed = false
    m.holdTriggered = false
    m.holdTimer = m.top.FindNode("holdTimer")
    m.holdTimer.ObserveField("fire", "holdTick")
    applyTheme()
    createTextOverlays()
    ' App menus sit above video, danmaku and subtitles.
    m.top.RemoveChild(m.body)
    m.top.AppendChild(m.body)
    createPlaybackFeedback()
    drawSidebar()
    m.heading.text = L("popular")
    m.footer.text = L("controls")
    request("bootstrap", {})
    m.top.SetFocus(true)
end sub

function readStore(key as String, alternate as Dynamic) as Dynamic
    value = m.store.Read(key)
    if value <> ""
        result = ParseJson(value)
        if result <> invalid then return result
    end if
    return alternate
end function

sub saveStore(key as String, value as Dynamic)
    m.store.Write(key, FormatJson(value))
    m.store.Flush()
end sub

function textValue(value as Dynamic) as String
    if value = invalid then return ""
    if type(value) = "roString" or type(value) = "String" then return value
    return value.ToStr()
end function

function font(size as Integer) as Object
    if m.fontCache = invalid then m.fontCache = {}
    key = textValue(size)
    if m.fontCache.DoesExist(key) then return m.fontCache[key]
    f = CreateObject("roSGNode", "Font")
    f.uri = "pkg:/fonts/NotoSansSC.ttf"
    f.size = size
    m.fontCache[key] = f
    return f
end function

function label(parent as Object, text as String, x as Integer, y as Integer, width as Integer, height as Integer, size = 22 as Integer, color = "0xF7F7FAFF" as String) as Object
    node = parent.CreateChild("Label")
    node.translation = [x, y]
    node.width = width
    node.height = height
    node.font = font(size)
    node.color = color
    node.text = text
    return node
end function

function rect(parent as Object, x as Integer, y as Integer, width as Integer, height as Integer, color as String) as Object
    node = parent.CreateChild("Rectangle")
    node.translation = [x, y]
    node.width = width
    node.height = height
    node.color = color
    return node
end function

function icon(parent as Object, name as String, x as Integer, y as Integer, size = 28 as Integer, variant = "" as String) as Object
    node = parent.CreateChild("Poster")
    node.uri = "pkg:/images/icons/" + name + variant + ".png"
    node.translation = [x, y]
    node.width = size
    node.height = size
    return node
end function

sub clearBody()
    m.body.RemoveChildrenIndex(m.body.GetChildCount(), 0)
    m.cards = []
end sub

sub drawSidebar()
    m.sidebar.RemoveChildrenIndex(m.sidebar.GetChildCount(), 0)
    rect(m.sidebar, 0, 0, 242, 720, "0x18141BFF")
    label(m.sidebar, "bilibili", 55, 50, 170, 50, 33, "0xFB7299FF")
    for i = 0 to m.navKeys.Count() - 1
        if i = m.nav
            color = "0x302833FF"
            if m.navFocus then color = "0xFB7299FF"
            rect(m.sidebar, 32, 140 + i * 57, 185, 49, color)
        end if
        icon(m.sidebar, m.navKeys[i], 48, 151 + i * 57, 27)
        label(m.sidebar, L(m.navKeys[i]), 90, 147 + i * 57, 125, 39, 23)
    end for
end sub

sub request(action as String, params as Object, background = false as Boolean)
    if action = "play" then showBuffering("loadingVideo")
    if action = "like" or action = "coin" or action = "favorite" or action = "triple" then m.socialRevision = m.socialRevision + 1
    if action = "socialStatus" then params.revision = m.socialRevision
    m.seq = m.seq + 1
    id = textValue(m.seq)
    task = CreateObject("roSGNode", "ApiTask")
    task.request = {action: action, params: params, auth: m.auth, wbi: m.wbi, id: id, background: background}
    task.ObserveField("result", "requestDone")
    m.tasks[id] = task
    if not background
        m.busy = true
        m.status.text = L("loading")
        m.foregroundId = id
    end if
    task.control = "run"
end sub

sub requestDone(event as Object)
    r = event.GetData()
    if r = invalid then return
    m.tasks.Delete(r.id)
    if not r.background and r.id <> m.foregroundId then return
    if r.wbi <> invalid then m.wbi = r.wbi
    if r.id = m.foregroundId
        m.busy = false
        m.status.text = ""
        m.lastForegroundSuccess = r.ok
        m.lastForegroundAction = r.action
    end if
    if r.action = "heartbeat" then return
    if r.action = "socialStatus"
        if m.detail = invalid then return
        if r.bvid <> m.detail.bvid then return
        if r.revision <> m.socialRevision then return
        for each key in r.social
            if r.social[key] = true or not m.socialConfirmed[key] then m.socialState[key] = r.social[key]
        end for
        if m.screen = "detail" then drawDetailActions()
        return
    end if
    if r.action = "videoshot"
        if m.activeVideo <> invalid and r.cid = m.activeCid and r.ok then m.previewData = r.videoshot
        return
    end if
    if r.action = "session"
        if r.ok then m.profile = r.profile
        return
    end if
    if r.action = "suggest"
        if m.screen = "keyboard" and m.keyboardPurpose = "search" and r.ok
            if r.keyword = m.keyboardText and m.pinyinBuffer = ""
                m.keyboardCandidates = r.suggestions
                m.keyboardCandidateIndex = 0
                m.keyboardCandidateMode = "suggest"
                drawKeyboard()
            end if
        end if
        return
    end if
    if r.action = "danmaku"
        if m.activeVideo = invalid then return
        if r.cid <> m.activeCid then return
        if r.ok and r.entries <> invalid
            m.dmEntries = r.entries
            m.dmCursor = 0
            m.dmLastPosition = -1
        end if
        return
    else if r.action = "subtitle"
        if r.ok and r.cues <> invalid then m.subtitleCues = r.cues
        m.subtitleCursor = 0
        return
    else if r.action = "airjump"
        if r.ok and r.segments <> invalid then m.skipSegments = r.segments
        return
    else if r.action = "hotSearch"
        if m.screen <> "menu" or m.menuTitle <> L("searchTitle") then return
        if r.ok
            for each term in r.terms
                if m.menu.Count() < 20 then m.menu.Push({label: term, id: "searchTerm", value: term})
            end for
            drawMenu()
        end if
        return
    else if r.action = "subtitleList"
        entries = [{label: L("subtitleOff"), id: "subtitleOff"}]
        if r.ok
            for each track in r.subtitles
                entries.Push({label: textValue(track.lan_doc), id: "subtitleTrack", value: track.subtitle_url})
            end for
        end if
        showMenu(L("subtitles"), entries, "player")
        return
    end if
    if r.action = "poll"
        if r.generation <> m.loginGeneration then return
        if not r.ok
            if m.screen = "login" then m.status.text = L("network") + " · " + textValue(r.error)
        else if r.status = 0 and r.auth <> invalid and r.auth.SESSDATA <> invalid
            m.auth = r.auth
            m.pendingLogin = true
            m.qrTimer.control = "stop"
            m.status.text = L("verifyingLogin")
            request("profile", {})
        else if r.status = 0
            m.qrTimer.control = "stop"
            m.qrExpired = true
            m.status.text = L("loginMissingCredentials")
        else if r.status = 86038
            m.qrTimer.control = "stop"
            m.qrExpired = true
            m.status.text = L("qrExpired")
        else if r.status = 86090
            m.qrStatus = 86090
            m.status.text = L("qrScanned")
        else
            m.qrStatus = r.status
            m.status.text = L("qrWait")
        end if
        return
    end if
    if not r.ok
        m.status.text = L("network") + "  " + textValue(r.error)
        if r.action = "profile" and m.pendingLogin
            m.auth = {}
            m.pendingLogin = false
            m.qrExpired = true
            m.status.text = L("loginVerifyFailed") + " · " + textValue(r.error)
        end if
        if r.action = "play"
            hideBuffering()
            showDetail()
        end if
        return
    end if
    if r.action = "bootstrap"
        m.device = r.device
        m.items = r.items
        drawFeed()
        if loggedIn() then request("session", {}, true)
    else if r.items <> invalid
        m.items = r.items
        m.selected = 0
        if r.cursor <> invalid
            m.cursor = r.cursor
            m.historyCursors[textValue(m.page + 1)] = r.cursor
        end if
        if r.offset <> invalid
            m.offset = r.offset
            m.dynamicOffsets[textValue(m.page + 1)] = r.offset
        end if
        m.screen = "feed"
        drawFeed()
        if m.waitingRelated and m.items.Count() > 0
            m.waitingRelated = false
            loadDetail(m.items[0])
            m.autoStart = true
        end if
    else if r.action = "detail"
        m.detail = r.video
        m.pages = r.pages
        if m.pages = invalid then m.pages = []
        m.description = textValue(r.description)
        m.episodeIndex = 0
        showDetail()
        if loggedIn() then request("socialStatus", {bvid: m.detail.bvid, aid: m.detail.aid}, true)
        if r.notice <> invalid then m.status.text = textValue(r.notice)
        if m.autoStart
            m.autoStart = false
            startPlayback()
        end if
    else if r.action = "play"
        launchPlayer(r)
    else if r.action = "qr"
        if m.screen <> "login" then return
        if r.generation <> m.loginGeneration then return
        if m.loginMethod = "web" then m.qrKey = r.data.qrcode_key else m.qrKey = r.data.auth_code
        m.qr.text = r.data.url
        m.qrExpired = false
        m.qrStatus = 86101
        m.status.text = L("qrWait")
        m.qrTimer.control = "start"
    else if r.action = "profile"
        m.profile = r.profile
        if m.pendingLogin
            saveStore("account", m.auth)
            m.pendingLogin = false
            print "[BILI-AUTH] Session verified and saved on TV"
        end if
        showAccount()
    else if r.action = "comments"
        showText(L("comments"), r.lines.Join(Chr(10) + Chr(10)))
    else if r.action = "favfolders"
        entries = []
        if r.folders <> invalid
            for each folder in r.folders
                entries.Push({label: textValue(folder.title), id: "favoriteFolder", value: textValue(folder.id)})
            end for
        end if
        showMenu(L("chooseFolder"), entries, "detail")
    else if r.action = "triple"
        if r.social = invalid then r.social = {}
        if r.social.like = true then m.socialState.like = true
        if r.social.coin = true then m.socialState.coin = true
        if r.social.fav = true then m.socialState.favorite = true
        for each key in m.socialState
            if m.socialState[key] then m.socialConfirmed[key] = true
        end for
        if m.screen = "detail" then drawDetailActions()
        if m.socialState.like and m.socialState.coin and m.socialState.favorite
            m.status.text = L("tripleSuccess")
        else
            m.status.text = L("triplePartial")
        end if
        request("socialStatus", {bvid: m.detail.bvid, aid: m.detail.aid}, true)
    else if r.action = "like" or r.action = "coin" or r.action = "favorite"
        m.socialState[r.action] = true
        if r.action = "like" then m.socialState.like = r.liked
        m.socialConfirmed[r.action] = m.socialState[r.action]
        if m.screen = "detail" then drawDetailActions()
        m.status.text = L("success")
        request("socialStatus", {bvid: m.detail.bvid, aid: m.detail.aid}, true)
    end if
end sub

sub loadFeed()
    m.screen = "feed"
    m.qrTimer.control = "stop"
    if m.feed = "history" and not loggedIn()
        m.items = m.history
        m.selected = 0
        drawFeed()
        m.status.text = L("localOnly")
        return
    end if
    if (m.feed = "dynamic") and not loggedIn()
        showLogin()
        return
    end if
    params = {page: m.page, rid: m.rid, keyword: m.keyword, order: m.order, offset: m.offset, max: "0", view_at: "0"}
    if m.feed = "history" and m.historyCursors.DoesExist(textValue(m.page))
        cursor = m.historyCursors[textValue(m.page)]
        params.max = cursor.max
        params.view_at = cursor.view_at
    end if
    if m.feed = "dynamic" and m.dynamicOffsets.DoesExist(textValue(m.page)) then params.offset = m.dynamicOffsets[textValue(m.page)]
    if m.detail <> invalid
        params.bvid = m.detail.bvid
        params.mid = m.detail.mid
    end if
    m.heading.text = L(m.feed)
    if m.feed = "search" then m.heading.text = L("search") + " · " + m.keyword
    clearBody()
    m.items = []
    m.selected = 0
    request(m.feed, params)
end sub

sub drawFeed()
    clearBody()
    m.heading.text = L(m.feed)
    if m.feed = "region" then m.heading.text = L("regions") + " · " + m.regionName
    if m.feed = "search" then m.heading.text = L("search") + " · " + m.keyword
    if m.feed = "up" then m.heading.text = L("moreUp")
    if m.items.Count() = 0
        label(m.body, L("empty"), 282, 248, 910, 100, 28)
    else
        first = Int(m.selected / 6) * 6
        for slot = 0 to 5
            index = first + slot
            if index < m.items.Count()
                item = m.items[index]
                x = 282 + (slot mod 3) * 307
                y = 153 + Int(slot / 3) * 252
                color = "0x24242CFF"
                if index = m.selected and not m.navFocus then color = "0xFB7299FF"
                frame = rect(m.body, x - 3, y - 3, 296, 240, color)
                m.cards.Push({frame: frame, index: index})
                rect(m.body, x, y, 290, 234, "0x1A1A20FF")
                placeholder = m.body.CreateChild("Poster")
                placeholder.translation = [x, y]
                placeholder.width = 290
                placeholder.height = 163
                placeholder.uri = "pkg:/images/placeholder.jpg"
                poster = m.body.CreateChild("Poster")
                poster.translation = [x, y]
                poster.width = 290
                poster.height = 163
                poster.loadWidth = 320
                poster.loadHeight = 180
                poster.loadDisplayMode = "scaleToFill"
                poster.uri = thumbnail(item.cover)
                title = label(m.body, item.title, x + 8, y + 168, 274, 43, 18)
                title.wrap = true
                title.maxLines = 2
                durationText = textValue(item.duration)
                if Instr(1, durationText, ":") = 0 and durationText <> "" then durationText = timeText(Val(durationText))
                rect(m.body, x + 219, y + 133, 65, 25, "0x101014DC")
                label(m.body, durationText, x + 224, y + 135, 61, 23, 16)
                label(m.body, item.author, x + 8, y + 213, 166, 25, 16, "0xB7B7C4FF")
                icon(m.body, "views", x + 182, y + 215, 16, "-muted")
                label(m.body, compactNumber(item.views), x + 203, y + 213, 79, 23, 16, "0xB7B7C4FF")
            end if
        end for
        focused = m.items[m.selected]
        m.status.text = focused.author
    end if
    m.footer.text = L("controls") + "   ·   " + L("page") + " " + textValue(m.page) + "   " + textValue(m.selected + 1) + "/" + textValue(m.items.Count())
end sub

sub updateFeedFocus()
    for each card in m.cards
        card.frame.color = "0x24242CFF"
        if card.index = m.selected and not m.navFocus then card.frame.color = "0xFB7299FF"
    end for
    if m.items.Count() > 0 then m.status.text = m.items[m.selected].author
    m.footer.text = L("controls") + "   ·   " + L("page") + " " + textValue(m.page) + "   " + textValue(m.selected + 1) + "/" + textValue(m.items.Count())
end sub

function compactNumber(value as Dynamic) as String
    if value = invalid then return "—"
    number = Val(textValue(value))
    if number >= 1000000 then return textValue(Int(number / 100000) / 10) + "M"
    if number >= 1000 then return textValue(Int(number / 100) / 10) + "K"
    return textValue(number)
end function

function menuIcon(action as String) as String
    icons = {play: "play", episodes: "episodes", related: "dynamic", moreUp: "account", comments: "danmaku", like: "like", coin: "coin", favorite: "favorite", description: "description", language: "subtitles", keyboard: "search", searchTerm: "search", region: "regions", about: "account", logout: "logout", refresh: "refresh", previous: "back", next: "next", quality: "quality", playerQuality: "quality", playerEpisodes: "episodes", playerDanmaku: "danmaku", playerSubtitles: "subtitles", playerRelated: "dynamic", playerUp: "account", resumePlayer: "play", speed: "speed", stopPlayer: "back"}
    if icons.DoesExist(action) then return icons[action]
    return "settings"
end function

function thumbnail(url as String) as String
    if url = "" then return ""
    if Left(url, 7) = "http://" then url = "https://" + Mid(url, 8)
    if Instr(1, url, "@") > 0 then return url
    return url + "@320w_180h_1c.jpg"
end function

sub activateNavigation()
    if m.busy and m.screen = "login" then return
    m.page = 1
    m.offset = ""
    m.historyCursors = {"1": {max: "0", view_at: "0"}}
    m.dynamicOffsets = {"1": ""}
    m.navFocus = false
    key = m.navKeys[m.nav]
    if key = "regions"
        entries = []
        keys = ["anime", "music", "games", "knowledge", "life", "film"]
        ids = ["1", "3", "4", "36", "160", "181"]
        for i = 0 to 5
            entries.Push({label: L(keys[i]), id: "region", value: ids[i]})
        end for
        showMenu(L("regions"), entries, "feed")
    else if key = "search"
        showSearch()
    else if key = "account"
        showAccount()
    else if key = "settings"
        showSettings()
    else
        m.feed = key
        loadFeed()
    end if
    drawSidebar()
end sub

sub showMenu(title as String, entries as Object, returnTo = "feed" as String)
    if m.activeVideo <> invalid and returnTo = "player"
        openInlinePlayerPanel(title, entries)
        return
    end if
    m.screen = "menu"
    m.menuTitle = title
    m.menu = entries
    m.menuIndex = 0
    m.menuReturn = returnTo
    drawMenu()
end sub

sub drawMenu()
    clearBody()
    m.heading.text = m.menuTitle
    panel = m.activeVideo <> invalid
    originX = 280
    labelX = 347
    rowWidth = 920
    textWidth = 820
    if panel
        originX = 775
        labelX = 830
        rowWidth = 445
        textWidth = 377
        rect(m.body, 745, 0, 535, 720, "0x101014F2")
        label(m.body, m.menuTitle, 780, 62, 430, 55, 30)
        m.heading.visible = false
    end if
    first = Int(m.menuIndex / 8) * 8
    for slot = 0 to 7
        index = first + slot
        if index < m.menu.Count()
            y = 158 + slot * 57
            if index = m.menuIndex and not m.navFocus then rect(m.body, originX, y, rowWidth, 49, "0x302833FF")
            color = "0xF7F7FAFF"
            if index = m.menuIndex and not m.navFocus then color = "0xFB7299FF"
            iconName = menuIcon(m.menu[index].id)
            icon(m.body, iconName, originX + 14, y + 11, 26)
            label(m.body, m.menu[index].label, labelX, y + 6, textWidth, 40, 23, color)
        end if
    end for
    m.footer.text = L("controls")
end sub

sub loadDetail(item as Object)
    m.socialRevision = m.socialRevision + 1
    cancelHold()
    m.forceMp4 = false
    m.socialState = {like: false, coin: false, favorite: false}
    m.socialConfirmed = {like: false, coin: false, favorite: false}
    m.screen = "detail"
    m.savedSelection = m.selected
    request("detail", {bvid: item.bvid, summary: item})
end sub

sub showDetail()
    m.screen = "detail"
    drawSidebar()
    clearBody()
    m.heading.text = L("play")
    poster = m.body.CreateChild("Poster")
    poster.translation = [282, 158]
    poster.width = 320
    poster.height = 180
    poster.loadWidth = 320
    poster.loadHeight = 180
    poster.uri = "pkg:/images/placeholder.jpg"
    if m.detail.cover <> "" then poster.uri = thumbnail(m.detail.cover)
    title = label(m.body, m.detail.title, 630, 158, 570, 100, 28)
    title.wrap = true
    title.maxLines = 2
    label(m.body, m.detail.author, 632, 267, 564, 35, 21, "0xB7B7C4FF")
    label(m.body, m.detail.bvid, 632, 305, 564, 32, 18, "0xB7B7C4FF")
    m.detailActions = ["play", "episodes", "related", "moreUp", "description", "comments"]
    m.detailIndex = 0
    drawDetailActions()
end sub

sub drawDetailActions()
    if m.detailGroup <> invalid then m.body.RemoveChild(m.detailGroup)
    m.detailGroup = m.body.CreateChild("Group")
    drawSocialRow(m.detailGroup)
    first = 0
    if m.detailIndex >= 0 then first = Int(m.detailIndex / 4) * 4
    for slot = 0 to 3
        index = first + slot
        if index < m.detailActions.Count()
            y = 452 + slot * 43
            color = "0xF7F7FAFF"
            if index = m.detailIndex
                rect(m.detailGroup, 280, y, 920, 39, "0x302833FF")
                color = "0xFB7299FF"
            end if
            icon(m.detailGroup, menuIcon(m.detailActions[index]), 299, y + 7, 25)
            label(m.detailGroup, L(m.detailActions[index]), 341, y + 3, 825, 35, 22, color)
        end if
    end for
    m.footer.text = L("controls")
end sub

sub showSearch()
    entries = [{label: L("newSearch"), id: "keyboard"}]
    for each term in m.searchHistory
        entries.Push({label: term, id: "searchTerm", value: term})
    end for
    showMenu(L("searchTitle"), entries)
    request("hotSearch", {}, true)
end sub

sub openKeyboard(purpose = "search" as String)
    m.keyboardPurpose = purpose
    if m.prefs.keyboard = "custom"
        openCustomKeyboard()
        return
    end if
    dialog = CreateObject("roSGNode", "KeyboardDialog")
    dialog.title = "Bili Roku - Input"
    dialog.buttons = ["OK", "Cancel"]
    dialog.ObserveField("buttonSelected", "searchSubmitted")
    m.keyboard = dialog
    m.top.dialog = dialog
end sub

sub searchSubmitted(event as Object)
    if event.GetData() = 0
        term = m.keyboard.text.Trim()
        m.keyboard.close = true
        completeInput(term)
    else
        m.keyboard.close = true
    end if
end sub

function loggedIn() as Boolean
    return m.auth.DoesExist("SESSDATA") and textValue(m.auth.SESSDATA) <> ""
end function

sub showAccount()
    if not loggedIn()
        showLogin()
        return
    end if
    if m.profile.name = invalid
        request("profile", {})
        return
    end if
    showMenu(L("signedIn") + " · " + textValue(m.profile.name), [{label: L("privacy"), id: "noop"}, {label: L("logout"), id: "logout"}])
end sub

sub showLogin()
    m.screen = "login"
    clearBody()
    m.heading.text = L("account")
    m.loginGeneration = m.loginGeneration + 1
    m.qr = m.body.CreateChild("QRCode")
    m.qr.translation = [560, 190]
    m.qr.width = 300
    m.qr.height = 300
    m.qr.pixel = 5
    label(m.body, L("scan"), 310, 520, 850, 60, 28)
    label(m.body, L("privacy"), 310, 590, 850, 45, 20, "0xB7B7C4FF")
    m.footer.text = L("loginHelp") + "  ·  " + UCase(m.loginMethod)
    m.qrTimer.control = "stop"
    request("qr", {method: m.loginMethod, generation: m.loginGeneration})
end sub

sub pollLogin()
    if m.screen <> "login" or m.busy then return
    for each id in m.tasks
        if m.tasks[id].request.action = "poll" then return
    end for
    request("poll", {key: m.qrKey, method: m.loginMethod, generation: m.loginGeneration}, true)
end sub

sub showSettings()
    m.settingsMode = true
    entries = []
    langLabel = L("auto")
    if m.prefs.language = "zh" then langLabel = L("chinese")
    if m.prefs.language = "en" then langLabel = L("english")
    entries.Push({label: L("language") + " · " + langLabel, id: "language"})
    entries.Push({label: L("keyboard") + " · " + L(m.prefs.keyboard + "Keyboard"), id: "keyboardChoice"})
    qualityLabel = textValue(m.prefs.quality)
    if qualityLabel = "auto" then qualityLabel = L("auto")
    entries.Push({label: L("quality") + " · " + qualityLabel, id: "quality"})
    for each key in ["sync", "danmaku", "seekPreview", "nextEpisode", "nextRelated", "exitConfirm", "airjump", "clock", "miniProgress", "finishExit", "appExitConfirm"]
        value = L("no")
        if m.prefs[key] then value = L("yes")
        action = "toggle"
        if key = "danmaku" then action = "dmSettings"
        entries.Push({label: L(key) + " · " + value, id: action, value: key})
    end for
    entries.Push({label: L("about"), id: "about"})
    entries.Push({label: L("theme"), id: "theme"})
    entries.Push({label: L("density") + " · " + textValue(m.prefs.density), id: "density"})
    entries.Push({label: L("clearCache"), id: "clearCache"})
    showMenu(L("settings"), entries)
end sub

sub showText(title as String, text as String)
    m.screen = "text"
    m.textFull = text
    m.textOffset = 0
    m.textTitle = title
    drawText()
end sub

sub drawText()
    clearBody()
    m.heading.text = m.textTitle
    node = label(m.body, Mid(m.textFull, m.textOffset + 1, 700), 282, 160, 912, 465, 23)
    node.wrap = true
    node.maxLines = 13
    m.footer.text = L("controls")
end sub

sub chooseDetail()
    action = m.detailActions[m.detailIndex]
    if action = "play"
        startPlayback()
    else if action = "episodes"
        entries = []
        for i = 0 to m.pages.Count() - 1
            entries.Push({label: textValue(i + 1) + " · " + textValue(m.pages[i].part), id: "episode", value: i})
        end for
        showMenu(L("episodes"), entries, "detail")
    else if action = "related" or action = "moreUp"
        m.feed = "related"
        if action = "moreUp" then m.feed = "up"
        m.page = 1
        loadFeed()
    else if action = "comments"
        request("comments", {aid: m.detail.aid, page: 1})
    else if action = "description"
        showText(L("description"), m.description)
    else if not loggedIn()
        m.status.text = L("loginRequired")
    else if action = "favorite"
        request("favfolders", {})
    else
        confirmAction(action, L(action + "Question"))
    end if
end sub

sub confirmAction(action as String, title as String)
    m.pendingAction = action
    m.confirmTitle = title
    m.confirmChoice = 0
    m.confirmActive = true
    drawConfirmation()
end sub

sub finishConfirmation(approved as Boolean)
    if m.confirmLayer <> invalid then m.top.RemoveChild(m.confirmLayer)
    m.confirmLayer = invalid
    m.confirmActive = false
    if not approved then return
    action = m.pendingAction
    if action = "exitPlayer"
        stopPlayback()
    else if action = "exitApp"
        m.top.exitRequested = true
    else if action = "logout"
        m.loginGeneration = m.loginGeneration + 1
        m.qrTimer.control = "stop"
        m.pendingLogin = false
        m.auth = {}
        m.profile = {}
        m.wbi = invalid
        m.store.Delete("account")
        m.store.Flush()
        showAccount()
    else if action = "clearCache"
        m.history = []
        m.searchHistory = []
        saveStore("history", m.history)
        saveStore("searches", m.searchHistory)
        showSettings()
    else if action = "favorite"
        request("favorite", {aid: m.detail.aid, folder: m.favoriteFolder})
    else
        request(action, {bvid: m.detail.bvid})
    end if
end sub

sub chooseMenu()
    if m.menu.Count() = 0 then return
    entry = m.menu[m.menuIndex]
    id = entry.id
    if id = "region"
        m.rid = entry.value
        m.regionName = entry.label
        m.feed = "region"
        m.page = 1
        loadFeed()
    else if id = "keyboard"
        openKeyboard()
    else if id = "keyboardChoice"
        showMenu(L("keyboard"), [{label: L("customKeyboard"), id: "setKeyboard", value: "custom"}, {label: L("nativeKeyboard"), id: "setKeyboard", value: "native"}], "settings")
    else if id = "setKeyboard"
        m.prefs.keyboard = entry.value
        saveStore("preferences", m.prefs)
        showSettings()
    else if id = "dmSettings"
        showDanmakuSettings()
    else if Left(id, 3) = "dm:"
        chooseDanmakuSetting(entry)
    else if id = "searchTerm"
        m.keyword = entry.value
        m.feed = "search"
        m.page = 1
        loadFeed()
    else if id = "next" or id = "previous"
        if id = "next" then m.page = m.page + 1 else m.page = Max(1, m.page - 1)
        loadFeed()
    else if id = "refresh"
        loadFeed()
    else if id = "sort"
        showMenu(L("sort"), [{label: L("relevance"), id: "order", value: "totalrank"}, {label: L("news"), id: "order", value: "pubdate"}, {label: L("views"), id: "order", value: "click"}])
    else if id = "order"
        m.order = entry.value
        m.page = 1
        loadFeed()
    else if id = "episode"
        m.episodeIndex = entry.value
        m.forceStart = true
        startPlayback()
    else if id = "favoriteFolder"
        m.favoriteFolder = entry.value
        confirmAction("favorite", L("favoriteQuestion"))
    else if id = "logout"
        confirmAction("logout", L("logoutQuestion"))
    else if id = "loginMethod"
        m.loginMethod = entry.value
        showLogin()
    else if id = "clearCache"
        confirmAction("clearCache", L("clearQuestion"))
    else if id = "language"
        showMenu(L("language"), [{label: "简体中文", id: "setLanguage", value: "zh"}, {label: "English", id: "setLanguage", value: "en"}, {label: L("auto"), id: "setLanguage", value: "auto"}], "settings")
    else if id = "setLanguage"
        m.prefs.language = entry.value
        m.lang = entry.value
        if entry.value = "auto"
            m.lang = "en"
            if Left(CreateObject("roDeviceInfo").GetCurrentLocale(), 2) = "zh" then m.lang = "zh"
        end if
        saveStore("preferences", m.prefs)
        drawSidebar()
        showSettings()
    else if id = "toggle"
        m.prefs[entry.value] = not m.prefs[entry.value]
        saveStore("preferences", m.prefs)
        showSettings()
    else if id = "quality"
        entries = [{label: L("auto"), id: "setQuality", value: "auto", qn: 80}]
        for each q in [{label: "360p", qn: 16}, {label: "480p", qn: 32}, {label: "720p", qn: 64}, {label: "1080p", qn: 80}, {label: "4K", qn: 120}]
            if q.qn < 120 or canPlay4K()
                entries.Push({label: q.label + " · DASH", id: "setQuality", value: q.label, qn: q.qn})
            else
                entries.Push({label: q.label + " · " + L("unavailable"), id: "noop"})
            end if
        end for
        showMenu(L("quality"), entries, "settings")
    else if id = "setQuality"
        m.prefs.quality = entry.value
        m.prefs.qn = entry.qn
        saveStore("preferences", m.prefs)
        showSettings()
    else if id = "theme"
        entries = []
        for each theme in ["pink", "black", "gray", "bluegray"]
            entries.Push({label: L(theme), id: "setTheme", value: theme})
        end for
        showMenu(L("theme"), entries, "settings")
    else if id = "setTheme"
        m.prefs.theme = entry.value
        applyTheme()
        saveStore("preferences", m.prefs)
        showSettings()
    else if id = "density"
        showMenu(L("density"), [{label: "3", id: "dm:setNumeric", key: "density", value: 3}, {label: "6", id: "dm:setNumeric", key: "density", value: 6}], "settings")
    else if id = "about"
        chooseAbout()
    else if id = "resumePlayer"
        m.screen = "player"
        m.hud.visible = true
        m.hudSeconds = 5
        m.body.visible = false
        m.heading.visible = false
    else if id = "stopPlayer"
        stopPlayback()
    else if id = "speed"
        openPlayerSlider("speed")
    else if id = "playerSetSpeed"
        m.prefs.speed = entry.value
        applyNativePlaybackRate()
        m.prefs.speed = entry.value
        saveStore("preferences", m.prefs)
        returnToPlayer()
    else if id = "playerQuality"
        m.inPlayerQuality = true
        entries = [{label: L("auto"), id: "playerSetQuality", value: "auto", qn: 80}]
        if m.lastStream.qualityIds <> invalid
            for i = 0 to m.lastStream.qualityIds.Count() - 1
                qn = m.lastStream.qualityIds[i]
                if qn < 120 or canPlay4K()
                    item = {label: textValue(m.lastStream.qualities[i]), id: "playerSetQuality", value: textValue(qn), qn: qn}
                    if m.lastStream.supportFormats <> invalid
                        for each format in m.lastStream.supportFormats
                            if format.quality = qn and format.need_vip = true and m.profile.vip <> 1
                                item.label = item.label + " · " + L("vipOnly")
                                item.id = "noop"
                            end if
                        end for
                    end if
                    entries.Push(item)
                end if
            end for
        end if
        showMenu(L("quality"), entries, "player")
    else if id = "playerSetQuality"
        saveProgress()
        stopPlayback(false)
        m.prefs.quality = entry.value
        m.prefs.qn = entry.qn
        m.forceMp4 = false
        startPlayback()
    else if id = "playerDanmaku"
        showDanmakuSettings()
    else if id = "playerSubtitles"
        request("subtitleList", {bvid: m.detail.bvid, cid: m.activeCid})
    else if id = "subtitleOff"
        m.subtitleCues = []
        m.subtitleLabel.text = ""
        returnToPlayer()
    else if id = "subtitleTrack"
        request("subtitle", {url: entry.value}, true)
        returnToPlayer()
    else if id = "playerEpisodes"
        entries = []
        for i = 0 to m.pages.Count() - 1
            entries.Push({label: textValue(i + 1) + " · " + textValue(m.pages[i].part), id: "playerEpisode", value: i})
        end for
        showMenu(L("episodes"), entries, "player")
    else if id = "playerEpisode"
        stopPlayback(false)
        m.episodeIndex = entry.value
        m.forceStart = true
        startPlayback()
    else if id = "playerRelated" or id = "playerUp"
        stopPlayback(false)
        m.feed = "related"
        if id = "playerUp" then m.feed = "up"
        m.page = 1
        loadFeed()
    end if
end sub

function canPlay4K() as Boolean
    if m.device = invalid then return false
    if m.device.hevc4k = invalid then return false
    return m.device.hevc4k.result = true and Left(textValue(m.device.videoMode), 4) = "2160"
end function

sub applyTheme()
    colors = {pink: "0x101014FF", black: "0x040608FF", gray: "0x20262BFF", bluegray: "0x0C1722FF"}
    if colors.DoesExist(m.prefs.theme) then m.top.FindNode("ground").color = colors[m.prefs.theme]
end sub

sub chooseAbout()
    d = m.device
    if d = invalid then d = {}
    showText(L("about"), L("native") + Chr(10) + Chr(10) + L("device") + ": " + textValue(d.name) + " / " + textValue(d.model) + Chr(10) + L("videoMode") + ": " + textValue(d.videoMode) + Chr(10) + "4K H.264: " + FormatJson(d.h2644k) + Chr(10) + "4K HEVC: " + FormatJson(d.hevc4k) + Chr(10) + L("memory"))
end sub

function Max(a as Dynamic, b as Dynamic) as Dynamic
    if a > b then return a
    return b
end function

sub showFeedOptions()
    entries = [{label: L("next"), id: "next"}, {label: L("previous"), id: "previous"}, {label: L("refresh"), id: "refresh"}]
    if m.feed = "search"
        entries.Push({label: L("sort"), id: "sort"})
        entries.Push({label: L("newSearch"), id: "keyboard"})
    end if
    showMenu(L("page") + " " + textValue(m.page), entries)
end sub

sub startPlayback()
    cid = m.detail.cid
    if m.pages.Count() > m.episodeIndex then cid = textValue(m.pages[m.episodeIndex].cid)
    if textValue(cid) = "" then return
    m.activeCid = textValue(cid)
    request("play", {bvid: m.detail.bvid, cid: m.activeCid, qn: m.prefs.qn, quality: m.prefs.quality, allow4k: canPlay4K(), forceMp4: m.forceMp4})
end sub

sub launchPlayer(result as Object)
    showBuffering("loadingVideo")
    if result.format = "dash" and Left(textValue(result.url), 4) = "tmp:"
        m.pendingStream = result
        m.busy = true
        m.manifestTask = CreateObject("roSGNode", "ManifestTask")
        m.manifestTask.filename = result.url
        m.manifestTask.ObserveField("readyUrl", "manifestReady")
        m.manifestTask.ObserveField("failed", "manifestFailed")
        m.manifestTask.control = "run"
        return
    end if
    if result.url = invalid
        m.status.text = L("unavailable")
        return
    end if
    m.screen = "player"
    m.activeVideo = m.detail
    m.lastStream = result
    agent = CreateObject("roHttpAgent")
    agent.SetCertificatesFile("common:/certs/ca-bundle.crt")
    agent.InitClientCertificates()
    agent.AddHeader("Referer", "https://www.bilibili.com/")
    agent.AddHeader("User-Agent", result.headers.userAgent)
    m.video.SetHttpAgent(agent)
    content = CreateObject("roSGNode", "ContentNode")
    content.url = result.url
    content.streamFormat = result.format
    content.title = m.detail.title
    content.length = result.length
    if not m.forceStart
        for each item in m.history
            if item.bvid = m.detail.bvid and item.cid = m.activeCid
                if item.progress > 0 and item.progress < result.length - 10 then content.playStart = item.progress
            end if
        end for
    end if
    m.forceStart = false
    m.handlingPlayError = false
    m.video.content = content
    m.video.visible = true
    if m.video.HasField("playbackSpeed") then m.video.playbackSpeed = m.prefs.speed
    m.video.control = "play"
    resetOverlays()
    m.dmLayer.visible = m.prefs.danmaku
    if m.prefs.danmaku
        m.dmRequestedSegment = 1
        request("danmaku", {cid: m.activeCid, segment: 1}, true)
    end if
    if m.prefs.airjump then request("airjump", {bvid: m.detail.bvid}, true)
    if m.prefs.seekPreview then request("videoshot", {bvid: m.detail.bvid, cid: m.activeCid}, true)
    m.sidebar.visible = false
    m.body.visible = false
    m.heading.visible = false
    m.status.visible = false
    m.footer.visible = false
    m.hud.visible = true
    m.hudSeconds = 4
    m.heartbeatSeconds = 0
    m.speedIndex = 1
    m.top.FindNode("playerTitle").text = m.detail.title
    m.top.FindNode("playerAuthor").text = m.detail.author
    m.controlFocus = -1
    drawPlayerControls()
    updatePlayerHud()
end sub

sub manifestReady(event as Object)
    url = event.GetData()
    if url = "" then return
    if m.pendingStream = invalid then return
    m.busy = false
    result = m.pendingStream
    result.url = url
    launchPlayer(result)
end sub

sub manifestFailed()
    m.busy = false
    m.forceMp4 = true
    m.status.text = L("fallback")
    startPlayback()
end sub

sub videoStateChanged()
    state = m.video.state
    if state = "buffering" then showBuffering()
    if state = "playing" and not m.seekAwaiting and m.pendingSeek < 0 then hideBuffering()
    if state = "paused" or state = "playing" or state = "buffering"
        for each slot in m.dmSlots
            if state <> "playing" then slot.animation.control = "pause" else slot.animation.control = "resume"
        end for
        if m.activeVideo <> invalid then drawPlayerControls()
    end if
    if state = "error"
        if m.handlingPlayError or m.activeVideo = invalid then return
        m.handlingPlayError = true
        info = m.video.errorInfo
        print "[BILI-PLAYBACK] failure bvid="; m.detail.bvid; " format="; m.lastStream.format; " code="; m.video.errorCode
        if info <> invalid then print "[BILI-PLAYBACK] category="; textValue(info.category); " detail="; safePlaybackError(info.dbgmsg)
        if m.lastStream <> invalid and m.lastStream.format = "dash"
            m.lastDashFailure = true
            m.forceMp4 = true
            stopPlayback(false)
            m.status.text = L("fallback")
            startPlayback()
        else
            message = L("playError") + " · " + textValue(m.video.errorCode) + " " + textValue(m.video.errorMsg)
            stopPlayback(false)
            m.status.text = message
        end if
    else if state = "finished"
        stopPlayback(false)
        if m.prefs.finishExit
            showDetail()
        else if m.prefs.nextEpisode and m.episodeIndex + 1 < m.pages.Count()
            m.episodeIndex = m.episodeIndex + 1
            m.forceStart = true
            startPlayback()
        else if m.prefs.nextRelated
            m.waitingRelated = true
            m.feed = "related"
            loadFeed()
        end if
    end if
end sub

sub stopPlayback(restore = true as Boolean)
    hideBuffering()
    m.seekTimer.control = "stop"
    m.pendingSeek = -1
    m.seekAwaiting = false
    if m.playerSlider <> invalid then m.top.RemoveChild(m.playerSlider)
    m.playerSlider = invalid
    if m.playerPanel <> invalid then m.top.RemoveChild(m.playerPanel)
    m.playerPanel = invalid
    saveProgress()
    syncProgress()
    m.video.control = "stop"
    m.video.visible = false
    m.video.content = invalid
    if m.manifestTask <> invalid
        m.manifestTask.shutdown = true
        m.manifestTask = invalid
    end if
    m.activeVideo = invalid
    m.hud.visible = false
    m.top.FindNode("miniProgress").visible = false
    resetOverlays()
    m.dmLayer.visible = false
    m.sidebar.visible = true
    m.body.visible = true
    m.heading.visible = true
    m.status.visible = true
    m.footer.visible = true
    m.screen = "detail"
    if restore then showDetail()
end sub

sub saveProgress()
    if m.activeVideo = invalid then return
    item = {}
    for each key in m.activeVideo
        item[key] = m.activeVideo[key]
    end for
    item.cid = m.activeCid
    item.progress = Int(m.video.position)
    newHistory = [item]
    for each old in m.history
        if old.bvid <> item.bvid and newHistory.Count() < 60 then newHistory.Push(old)
    end for
    m.history = newHistory
    saveStore("history", m.history)
end sub

sub syncProgress()
    if not loggedIn() or not m.prefs.sync or m.activeVideo = invalid then return
    request("heartbeat", {bvid: m.activeVideo.bvid, cid: m.activeCid, position: Int(m.video.position)}, true)
end sub

sub positionChanged()
    updateSeekFeedback()
    if m.activeVideo <> invalid
        updatePlayerHud()
        updateOverlays()
        segment = Int(m.video.position / 360) + 1
        if m.prefs.danmaku and m.dmRequestedSegment <> segment
            m.dmRequestedSegment = segment
            request("danmaku", {cid: m.activeCid, segment: segment}, true)
        end if
    end if
end sub

function timeText(seconds as Dynamic) as String
    if seconds = invalid then return "0:00"
    minutes = Int(seconds / 60)
    second = Int(seconds) mod 60
    padding = ""
    if second < 10 then padding = "0"
    return textValue(minutes) + ":" + padding + textValue(second)
end function

sub updatePlayerHud()
    duration = m.video.duration
    position = m.video.position
    if duration > 0 then m.top.FindNode("progress").width = 1152 * position / duration
    if duration > 0 then m.top.FindNode("miniProgress").width = 1280 * position / duration
    m.top.FindNode("miniProgress").visible = m.prefs.miniProgress and not m.hud.visible
    if not m.hud.visible then return
    stamp = Int(position)
    if m.lastHudStamp = stamp then return
    m.lastHudStamp = stamp
    m.top.FindNode("playerInfo").text = timeText(position) + " / " + timeText(duration) + "    " + L("playerHelp")
    m.top.FindNode("playerClock").visible = m.prefs.clock
    if m.prefs.clock
        now = CreateObject("roDateTime")
        now.ToLocalTime()
        m.top.FindNode("playerClock").text = textValue(now.GetHours()) + ":" + Right("0" + textValue(now.GetMinutes()), 2)
    end if
end sub

sub tick()
    if m.suggestCountdown > 0
        m.suggestCountdown = m.suggestCountdown - 1
        if m.suggestCountdown = 0 and m.screen = "keyboard" and m.keyboardPurpose = "search" and m.keyboardText <> "" and m.pinyinBuffer = ""
            request("suggest", {keyword: m.keyboardText}, true)
        end if
    end if
    if m.activeVideo <> invalid
        if m.previewSeconds > 0
            m.previewSeconds = m.previewSeconds - 1
            if m.previewSeconds = 0 then m.previewLayer.visible = false
        end if
        m.heartbeatSeconds = m.heartbeatSeconds + 1
        if m.heartbeatSeconds mod 15 = 0 then saveProgress()
        if m.heartbeatSeconds mod 30 = 0 then syncProgress()
        if m.hudSeconds > 0
            m.hudSeconds = m.hudSeconds - 1
            if m.hudSeconds = 0
                m.hud.visible = false
                m.controlFocus = -1
            end if
        end if
    end if
end sub

function onKeyEvent(key as String, press as Boolean) as Boolean
    if m.confirmActive then return confirmationKey(key, press)
    if m.screen = "playerPanel" then return inlinePlayerPanelKey(key, press)
    if m.screen = "playerSlider" then return playerSliderKey(key, press)
    if m.screen = "keyboard" then return customKeyboardKey(key, press)
    if not press
        if key = "OK" and m.holdPressed
            shortPress = not m.holdTriggered
            cancelHold()
            if shortPress then socialShortPress()
            return true
        end if
        return false
    end if
    if m.holdPressed
        if key = "OK" then return true
        cancelHold()
    end if
    if m.screen = "detail" and m.detailIndex = -1 and key = "OK"
        if not m.busy
            m.holdPressed = true
            m.holdTriggered = false
            m.holdTime = CreateObject("roTimespan")
            m.holdTime.Mark()
            m.holdTimer.control = "start"
        end if
        return true
    end if
    if m.screen = "player"
        if not m.hud.visible then drawPlayerControls()
        m.hud.visible = true
        updatePlayerHud()
        m.hudSeconds = 4
        if key = "down"
            m.controlFocus = 0
            drawPlayerControls()
        else if m.controlFocus >= 0 and (key = "right" or key = "left")
            if key = "right" then m.controlFocus = (m.controlFocus + 1) mod m.controlActions.Count() else m.controlFocus = (m.controlFocus + m.controlActions.Count() - 1) mod m.controlActions.Count()
            drawPlayerControls()
        else if key = "OK" and m.controlFocus >= 0
            activatePlayerControl()
        else if key = "OK" or key = "play"
            if m.video.state = "paused" then m.video.control = "resume" else m.video.control = "pause"
        else if key = "right" or key = "fastforward"
            seekBy(10)
        else if key = "left" or key = "rewind"
            seekBy(-10)
        else if key = "up" or key = "options"
            if m.controlFocus >= 0 and key = "up"
                m.controlFocus = -1
                drawPlayerControls()
            else
                openPlayerMenu()
            end if
        else if key = "back"
            if m.hud.visible and m.controlFocus >= 0
                m.hud.visible = false
                m.hudSeconds = 0
                m.controlFocus = -1
                return true
            end if
            if m.prefs.exitConfirm then confirmAction("exitPlayer", L("exit")) else stopPlayback()
        end if
        return true
    end if
    if key = "back"
        if m.manifestTask <> invalid and m.activeVideo = invalid
            m.manifestTask.shutdown = true
            m.manifestTask = invalid
            m.pendingStream = invalid
            m.busy = false
        end if
        if m.activeVideo <> invalid
            returnToPlayer()
            return true
        end if
        m.qrTimer.control = "stop"
        if m.screen = "detail" or m.screen = "text"
            m.screen = "feed"
            drawFeed()
        else if m.screen = "menu"
            if m.menuReturn = "detail" then showDetail() else if m.menuReturn = "settings" then showSettings() else m.screen = "feed": drawFeed()
        else if m.screen = "login"
            m.screen = "feed"
            drawFeed()
        else if not m.navFocus
            m.navFocus = true
            drawSidebar()
            drawFeed()
        else
            if m.prefs.appExitConfirm then confirmAction("exitApp", L("appExit")) else m.top.exitRequested = true
        end if
        return true
    end if
    if m.navFocus
        if key = "up" then m.nav = (m.nav + m.navKeys.Count() - 1) mod m.navKeys.Count()
        if key = "down" then m.nav = (m.nav + 1) mod m.navKeys.Count()
        if key = "OK" then activateNavigation()
        if key = "right"
            m.navFocus = false
            if m.screen = "feed" then drawFeed()
            if m.screen = "menu" then drawMenu()
        end if
        drawSidebar()
        return true
    end if
    if m.busy then return true
    if m.screen = "feed"
        total = m.items.Count()
        oldWindow = Int(m.selected / 6)
        oldNavFocus = m.navFocus
        if key = "left"
            if m.selected mod 3 = 0 then m.navFocus = true else m.selected = m.selected - 1
        else if key = "right"
            if m.selected + 1 < total then m.selected = m.selected + 1
        else if key = "up"
            if m.selected >= 3 then m.selected = m.selected - 3 else m.navFocus = true
        else if key = "down"
            if m.selected + 3 < total then m.selected = m.selected + 3 else showFeedOptions(): return true
        else if key = "OK"
            if total > 0 then loadDetail(m.items[m.selected]) else loadFeed()
            return true
        else if key = "options"
            showFeedOptions()
            return true
        end if
        if m.navFocus <> oldNavFocus then drawSidebar()
        if Int(m.selected / 6) <> oldWindow then drawFeed() else updateFeedFocus()
    else if m.screen = "detail"
        if key = "down" then m.detailIndex = m.detailIndex + 1
        if key = "up" then m.detailIndex = m.detailIndex - 1
        if m.detailIndex >= m.detailActions.Count() then m.detailIndex = -1
        if m.detailIndex < -1 then m.detailIndex = m.detailActions.Count() - 1
        if m.detailIndex = -1
            if key = "left" then m.socialIndex = (m.socialIndex + 2) mod 3
            if key = "right" then m.socialIndex = (m.socialIndex + 1) mod 3
        end if
        if key = "OK" then chooseDetail(): return true
        drawDetailActions()
    else if m.screen = "menu"
        if key = "left" then m.navFocus = true: drawSidebar()
        if m.menu.Count() > 0
            if key = "down" then m.menuIndex = (m.menuIndex + 1) mod m.menu.Count()
            if key = "up" then m.menuIndex = (m.menuIndex + m.menu.Count() - 1) mod m.menu.Count()
            if key = "OK" then chooseMenu(): return true
        end if
        drawMenu()
    else if m.screen = "login"
        if key = "OK"
            if m.qrExpired then showLogin() else m.status.text = L("confirmOnPhone")
        end if
        if key = "options"
            m.qrTimer.control = "stop"
            showMenu(L("loginMethod"), [{label: L("tvLogin"), id: "loginMethod", value: "tv"}, {label: L("webLogin"), id: "loginMethod", value: "web"}])
        end if
        if key = "left" then m.navFocus = true: drawSidebar()
    else if m.screen = "text"
        if key = "down" then m.textOffset = MinValue(Max(0, Len(m.textFull) - 1), m.textOffset + 350)
        if key = "up" then m.textOffset = Max(0, m.textOffset - 350)
        drawText()
    end if
    return true
end function

function safePlaybackError(value as Dynamic) as String
    words = textValue(value).Split(" ")
    safe = []
    for each word in words
        if Instr(1, LCase(word), "http") > 0 then word = "<URL>"
        safe.Push(word)
    end for
    return Left(safe.Join(" "), 500)
end function
