sub createPlaybackFeedback()
    m.bufferLayer = m.top.CreateChild("Group")
    m.bufferLayer.visible = false
    rect(m.bufferLayer, 444, 279, 392, 136, "0x101014E8")
    m.bufferText = label(m.bufferLayer, "", 465, 345, 350, 51, 22)
    m.bufferText.horizAlign = "center"
    m.bufferAnimation = m.bufferLayer.CreateChild("Animation")
    m.bufferAnimation.duration = 1.2
    m.bufferAnimation.repeat = true
    for i = 0 to 3
        dot = rect(m.bufferLayer, 590 + i * 28, 307, 12, 12, "0xFB7299FF")
        dot.id = "bufferDot" + textValue(i)
        interp = m.bufferAnimation.CreateChild("FloatFieldInterpolator")
        interp.fieldToInterp = dot.id + ".opacity"
        interp.key = [0, 0.25, 0.5, 0.75, 1]
        values = []
        for phase = 0 to 4
            value = 0.2
            if phase mod 4 = i then value = 1.0
            values.Push(value)
        end for
        interp.keyValue = values
    end for
    m.seekTimer = m.top.FindNode("seekTimer")
    m.seekTimer.ObserveField("fire", "commitPendingSeek")
    m.rateTimer = m.top.FindNode("rateTimer")
    m.rateTimer.ObserveField("fire", "applyNativePlaybackRate")
    m.pendingSeek = -1
    m.seekAwaiting = false
end sub

sub showBuffering(kind = "buffering" as String)
    if m.bufferLayer = invalid then return
    if not m.bufferLayer.visible
        m.bufferStarted = CreateObject("roTimespan")
        m.bufferStarted.Mark()
        m.bufferAnimation.control = "start"
    end if
    m.bufferLayer.visible = true
    text = L(kind)
    info = m.video.bufferingStatus
    if info <> invalid and kind = "buffering"
        if info.percentage <> invalid then text = text + " " + textValue(info.percentage) + "%"
    end if
    if m.seekAwaiting then text = L("seeking") + " " + timeText(m.seekTarget)
    if m.bufferText.text <> text then m.bufferText.text = text
end sub

sub hideBuffering()
    if m.bufferLayer = invalid then return
    m.bufferLayer.visible = false
    m.bufferAnimation.control = "stop"
end sub

sub bufferingChanged()
    if m.activeVideo = invalid then return
    info = m.video.bufferingStatus
    if info <> invalid
        showBuffering()
        if info.prebufferDone = true and m.video.state = "paused"
            m.seekAwaiting = false
            hideBuffering()
        end if
    else if m.video.state = "playing" and not m.seekAwaiting and m.pendingSeek < 0
        hideBuffering()
    end if
end sub

sub commitPendingSeek()
    if m.activeVideo = invalid or m.pendingSeek < 0 then return
    m.seekTarget = m.pendingSeek
    m.pendingSeek = -1
    m.seekAwaiting = true
    showBuffering("seeking")
    m.video.seek = m.seekTarget
end sub

sub updateSeekFeedback()
    if not m.seekAwaiting then return
    if Abs(m.video.position - m.seekTarget) < 5
        m.seekAwaiting = false
        if m.video.state = "playing" or m.video.state = "paused" then hideBuffering()
    end if
end sub

sub applyNativePlaybackRate()
    if not m.video.HasField("playbackSpeed") then return
    m.video.playbackSpeed = m.prefs.speed
    ' Recent Roku firmware applies a new rate after a pause/resume transition.
    if m.video.state = "playing"
        m.video.control = "pause"
        m.video.control = "resume"
    end if
end sub
