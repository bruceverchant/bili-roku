sub showDanmakuSettings()
    state = L("no")
    if m.prefs.danmaku then state = L("yes")
    entries = [{label: L("danmaku") + " · " + state, id: "dm:toggle", value: "danmaku"}, {label: L("dmArea") + " · " + textValue(Int(m.prefs.dmArea * 100)) + "%", id: "dm:area"}, {label: L("dmSpeed") + " · " + textValue(m.prefs.dmSpeedScale) + "×", id: "dm:speed"}]
    for each pref in [{key: "dmAllowScroll", label: "dmScroll"}, {key: "dmAllowTop", label: "dmTop"}, {key: "dmAllowBottom", label: "dmBottom"}, {key: "dmColored", label: "dmColored"}, {key: "dmBlockColored", label: "dmBlockColored"}, {key: "dmDeduplicate", label: "dmDeduplicate"}]
        state = L("no")
        if m.prefs[pref.key] then state = L("yes")
        entries.Push({label: L(pref.label) + " · " + state, id: "dm:toggle", value: pref.key})
    end for
    for each pref in [{key: "dmOpacity", label: "dmOpacity"}, {key: "dmFontSize", label: "dmFontSize"}]
        state = textValue(m.prefs[pref.key])
        if pref.key = "dmOpacity" or pref.key = "dmArea" then state = textValue(Int(m.prefs[pref.key] * 100)) + "%"
        entries.Push({label: L(pref.label) + " · " + state, id: "dm:cycle", value: pref.key})
    end for
    entries.Push({label: L("density") + " · " + textValue(m.prefs.density), id: "dm:density"})
    entries.Push({label: L("dmBlocked") + " · " + textValue(m.prefs.dmBlocked.Count()), id: "dm:blocked"})
    entries.Push({label: L("dmClearBlocked"), id: "dm:clear"})
    returnTo = "settings"
    if m.activeVideo <> invalid then returnTo = "player"
    showMenu(L("dmSettings"), entries, returnTo)
    if m.activeVideo = invalid then m.body.visible = true
end sub

sub chooseDanmakuSetting(entry as Object)
    if entry.id = "dm:speed"
        if m.activeVideo <> invalid
            openPlayerSlider("dmSpeedScale")
        else
            entries = []
            for each rate in [0.5, 0.75, 1, 1.25, 1.5, 2]
                entries.Push({label: textValue(rate) + "×", id: "dm:setSpeed", value: rate})
            end for
            showMenu(L("dmSpeed"), entries, "settings")
        end if
        return
    else if entry.id = "dm:setSpeed"
        m.prefs.dmSpeedScale = entry.value
    else if entry.id = "dm:area"
        if m.activeVideo <> invalid
            openPlayerSlider("dmArea")
            return
        end if
        entries = []
        for each percent in [25, 50, 75, 100]
            entries.Push({label: textValue(percent) + "%", id: "dm:setArea", value: percent / 100})
        end for
        target = "settings"
        if m.activeVideo <> invalid then target = "player"
        showMenu(L("dmArea"), entries, target)
        return
    else if entry.id = "dm:setArea"
        m.prefs.dmArea = entry.value
    else if entry.id = "dm:blocked"
        openKeyboard("blockWords")
        return
    else if entry.id = "dm:toggle"
        m.prefs[entry.value] = not m.prefs[entry.value]
    else if entry.id = "dm:clear"
        m.prefs.dmBlocked = []
    else if entry.id = "dm:setNumeric"
        m.prefs[entry.key] = entry.value
    else if entry.id = "dm:density" or entry.id = "dm:cycle"
        key = entry.value
        if entry.id = "dm:density" then key = "density"
        if m.activeVideo <> invalid
            openPlayerSlider(key)
        else
            choices = {dmOpacity: [0.25, 0.5, 0.75, 0.8, 1], dmFontSize: [20, 24, 28, 32, 36], density: [3, 6]}
            entries = []
            for each value in choices[key]
                title = textValue(value)
                if key = "dmOpacity" then title = textValue(Int(value * 100)) + "%"
                entries.Push({label: title, id: "dm:setNumeric", key: key, value: value})
            end for
            titleKey = key
            if key = "density" then titleKey = "density"
            showMenu(L(titleKey), entries, "settings")
        end if
        return
    end if
    saveStore("preferences", m.prefs)
    applyDanmakuSettings()
    if m.activeVideo <> invalid and m.prefs.danmaku and m.dmEntries.Count() = 0
        segment = Int(m.video.position / 360) + 1
        m.dmRequestedSegment = segment
        request("danmaku", {cid: m.activeCid, segment: segment}, true)
    end if
    showDanmakuSettings()
end sub

sub applyDanmakuSettings()
    m.dmLayer.opacity = m.prefs.dmOpacity
    m.dmLayer.visible = m.prefs.danmaku and m.activeVideo <> invalid
    m.dmPending = []
    m.dmNextLane = 0
    m.dmSeen = {}
    m.dmLastPosition = -1
    for each slot in m.dmSlots
        slot.label.font = font(m.prefs.dmFontSize)
        slot.shadow.font = font(m.prefs.dmFontSize)
        slot.label.height = m.prefs.dmFontSize * 1.7
        slot.shadow.height = m.prefs.dmFontSize * 1.7
        slot.label.text = ""
        slot.shadow.text = ""
        slot.animation.control = "stop"
        slot.until = -1
    end for
end sub

function danmakuBlocked(entry as Object, position as Float) as Boolean
    if m.prefs.dmBlockColored and entry.color <> 16777215 then return true
    if entry.mode = 1 and not m.prefs.dmAllowScroll then return true
    if entry.mode = 5 and not m.prefs.dmAllowTop then return true
    if entry.mode = 4 and not m.prefs.dmAllowBottom then return true
    text = LCase(entry.text)
    for each word in m.prefs.dmBlocked
        if word <> "" and Instr(1, text, LCase(word)) > 0 then return true
    end for
    if m.prefs.dmDeduplicate and m.dmSeen.DoesExist(text)
        if position - m.dmSeen[text] < 15 then return true
    end if
    return false
end function
