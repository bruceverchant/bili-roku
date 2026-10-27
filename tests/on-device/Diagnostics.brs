' On-device integration tests. Enabled only by a development diagnostics.json.
' Account writes are suppressed in request() whenever this file is present.
sub testResult(name as String, passed as Boolean)
    m.testResults.Push({name: name, passed: passed})
    print "[BILI-TEST] "; name; " "; passed
end sub

sub nextTestPhase(phase as Integer)
    m.testPhase = phase
    m.testTicks = 0
    print "[BILI-TEST] phase "; phase
end sub

sub diagnosticTick()
    m.testTicks = m.testTicks + 1
    if m.testTicks > 45
        testResult("phase-" + textValue(m.testPhase) + "-timeout", false)
        m.testPhase = -1
        return
    end if
    if m.testPhase = 0
        m.lang = "zh"
        drawSidebar()
        drawFeed()
        testResult("popular-real-videos", m.items.Count() > 0)
        nextTestPhase(1)
    else if m.testPhase = 1 and m.testTicks >= 5
        m.keyword = "Roku"
        m.feed = "search"
        m.page = 1
        loadFeed()
        nextTestPhase(2)
    else if m.testPhase = 2 and not m.busy and m.testTicks >= 5
        testResult("search-real-videos", m.items.Count() > 0 and m.lastForegroundAction = "search" and m.lastForegroundSuccess)
        if m.items.Count() > 0
            m.testItem = m.items[0]
            loadDetail(m.testItem)
            nextTestPhase(3)
        else
            nextTestPhase(20)
        end if
    else if m.testPhase = 3 and not m.busy and m.screen = "detail"
        testResult("detail-parts", m.pages.Count() > 0)
        m.detailIndex = -1
        m.socialIndex = 0
        drawDetailActions()
        m.testAuthOriginal = m.auth
        m.auth = {SESSDATA: "test-only-not-sent", bili_jct: "test-only-not-sent"}
        onKeyEvent("OK", true)
        nextTestPhase(4)
    else if m.testPhase = 4 and m.testTicks >= 3
        onKeyEvent("OK", false)
        testResult("long-press-triple-exactly-once", m.lastTestAction = "triple" and m.testWriteCount = 1)
        testResult("long-press-no-short-action", m.testWriteCount = 1)
        m.auth = m.testAuthOriginal
        m.status.text = "TEST: hold OK → triple; no account write sent"
        nextTestPhase(5)
    else if m.testPhase = 5 and m.testTicks >= 6
        m.prefs.quality = "auto"
        m.prefs.qn = 80
        m.prefs.danmaku = true
        startPlayback()
        nextTestPhase(6)
    else if m.testPhase = 6 and m.video.state = "playing" and m.video.position > 5
        testResult("native-mp4-playing", true)
        onKeyEvent("OK", true)
        nextTestPhase(7)
    else if m.testPhase = 7 and m.testTicks >= 2
        testResult("native-pause", m.video.state = "paused")
        onKeyEvent("OK", true)
        m.testSeekStart = m.video.position
        onKeyEvent("right", true)
        nextTestPhase(8)
    else if m.testPhase = 8 and m.testTicks >= 6
        testResult("native-seek-forward", m.video.position >= m.testSeekStart + 5)
        testResult("danmaku-loaded", m.dmEntries.Count() > 0)
        openPlayerMenu()
        nextTestPhase(9)
    else if m.testPhase = 9 and m.testTicks >= 5
        testResult("native-player-panel", m.screen = "playerPanel" and m.activeVideo <> invalid)
        stopPlayback()
        m.lang = "en"
        drawSidebar()
        showSettings()
        nextTestPhase(10)
    else if m.testPhase = 10 and m.testTicks >= 5
        testResult("english-ui", m.heading.text = "Settings")
        m.lang = "zh"
        drawSidebar()
        showSettings()
        nextTestPhase(11)
    else if m.testPhase = 11 and m.testTicks >= 5
        testResult("chinese-ui", m.heading.text = "设置")
        m.prefs = m.testPreferences
        print "[BILI-TEST] REPORT "; FormatJson(m.testResults)
        m.testPhase = -1
        showAccount()
    else if m.testPhase = 20
        m.testPhase = -1
        print "[BILI-TEST] REPORT "; FormatJson(m.testResults)
    else if m.testPhase = 30
        request("profile", {})
        nextTestPhase(31)
    else if m.testPhase = 31 and not m.busy
        testResult("authenticated-profile", m.lastForegroundAction = "profile" and m.lastForegroundSuccess)
        m.feed = "history"
        m.page = 1
        loadFeed()
        nextTestPhase(32)
    else if m.testPhase = 32 and not m.busy
        testResult("authenticated-history", m.lastForegroundAction = "history" and m.lastForegroundSuccess)
        m.feed = "dynamic"
        loadFeed()
        nextTestPhase(33)
    else if m.testPhase = 33 and not m.busy
        testResult("authenticated-following", m.lastForegroundAction = "dynamic" and m.lastForegroundSuccess)
        m.feed = "recommend"
        loadFeed()
        nextTestPhase(34)
    else if m.testPhase = 34 and not m.busy
        testResult("authenticated-recommend", m.lastForegroundAction = "recommend" and m.lastForegroundSuccess)
        m.prefs.quality = "720p"
        m.prefs.qn = 64
        m.prefs.danmaku = true
        m.autoStart = true
        m.forceStart = true
        loadDetail({bvid: "BV19wnQ6sExk", aid: "117502839360536", cid: "43053026889", title: "【2026全球总决赛】10月26日 IG vs HLE", cover: "", author: "哔哩哔哩英雄联盟赛事", mid: ""})
        m.lastDashFailure = false
        nextTestPhase(35)
    else if m.testPhase = 35 and m.video.state = "playing" and m.video.position > 8
        testResult("direct-local-dash-manifest", m.lastStream.format = "dash")
        testResult("segmented-danmaku-loaded", m.dmEntries.Count() > 0)
        print "[BILI-TEST] dm entry count "; m.dmEntries.Count()
        nextTestPhase(36)
    else if m.testPhase = 36 and m.testTicks >= 8
        stopPlayback()
        m.prefs = m.testPreferences
        m.lang = "zh"
        drawSidebar()
        m.detailIndex = -1
        drawDetailActions()
        m.status.text = L("signedIn")
        print "[BILI-TEST] AUTH REPORT "; FormatJson(m.testResults)
        m.testPhase = -1
    else if m.testPhase = 40 and m.video.state = "playing" and m.video.position > 6
        testResult("loopback-dash-playing", m.lastStream.format = "dash")
        testResult("real-danmaku-segment", m.dmEntries.Count() > 0)
        for each slot in m.dmSlots
            slot.animation.control = "stop"
            slot.label.text = ""
            slot.shadow.text = ""
            slot.until = -1
        end for
        position = m.video.position
        m.dmEntries = [{time: position + 1, mode: 5, color: 65280, text: "顶部固定弹幕 · 中文字体测试"}, {time: position + 1, mode: 4, color: 16740864, text: "底部固定弹幕 · 中文字体测试"}, {time: position + 1, mode: 1, color: 16478873, text: "彩色滚动弹幕 · 中文字体测试"}]
        m.dmCursor = 0
        m.dmLastPosition = position
        nextTestPhase(41)
    else if m.testPhase = 41 and m.testTicks >= 3
        testResult("top-fixed-color", m.dmSlots[m.dmTopSlot].label.text <> "" and m.dmSlots[m.dmTopSlot].label.color <> -1)
        testResult("bottom-fixed-color", m.dmSlots[m.dmBottomSlot].label.text <> "" and m.dmSlots[m.dmBottomSlot].label.color <> -1)
        m.prefs.dmAllowTop = false
        testResult("top-filter", danmakuBlocked({text: "sample", mode: 5}, m.video.position))
        m.prefs.dmAllowTop = true
        m.prefs.dmBlocked = ["屏蔽词"]
        testResult("keyword-filter", danmakuBlocked({text: "这是屏蔽词测试", mode: 1}, m.video.position))
        m.prefs.dmBlocked = []
        m.prefs.dmBlockColored = true
        testResult("colored-filter", danmakuBlocked({text: "color", mode: 1, color: 65280}, m.video.position))
        m.prefs.dmBlockColored = false
        m.prefs.dmDeduplicate = true
        m.dmSeen["repeat"] = m.video.position
        testResult("duplicate-filter", danmakuBlocked({text: "repeat", mode: 1, color: 16777215}, m.video.position))
        m.prefs.dmDeduplicate = false
        if m.diagnostics.mode = "dmproof"
            showDanmakuSettings()
            nextTestPhase(47)
            return
        end if
        showSeekPreview(m.video.position)
        testResult("seek-preview-ready", m.previewData <> invalid and m.previewLayer.visible)
        nextTestPhase(49)
    else if m.testPhase = 49 and m.testTicks >= 5
        nextTestPhase(42)
    else if m.testPhase = 42 and m.testTicks >= 3
        m.keyboardPurpose = "search"
        m.prefs.keyboard = "custom"
        openCustomKeyboard()
        m.keyboardChinese = true
        m.keyboardIndex = 13
        customKeyboardKey("OK", true)
        m.keyboardIndex = 8
        customKeyboardKey("OK", true)
        testResult("pinyin-ni-candidate", m.keyboardCandidates[0] = "你")
        commitCandidate()
        drawKeyboard()
        testResult("pinyin-commit", m.keyboardText = "你")
        testResult("utf8-backspace", removeLastCharacter("中文A") = "中文" and removeLastCharacter("中文") = "中")
        nextTestPhase(43)
    else if m.testPhase = 43 and m.testTicks >= 8
        closeCustomKeyboard()
        confirmAction("noop", "中文确认窗口 · 自绘字体测试")
        nextTestPhase(44)
    else if m.testPhase = 44 and m.testTicks >= 8
        testResult("custom-confirmation", m.confirmActive and m.confirmLayer <> invalid)
        confirmationKey("back", true)
        testResult("custom-confirmation-cancel", not m.confirmActive)
        m.prefs.keyboard = "native"
        openKeyboard("search")
        nextTestPhase(45)
    else if m.testPhase = 45 and m.testTicks >= 8
        testResult("native-keyboard-available", m.keyboard <> invalid)
        m.keyboard.close = true
        m.prefs.keyboard = "custom"
        m.lang = "en"
        m.keyboardPurpose = "search"
        openCustomKeyboard()
        m.keyboardChinese = false
        m.keyboardText = "Roku"
        drawKeyboard()
        nextTestPhase(46)
    else if m.testPhase = 46 and m.testTicks >= 8
        closeCustomKeyboard()
        m.lang = "zh"
        showDanmakuSettings()
        nextTestPhase(47)
    else if m.testPhase = 47 and m.testTicks >= 8
        m.lang = "en"
        stopPlayback()
        m.detailIndex = -1
        drawDetailActions()
        nextTestPhase(48)
    else if m.testPhase = 48 and m.testTicks >= 8
        m.prefs = m.testPreferences
        applyDanmakuSettings()
        m.lang = "zh"
        drawSidebar()
        showDetail()
        m.detailIndex = -1
        drawDetailActions()
        print "[BILI-TEST] VISUAL REPORT "; FormatJson(m.testResults)
        m.testPhase = -1
    end if
end sub
