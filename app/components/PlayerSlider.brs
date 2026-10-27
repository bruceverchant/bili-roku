' Remote-first adjustments: Left/Right previews immediately; OK/Back closes.
sub openPlayerSlider(kind as String)
    if m.playerPanel <> invalid then m.top.RemoveChild(m.playerPanel)
    m.playerPanel = invalid
    m.sliderKind = kind
    values = {dmSpeedScale: [0.5, 0.75, 1, 1.25, 1.5, 2], speed: [0.5, 0.75, 1, 1.25, 1.5, 2], dmArea: [0.25, 0.5, 0.75, 1], dmOpacity: [0.25, 0.5, 0.75, 0.8, 1], dmFontSize: [20, 24, 28, 32, 36], density: [3, 6]}
    titles = {dmSpeedScale: "dmSpeed", speed: "speed", dmArea: "dmArea", dmOpacity: "dmOpacity", dmFontSize: "dmFontSize", density: "density"}
    m.sliderValues = values[kind]
    m.sliderTitle = L(titles[kind])
    m.sliderIndex = 0
    best = 1000
    for i = 0 to m.sliderValues.Count() - 1
        distance = Abs(m.sliderValues[i] - m.prefs[kind])
        if distance < best then best = distance: m.sliderIndex = i
    end for
    m.screen = "playerSlider"
    m.body.visible = false
    m.hud.visible = false
    m.hudSeconds = 0
    drawPlayerSlider()
end sub

sub drawPlayerSlider()
    if m.playerSlider <> invalid then m.top.RemoveChild(m.playerSlider)
    m.playerSlider = m.top.CreateChild("Group")
    rect(m.playerSlider, 628, 423, 586, 221, "0x16161FF5")
    label(m.playerSlider, m.sliderTitle, 655, 443, 370, 44, 26)
    value = textValue(m.sliderValues[m.sliderIndex]) + "×"
    if m.sliderKind = "dmFontSize" or m.sliderKind = "density" then value = textValue(m.sliderValues[m.sliderIndex])
    if m.sliderKind = "dmArea" or m.sliderKind = "dmOpacity" then value = textValue(Int(m.sliderValues[m.sliderIndex] * 100)) + "%"
    label(m.playerSlider, value, 1062, 443, 130, 44, 26, "0xFB7299FF")
    rect(m.playerSlider, 663, 517, 506, 5, "0x45454FFF")
    fill = 506 * m.sliderIndex / (m.sliderValues.Count() - 1)
    rect(m.playerSlider, 663, 517, fill, 5, "0xFB7299FF")
    for i = 0 to m.sliderValues.Count() - 1
        x = 663 + 506 * i / (m.sliderValues.Count() - 1)
        color = "0x777783FF"
        if i = m.sliderIndex then color = "0xFB7299FF"
        rect(m.playerSlider, x - 5, 511, 10, 17, color)
    end for
    label(m.playerSlider, L("sliderHelp"), 655, 568, 530, 39, 20, "0xB7B7C4FF")
end sub

sub applyPlayerSliderValue()
    m.prefs[m.sliderKind] = m.sliderValues[m.sliderIndex]
    if m.sliderKind = "speed"
        m.rateTimer.control = "stop"
        m.rateTimer.control = "start"
    end if
    if m.sliderKind = "dmSpeedScale" or m.sliderKind = "speed" then retimeScrollingDanmaku()
    if m.sliderKind = "dmFontSize" then applyDanmakuSettings()
    drawPlayerSlider()
end sub

function playerSliderKey(key as String, press as Boolean) as Boolean
    if not press then return true
    if key = "left" or key = "right" or key = "up" or key = "down"
        if key = "left" or key = "down" then m.sliderIndex = Max(0, m.sliderIndex - 1)
        if key = "right" or key = "up" then m.sliderIndex = MinValue(m.sliderValues.Count() - 1, m.sliderIndex + 1)
        applyPlayerSliderValue()
    else if key = "OK" or key = "back" or key = "options"
        saveStore("preferences", m.prefs)
        if m.playerSlider <> invalid then m.top.RemoveChild(m.playerSlider)
        m.playerSlider = invalid
        returnToPlayer()
    end if
    return true
end function

sub retimeScrollingDanmaku()
    if m.activeVideo = invalid then return
    position = m.video.position
    for i = 0 to m.dmScrollCount - 1
        slot = m.dmSlots[i]
        if slot.until > position
            current = [danmakuX(slot, position), slot.row.translation[1]]
            slot.velocity = (1280 + slot.width) * m.prefs.dmSpeedScale / 8
            remaining = Max(0, current[0] + slot.width) / slot.velocity
            slot.animation.control = "stop"
            slot.animation.duration = Max(0.1, remaining / m.prefs.speed)
            slot.interp.keyValue = [current, [-slot.width, current[1]]]
            slot.until = position + remaining
            slot.started = position
            slot.startX = current[0]
            slot.animation.control = "start"
            if m.video.state <> "playing" then slot.animation.control = "pause"
        end if
    end for
end sub
