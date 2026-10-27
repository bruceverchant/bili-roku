' Targeted native playback regression. Signed URLs and account cookies are never logged.
sub settingsRegressionProbe()
    m.probeRunning = true
    m.probeTicks = 0
    m.autoStart = true
    m.forceStart = true
    loadDetail({bvid: "__TARGET_BVID__", title: "播放故障回归", cover: "", author: "", mid: ""})
end sub

function playbackSafeMessage(value as Dynamic) as String
    words = textValue(value).Split(" ")
    safe = []
    for each word in words
        if Instr(1, LCase(word), "http") > 0 then word = "<URL>"
        safe.Push(word)
    end for
    return safe.Join(" ")
end function

sub playbackErrorProbe()
    if m.video.state <> "error" then return
    info = m.video.errorInfo
    print "[PLAYBACK-PROBE] error format="; m.lastStream.format; " code="; m.video.errorCode
    if info <> invalid
        print "[PLAYBACK-PROBE] category="; textValue(info.category); " source="; textValue(info.source); " errcode="; textValue(info.errcode)
        print "[PLAYBACK-PROBE] detail="; playbackSafeMessage(info.dbgmsg)
    end if
    terminal = m.lastStream.format = "mp4"
    if info <> invalid and m.lastStream.alternateUrls <> invalid
        if info.category = "http" and m.lastStream.alternateUrls.Count() > 0 then terminal = false
    end if
    if terminal or "__REQUIRE_FORMAT__" = "dash"
        print "[PLAYER-PROBE] FAIL native HTTP playback"
        m.probeRunning = false
    end if
end sub

sub playerRegressionTick()
    if not m.probeRunning then return
    m.probeTicks = m.probeTicks + 1
    if m.video.state = "playing" and m.video.position > 8
        if "__REQUIRE_FORMAT__" <> "any" and m.lastStream.format <> "__REQUIRE_FORMAT__"
            print "[PLAYER-PROBE] FAIL required format not used"
            m.probeRunning = false
            return
        end if
        print "[PLAYER-PROBE] PASS native playback advancing position="; m.video.position; " format="; m.lastStream.format
        m.probeRunning = false
        print "[PLAYER-PROBE] COMPLETE"
    else if m.probeTicks >= 50
        print "[PLAYER-PROBE] FAIL playback did not advance"
        m.probeRunning = false
    end if
end sub
