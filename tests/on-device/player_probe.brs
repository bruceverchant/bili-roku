sub settingsRegressionProbe()
    m.probeRunning = true
    m.probePhase = 0
    m.probeTicks = 0
    m.probeArea = m.prefs.dmArea
    m.probeSpeed = m.prefs.speed
    m.probeDmSpeed = m.prefs.dmSpeedScale
    m.probeLang = m.lang
    m.lang = "zh"
    m.autoStart = true
    m.forceStart = true
    loadDetail({bvid: "BV1hcno6hEcW", cid: "43067768990", title: "播放器回归测试", cover: "", author: "", mid: ""})
end sub

sub probeAssert(name as String, passed as Boolean)
    if passed
        print "[PLAYER-PROBE] PASS "; name
    else
        print "[PLAYER-PROBE] FAIL "; name
        m.probeRunning = false
    end if
end sub

sub probeSeekIssued()
    m.probeSeekCount = m.probeSeekCount + 1
end sub

sub playerRegressionTick()
    if not m.probeRunning then return
    m.probeTicks = m.probeTicks + 1
    if m.probePhase = 0 and m.video.state = "playing" and m.video.position > 8
        probeAssert("idle-bars-and-loading-hidden", not m.hud.visible and not m.bufferLayer.visible)
        m.controlFocus = 4
        activatePlayerControl()
        probeAssert("quality-local-panel", m.screen = "playerPanel" and not m.body.visible)
        print "[PLAYER-PROBE] phase quality"
        m.probePhase = 1
        m.probeTicks = 0
    else if m.probePhase = 1 and m.probeTicks >= 2
        inlinePlayerPanelKey("back", true)
        m.controlFocus = m.controlActions.Count() - 1
        activatePlayerControl()
        probeAssert("speed-direct-slider", m.screen = "playerSlider" and m.sliderKind = "speed")
        probeAssert("native-rate-field", m.video.HasField("playbackSpeed"))
        m.sliderIndex = m.sliderValues.Count() - 1
        applyPlayerSliderValue()
        print "[PLAYER-PROBE] phase speed"
        m.probePhase = 2
        m.probeTicks = 0
    else if m.probePhase = 2 and m.probeTicks >= 2
        m.probeRateStart = m.video.position
        m.probeRateClock = CreateObject("roTimespan")
        m.probeRateClock.Mark()
        m.probePhase = 3
        m.probeTicks = 0
    else if m.probePhase = 3 and m.probeTicks >= 4
        elapsed = m.probeRateClock.TotalMilliseconds() / 1000
        advanced = m.video.position - m.probeRateStart
        print "[PLAYER-PROBE] rate-measure wall="; elapsed; " video="; advanced
        probeAssert("2x-actually-advances-faster", advanced / elapsed > 1.5)
        playerSliderKey("back", true)
        m.prefs.speed = 1
        applyNativePlaybackRate()
        m.controlFocus = 7
        activatePlayerControl()
        probeAssert("danmaku-speed-direct-slider", m.screen = "playerSlider" and m.sliderKind = "dmSpeedScale")
        m.sliderIndex = 2
        playerSliderKey("down", true)
        probeAssert("danmaku-arrow-applies-without-OK", m.prefs.dmSpeedScale = 0.75)
        print "[PLAYER-PROBE] phase dmspeed"
        m.probePhase = 4
        m.probeTicks = 0
    else if m.probePhase = 4 and m.probeTicks >= 2
        playerSliderKey("back", true)
        m.controlFocus = 8
        activatePlayerControl()
        probeAssert("coverage-direct-slider", m.screen = "playerSlider" and m.sliderKind = "dmArea")
        m.sliderIndex = 1
        playerSliderKey("up", true)
        probeAssert("coverage-75-live-applied", m.prefs.dmArea = 0.75)
        print "[PLAYER-PROBE] phase coverage"
        m.probePhase = 5
        m.probeTicks = 0
    else if m.probePhase = 5 and m.probeTicks >= 2
        playerSliderKey("OK", true)
        m.video.ObserveField("seek", "probeSeekIssued")
        m.probeSeekCount = 0
        m.probeSeekStart = m.video.position
        for i = 1 to 8
            seekBy(10)
        end for
        probeAssert("seek-loading-immediate", m.bufferLayer.visible)
        probeAssert("seek-burst-accumulated", Abs(m.pendingSeek - (m.probeSeekStart + 80)) < 1)
        print "[PLAYER-PROBE] phase seeking"
        m.probePhase = 6
        m.probeTicks = 0
    else if m.probePhase = 6 and m.probeTicks >= 3 and m.video.state = "playing" and not m.seekAwaiting
        probeAssert("seek-burst-one-native-request", m.probeSeekCount = 1)
        probeAssert("seek-recovered-and-loading-hidden", not m.bufferLayer.visible and m.video.position > m.probeSeekStart + 75)
        m.video.UnobserveField("seek")
        m.prefs.dmArea = m.probeArea
        m.prefs.dmSpeedScale = m.probeDmSpeed
        m.prefs.speed = m.probeSpeed
        saveStore("preferences", m.prefs)
        applyNativePlaybackRate()
        m.lang = m.probeLang
        stopPlayback()
        m.probeRunning = false
        print "[PLAYER-PROBE] COMPLETE"
    end if
end sub
