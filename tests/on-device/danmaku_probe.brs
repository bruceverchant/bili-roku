sub settingsRegressionProbe()
    m.probeRunning = true
    m.probePhase = 0
    m.probeTicks = 0
    m.probeOriginalPrefs = {}
    for each key in m.prefs
        m.probeOriginalPrefs[key] = m.prefs[key]
    end for
    m.prefs.speed = 1
    m.probeSynthetic = true
    m.autoStart = true
    m.forceStart = true
    loadDetail({bvid: "__TARGET_BVID__", title: "弹幕连续排布回归", cover: "", author: "", mid: ""})
end sub

sub probeDmAssert(name as String, passed as Boolean)
    if passed
        print "[PLAYER-PROBE] PASS "; name
    else
        print "[PLAYER-PROBE] FAIL "; name
        m.probeRunning = false
    end if
end sub

sub playerRegressionTick()
    if not m.probeRunning then return
    m.probeTicks = m.probeTicks + 1
    if m.probePhase = 0 and m.video.state = "playing" and m.video.position > 8
        m.prefs.danmaku = true
        m.prefs.dmAllowScroll = true
        m.prefs.dmDeduplicate = false
        m.prefs.dmBlocked = []
        m.prefs.dmBlockColored = false
        m.prefs.dmArea = 0.75
        m.prefs.density = 6
        m.prefs.dmSpeed = 5
        m.prefs.dmSpeedScale = 1
        m.hud.visible = false
        m.dmEntries = []
        applyDanmakuSettings()
        position = m.video.position
        m.dmLastPosition = position
        displayDanmaku({text: "短弹幕", mode: 1, color: 65280, time: position}, position)
        displayDanmaku({text: "这是一条明显更长的弹幕，用来验证真实文字宽度和移动速度", mode: 1, color: 16740864, time: position}, position)
        m.probeMotionClock = CreateObject("roTimespan")
        m.probeMotionClock.Mark()
        print "[PLAYER-PROBE] phase danmakuwidths"
        m.probePhase = 1
        m.probeTicks = 0
    else if m.probePhase = 1 and m.probeTicks >= 2
        if m.dmScrollCount <> invalid
            probeDmAssert("bundled-font-metrics-loaded", m.dmFontMetrics <> invalid)
            probeDmAssert("explicit-linear-motion", m.dmSlots[0].animation.easeFunction = "linear")
            actual = 1280 - m.dmSlots[0].row.translation[0]
            expected = m.dmSlots[0].velocity * m.probeMotionClock.TotalMilliseconds() / 1000
            print "[PLAYER-PROBE] motion actual="; actual; " expected="; expected
            probeDmAssert("measured-constant-speed", Abs(actual - expected) < Max(20, expected * 0.1))
            probeDmAssert("different-length-different-width", m.dmSlots[1].width > m.dmSlots[0].width * 4)
            probeDmAssert("different-length-different-pixel-speed", m.dmSlots[1].velocity > m.dmSlots[0].velocity)
            probeDmAssert("endpoint-matches-real-width", m.dmSlots[0].interp.keyValue[1][0] = -m.dmSlots[0].width)
        end if
        applyDanmakuSettings()
        position = m.video.position
        m.dmLastPosition = position
        for i = 0 to 5
            displayDanmaku({text: "连续流动弹幕 " + textValue(i), mode: 1, color: 16777215, time: position}, position)
        end for
        m.probeFirstWave = position
        m.probePhase = 2
        m.probeTicks = 0
    else if m.probePhase = 2 and m.video.position - m.probeFirstWave >= 3
        position = m.video.position
        for i = 6 to 11
            displayDanmaku({text: "连续流动弹幕 " + textValue(i), mode: 1, color: 16740864, time: position}, position)
        end for
        count = 0
        scroll = 6
        if m.dmScrollCount <> invalid then scroll = m.dmScrollCount
        for i = 0 to scroll - 1
            if m.dmSlots[i].until > position then count = count + 1
        end for
        print "[PLAYER-PROBE] concurrent scrolling count="; count
        probeDmAssert("second-batch-before-first-exits", count >= 12)
        print "[PLAYER-PROBE] phase danmakucontinuous"
        m.probePhase = 3
        m.probeTicks = 0
    else if m.probePhase = 3 and m.probeTicks >= 3
        position = m.video.position
        safe = true
        for i = 0 to m.dmScrollCount - 1
            a = m.dmSlots[i]
            if a.until > position
                for j = i + 1 to m.dmScrollCount - 1
                    b = m.dmSlots[j]
                    if b.until > position and a.lane = b.lane
                        ax = danmakuX(a, position)
                        bx = danmakuX(b, position)
                        if ax < bx
                            if ax + a.width > bx
                                safe = false
                                print "[PLAYER-PROBE] overlap lane="; a.lane; " ax="; ax; " aw="; a.width; " av="; a.velocity; " bx="; bx; " bw="; b.width; " bv="; b.velocity
                            end if
                        else
                            if bx + b.width > ax
                                safe = false
                                print "[PLAYER-PROBE] overlap lane="; a.lane; " ax="; ax; " aw="; a.width; " av="; a.velocity; " bx="; bx; " bw="; b.width; " bv="; b.velocity
                            end if
                        end if
                    end if
                end for
            end if
        end for
        probeDmAssert("same-lane-no-overlap", safe)
        applyDanmakuSettings()
        m.dmLastPosition = position
        m.dmEntries = []
        for i = 0 to 59
            text = "短 " + textValue(i)
            if i mod 3 = 1 then text = "中等长度弹幕 " + textValue(i)
            if i mod 3 = 2 then text = "这是一条更长的弹幕，用来检查同轨间距 " + textValue(i)
            m.dmEntries.Push({text: text, mode: 1, color: 16777215, time: position + i * 0.25})
        end for
        m.dmCursor = 0
        m.probePhase = 4
        m.probeTicks = 0
    else if m.probePhase = 4 and m.probeTicks >= 8
        count = 0
        for i = 0 to m.dmScrollCount - 1
            if m.dmSlots[i].until > m.video.position then count = count + 1
        end for
        print "[PLAYER-PROBE] continuous timed feed count="; count; " nativeRate="; m.video.playbackSpeed; " prefsRate="; m.prefs.speed
        probeDmAssert("continuous-timed-feed-density", count >= 12)
        safe = true
        for i = 0 to m.dmScrollCount - 1
            a = m.dmSlots[i]
            if a.until > m.video.position and danmakuX(a, m.video.position) + a.width > 0
                for j = i + 1 to m.dmScrollCount - 1
                    b = m.dmSlots[j]
                    if b.until > m.video.position and a.lane = b.lane and danmakuX(b, m.video.position) + b.width > 0
                        ax = danmakuX(a, m.video.position)
                        bx = danmakuX(b, m.video.position)
                        if ax < bx
                            if ax + a.width > bx
                                safe = false
                                print "[PLAYER-PROBE] overlap lane="; a.lane; " ax="; ax; " aw="; a.width; " av="; a.velocity; " bx="; bx; " bw="; b.width; " bv="; b.velocity
                            end if
                        else
                            if bx + b.width > ax
                                safe = false
                                print "[PLAYER-PROBE] overlap lane="; a.lane; " ax="; ax; " aw="; a.width; " av="; a.velocity; " bx="; bx; " bw="; b.width; " bv="; b.velocity
                            end if
                        end if
                    end if
                end for
            end if
        end for
        probeDmAssert("mixed-length-feed-no-overlap", safe)
        print "[PLAYER-PROBE] phase danmakuflow"
        m.probePhase = 5
        m.probeTicks = 0
    else if m.probePhase = 5 and m.probeTicks >= 2
        m.prefs = m.probeOriginalPrefs
        applyDanmakuSettings()
        stopPlayback()
        m.probeRunning = false
        print "[PLAYER-PROBE] COMPLETE"
    end if
end sub
