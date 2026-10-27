sub settingsRegressionProbe()
    m.probeRunning = true
    m.probePhase = 0
    m.probeTicks = 0
    m.probeOriginalPrefs = {}
    for each key in m.prefs
        m.probeOriginalPrefs[key] = m.prefs[key]
    end for
    m.probeSynthetic = true
    m.prefs.speed = 1
    m.autoStart = true
    m.forceStart = true
    loadDetail({bvid: "__TARGET_BVID__", title: "弹幕独立图层回归", cover: "", author: "", mid: ""})
end sub

sub playerRegressionTick()
    if not m.probeRunning then return
    m.probeTicks = m.probeTicks + 1
    if m.probePhase = 0 and m.video.state = "playing" and m.video.position > 3
        m.prefs.danmaku = true
        m.prefs.dmAllowScroll = true
        m.prefs.dmAllowTop = true
        m.prefs.dmAllowBottom = true
        m.prefs.dmDeduplicate = false
        m.prefs.dmBlockColored = false
        m.prefs.dmBlocked = []
        m.prefs.dmSpeedScale = 1
        m.hud.visible = false
        applyDanmakuSettings()
        position = m.video.position
        m.dmLastPosition = position
        m.dmEntries = []
        displayDanmaku({text: "顶部固定弹幕", mode: 5, color: 65280, time: position}, position)
        displayDanmaku({text: "底部固定弹幕", mode: 4, color: 16740864, time: position}, position)
        if not danmakuLaneAvailable(0, 300, position, 8)
            print "[PLAYER-PROBE] FAIL fixed layers blocked scrolling lane"
            m.probeRunning = false
            return
        end if
        displayDanmaku({text: "滚动层与固定层独立", mode: 1, color: 16777215, time: position}, position)
        if m.dmSlots[0].row.translation[1] <> m.dmSlots[m.dmTopSlot].row.translation[1]
            print "[PLAYER-PROBE] FAIL top row reserved from scrolling"
            m.probeRunning = false
            return
        end if
        print "[PLAYER-PROBE] PASS top and bottom do not block scrolling"
        print "[PLAYER-PROBE] PASS top fixed and scroll share vertical row"
        m.probePhase = 1
        m.probeTicks = 0
    else if m.probePhase = 1 and m.probeTicks >= 3
        print "[PLAYER-PROBE] phase independentlayers"
        m.probePhase = 2
        m.probeTicks = 0
    else if m.probePhase = 2 and m.probeTicks >= 2
        m.prefs = m.probeOriginalPrefs
        applyDanmakuSettings()
        stopPlayback()
        m.probeRunning = false
        print "[PLAYER-PROBE] COMPLETE"
    end if
end sub
