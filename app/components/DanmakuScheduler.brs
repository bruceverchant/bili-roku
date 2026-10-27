' Width-aware lane scheduler; native animations handle every rendered frame.
function measureDanmakuText(text as String) as Integer
    size = Int(m.prefs.dmFontSize)
    if m.dmFontMetrics = invalid then m.dmFontMetrics = ParseJson(ReadAsciiFile("pkg:/fontmetrics.json"))
    if m.dmMeasureCache = invalid or m.dmMeasureSize <> size
        m.dmMeasureSize = size
        m.dmMeasureCache = {}
    end if
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(text)
    key = bytes.ToHexString()
    if m.dmMeasureCache.DoesExist(key) then return m.dmMeasureCache[key]
    advance = 0
    at = 0
    while at < bytes.Count()
        code = bytes[at]
        count = 1
        if code >= 240 and at + 3 < bytes.Count()
            code = ((code and 7) << 18) or ((bytes[at + 1] and 63) << 12) or ((bytes[at + 2] and 63) << 6) or (bytes[at + 3] and 63)
            count = 4
        else if code >= 224 and at + 2 < bytes.Count()
            code = ((code and 15) << 12) or ((bytes[at + 1] and 63) << 6) or (bytes[at + 2] and 63)
            count = 3
        else if code >= 192 and at + 1 < bytes.Count()
            code = ((code and 31) << 6) or (bytes[at + 1] and 63)
            count = 2
        end if
        glyph = m.dmFontMetrics.advances[textValue(code)]
        if glyph = invalid then glyph = m.dmFontMetrics.defaultAdvance
        if code = 8205 or code = 65038 or code = 65039 then glyph = 0
        advance = advance + glyph
        at = at + count
    end while
    width = MinValue(3000, Max(size, Int(advance * size / m.dmFontMetrics.unitsPerEm) + 6))
    if m.dmMeasureCache.Count() >= 512 then m.dmMeasureCache = {}
    m.dmMeasureCache[key] = width
    return width
end function

function danmakuX(slot as Object, position as Float) as Float
    ' Read the actual animated coordinate: native video notifications may lag a frame.
    return slot.row.translation[0]
end function

function danmakuLaneAvailable(lane as Integer, width as Integer, position as Float, moveTime as Float) as Boolean
    velocity = (1280 + width) / moveTime
    gap = m.prefs.dmFontSize
    for i = 0 to m.dmScrollCount - 1
        previous = m.dmSlots[i]
        if previous.until > position and previous.lane = lane
            right = danmakuX(previous, position) + previous.width
            if right > 0
                distance = 1280 - right
                if distance < gap then return false
                if velocity > previous.velocity
                    catchAt = (distance - gap) / (velocity - previous.velocity)
                    previousExit = right / previous.velocity
                    if catchAt < previousExit then return false
                end if
            end if
        end if
    end for
    return true
end function

function displayDanmaku(entry as Object, position as Float) as Boolean
    if danmakuBlocked(entry, position) then return true
    lineHeight = Int(m.prefs.dmFontSize * 1.67)
    origin = 20
    if m.hud.visible then origin = 125
    lanes = Max(1, MinValue(m.prefs.density, Int(Max(1, 720 * m.prefs.dmArea - origin) / lineHeight)))
    lane = -1
    index = -1
    text = entry.text.Replace(Chr(10), " ").Replace(Chr(13), " ")
    width = measureDanmakuText(text)
    moveTime = 8 / m.prefs.dmSpeedScale
    if entry.mode = 1
        for offset = 0 to lanes - 1
            candidate = (m.dmNextLane + offset) mod lanes
            if danmakuLaneAvailable(candidate, width, position, moveTime)
                lane = candidate
                exit for
            end if
        end for
        if lane < 0 then return false
        for i = 0 to m.dmScrollCount - 1
            if m.dmSlots[i].until <= position then index = i: exit for
        end for
        if index < 0 then return false
        m.dmNextLane = (lane + 1) mod lanes
    else
        index = m.dmTopSlot
        if entry.mode = 4 then index = m.dmBottomSlot
        if m.dmSlots[index].until > position then return false
    end if
    slot = m.dmSlots[index]
    color = -1
    if m.prefs.dmColored then color = (entry.color << 8) or 255
    slot.label.color = color
    slot.label.text = text
    slot.shadow.text = text
    slot.width = width
    slot.lane = lane
    slot.started = position
    slot.startX = 1280
    if entry.mode = 1
        slot.animation.control = "stop"
        slot.label.horizAlign = "left"
        slot.shadow.horizAlign = "left"
        slot.label.width = width
        slot.shadow.width = width
        ' Fixed top/bottom layers do not reserve scrolling rows.
        y = origin + lane * lineHeight
        slot.velocity = (1280 + width) / moveTime
        slot.animation.duration = moveTime / m.prefs.speed
        slot.interp.keyValue = [[1280, y], [-width, y]]
        slot.row.translation = [1280, y]
        slot.until = position + moveTime
        slot.animation.control = "start"
    else
        slot.animation.control = "stop"
        slot.label.horizAlign = "center"
        slot.shadow.horizAlign = "center"
        slot.label.width = 1152
        slot.shadow.width = 1152
        y = origin
        if entry.mode = 4
            y = 660 - m.prefs.dmFontSize
            if m.hud.visible then y = 505 - m.prefs.dmFontSize
            if m.subtitleLayer.visible then y = 445 - m.prefs.dmFontSize
        end if
        slot.row.translation = [64, y]
        slot.velocity = 0
        slot.until = position + 5
    end if
    m.dmSeen[LCase(entry.text)] = position
    if m.dmSeen.Count() > 500 then m.dmSeen = {}
    return true
end function

sub dispatchDanmaku(position as Float)
    pending = []
    for each entry in m.dmPending
        if entry.time >= position - 2
            if not displayDanmaku(entry, position) then pending.Push(entry)
        end if
    end for
    while m.dmCursor < m.dmEntries.Count()
        entry = m.dmEntries[m.dmCursor]
        if entry.time > position + 0.1 then exit while
        m.dmCursor = m.dmCursor + 1
        if entry.time >= position - 1
            if not displayDanmaku(entry, position)
                if pending.Count() < 48 then pending.Push(entry)
            end if
        end if
    end while
    m.dmPending = pending
end sub
