sub createTextOverlays()
    m.dmLayer = m.top.CreateChild("Group")
    m.dmLayer.visible = false
    m.dmSlots = []
    m.dmScrollCount = 24
    m.dmTopSlot = 24
    m.dmBottomSlot = 25
    m.dmPending = []
    m.dmNextLane = 0
    for i = 0 to 25
        row = m.dmLayer.CreateChild("Group")
        row.id = "dmRow" + textValue(i)
        row.translation = [1280, 132 + i * 48]
        shadow = label(row, "", 2, 2, 1050, 45, 25, "0x000000FF")
        text = label(row, "", 0, 0, 1050, 45, 25)
        text.id = "dmText"
        animation = m.dmLayer.CreateChild("Animation")
        animation.duration = 8
        animation.easeFunction = "linear"
        interp = animation.CreateChild("Vector2DFieldInterpolator")
        interp.fieldToInterp = row.id + ".translation"
        interp.key = [0, 1]
        interp.keyValue = [[1280, 132 + i * 48], [-1050, 132 + i * 48]]
        m.dmSlots.Push({row: row, label: text, shadow: shadow, animation: animation, interp: interp, until: -1, width: 0, lane: -1, startX: 1280, started: 0, velocity: 0})
    end for
    m.subtitleLayer = m.top.CreateChild("Group")
    m.subtitleLayer.visible = false
    rect(m.subtitleLayer, 100, 457, 1080, 65, "0x000000CC")
    m.subtitleLabel = label(m.subtitleLayer, "", 118, 462, 1044, 60, 25)
    m.subtitleLabel.horizAlign = "center"
    m.subtitleLabel.wrap = true
    m.subtitleLabel.maxLines = 2
    m.dmSeen = {}
    m.previewData = invalid
    m.previewSeconds = 0
    m.previewLayer = m.top.CreateChild("Group")
    m.previewLayer.visible = false
    rect(m.previewLayer, 60, 401, 168, 124, "0x101014FF")
    clip = m.previewLayer.CreateChild("Group")
    clip.translation = [64, 405]
    clip.clippingRect = [0, 0, 160, 90]
    m.previewPoster = clip.CreateChild("Poster")
    m.previewTime = label(m.previewLayer, "", 68, 498, 152, 27, 18)
    applyDanmakuSettings()
end sub

sub resetOverlays()
    m.dmPending = []
    m.dmNextLane = 0
    m.dmEntries = []
    m.dmCursor = 0
    m.dmLastPosition = -1
    m.subtitleCues = []
    m.subtitleCursor = 0
    m.subtitleLabel.text = ""
    m.subtitleLayer.visible = false
    m.skipSegments = []
    m.skipSeen = {}
    m.previewData = invalid
    m.previewLayer.visible = false
    m.previewPoster.uri = ""
    m.previewSeconds = 0
    for each slot in m.dmSlots
        slot.animation.control = "stop"
        slot.label.text = ""
        slot.shadow.text = ""
        slot.until = -1
    end for
end sub

sub updateOverlays()
    position = m.video.position
    for each slot in m.dmSlots
        if slot.until >= 0 and slot.until < position
            slot.label.text = ""
            slot.shadow.text = ""
            slot.animation.control = "stop"
            slot.until = -1
            slot.lane = -1
        end if
    end for
    if Abs(position - m.dmLastPosition) > 3
        m.dmPending = []
        for each slot in m.dmSlots
            slot.animation.control = "stop"
            slot.label.text = ""
            slot.shadow.text = ""
            slot.until = -1
        end for
        low = 0
        high = m.dmEntries.Count()
        while low < high
            middle = Int((low + high) / 2)
            if m.dmEntries[middle].time < position then low = middle + 1 else high = middle
        end while
        m.dmCursor = low
    end if
    m.dmLastPosition = position
    if m.prefs.danmaku and m.video.state = "playing" then dispatchDanmaku(position)
    m.dmLayer.visible = m.prefs.danmaku
    if m.subtitleCues.Count() > 0
        if m.subtitleCursor >= m.subtitleCues.Count() then m.subtitleCursor = 0
        if m.subtitleCues[m.subtitleCursor].from > position then m.subtitleCursor = 0
        while m.subtitleCursor < m.subtitleCues.Count() - 1
            if m.subtitleCues[m.subtitleCursor].to >= position then exit while
            m.subtitleCursor = m.subtitleCursor + 1
        end while
        cue = m.subtitleCues[m.subtitleCursor]
        m.subtitleLayer.visible = cue.from <= position and cue.to >= position
        if m.subtitleLayer.visible then m.subtitleLabel.text = textValue(cue.content)
    end if
    if m.prefs.airjump
        for each entry in m.skipSegments
            if entry.segment <> invalid
                startAt = entry.segment[0]
                finishAt = entry.segment[1]
                key = textValue(startAt)
                if position >= startAt and position < finishAt and not m.skipSeen.DoesExist(key)
                    m.skipSeen[key] = true
                    m.video.seek = finishAt
                    exit for
                end if
            end if
        end for
    end if
end sub

sub drawPlayerControls()
    group = m.top.FindNode("playerControls")
    m.controlActions = ["pause", "rewind", "forward", "nextEpisode", "playerQuality", "playerEpisodes", "playerDanmaku", "dmSpeedSlider", "dmAreaSlider", "playerSubtitles", "speed"]
    icons = ["pause", "rewind", "forward", "next", "quality", "episodes", "danmaku", "speed", "regions", "subtitles", "speed"]
    labels = ["pause", "rewind", "forward", "nextEpisodeShort", "quality", "episodes", "danmaku", "dmSpeed", "dmArea", "subtitles", "speed"]
    if m.video.state = "paused" then icons[0] = "play": labels[0] = "playShort"
    cell = Int(1152 / m.controlActions.Count())
    if m.controlNodes = invalid
        group.RemoveChildrenIndex(group.GetChildCount(), 0)
        m.controlNodes = []
        for i = 0 to m.controlActions.Count() - 1
            x = 64 + i * cell
            surface = rect(group, x, 607, cell - 8, 87, "0x302833FF")
            image = icon(group, icons[i], x + Int((cell - 34) / 2), 615, 34)
            text = label(group, "", x + 1, 659, cell - 2, 30, 15)
            text.horizAlign = "center"
            m.controlNodes.Push({surface: surface, image: image, text: text})
        end for
    end if
    for i = 0 to m.controlActions.Count() - 1
        nodes = m.controlNodes[i]
        nodes.surface.visible = i = m.controlFocus
        variant = ""
        if i = m.controlFocus then variant = "-pink"
        uri = "pkg:/images/icons/" + icons[i] + variant + ".png"
        if nodes.image.uri <> uri then nodes.image.uri = uri
        title = L(labels[i])
        if i = 4 then title = qualityName(m.lastStream.quality)
        if m.controlActions[i] = "speed" then title = textValue(m.prefs.speed) + "×"
        if m.controlActions[i] = "dmSpeedSlider" then title = L("dmSpeedShort") + textValue(m.prefs.dmSpeedScale) + "×"
        if m.controlActions[i] = "dmAreaSlider" then title = L("dmAreaShort") + textValue(Int(m.prefs.dmArea * 100)) + "%"
        if nodes.text.text <> title then nodes.text.text = title
    end for
end sub

function qualityName(value as Dynamic) as String
    labels = {"6": "240p", "16": "360p", "32": "480p", "64": "720p", "74": "720p60", "80": "1080p", "112": "1080p+", "116": "1080p60", "120": "4K", "125": "HDR", "126": "Dolby Vision", "127": "8K"}
    key = textValue(value)
    if labels.DoesExist(key) then return labels[key]
    return L("auto")
end function

sub returnToPlayer()
    m.screen = "player"
    m.body.visible = false
    m.heading.visible = false
    m.sidebar.visible = false
    m.status.visible = false
    m.footer.visible = false
    m.hud.visible = true
    m.hudSeconds = 4
    m.controlFocus = -1
    drawPlayerControls()
end sub

sub openPlayerMenu()
    entries = [{label: L("resume"), id: "resumePlayer"}, {label: L("quality"), id: "playerQuality"}, {label: L("episodes"), id: "playerEpisodes"}, {label: L("danmaku"), id: "playerDanmaku"}, {label: L("subtitles"), id: "playerSubtitles"}, {label: L("speed") + " · " + textValue(m.prefs.speed), id: "speed"}, {label: L("related"), id: "playerRelated"}, {label: L("moreUp"), id: "playerUp"}, {label: L("stop"), id: "stopPlayer"}]
    showMenu(L("settings"), entries, "player")
end sub

sub activatePlayerControl()
    action = m.controlActions[m.controlFocus]
    if action = "pause"
        if m.video.state = "paused" then m.video.control = "resume" else m.video.control = "pause"
    else if action = "rewind"
        seekBy(-10)
    else if action = "forward"
        seekBy(10)
    else if action = "nextEpisode"
        if m.episodeIndex + 1 < m.pages.Count()
            stopPlayback(false)
            m.episodeIndex = m.episodeIndex + 1
            m.forceStart = true
            startPlayback()
        end if
    else if action = "dmSpeedSlider"
        openPlayerSlider("dmSpeedScale")
    else if action = "dmAreaSlider"
        openPlayerSlider("dmArea")
    else if action = "speed"
        openPlayerSlider("speed")
    else
        m.menu = [{id: action, label: ""}]
        m.menuIndex = 0
        chooseMenu()
        if m.screen = "menu" then m.body.visible = true
    end if
end sub

sub seekBy(delta as Integer)
    origin = m.video.position
    if m.pendingSeek >= 0 then origin = m.pendingSeek
    target = Max(0, origin + delta)
    if m.video.duration > 1 then target = MinValue(target, m.video.duration - 1)
    m.pendingSeek = target
    m.seekTarget = target
    m.seekAwaiting = true
    showBuffering("seeking")
    m.seekTimer.control = "stop"
    m.seekTimer.control = "start"
    showSeekPreview(target)
end sub

sub showSeekPreview(target as Float)
    if not m.prefs.seekPreview or m.previewData = invalid then return
    data = m.previewData
    if data.image = invalid then return
    if data.image.Count() = 0 then return
    columns = 10
    rows = 10
    if data.img_x_len <> invalid then columns = Max(1, data.img_x_len)
    if data.img_y_len <> invalid then rows = Max(1, data.img_y_len)
    count = columns * rows * data.image.Count()
    index = 0
    if data.timestamps.Count() > 1
        for i = 0 to data.timestamps.Count() - 1
            if data.timestamps[i] > target then exit for
            index = Max(0, i - 1)
        end for
    else if m.video.duration > 0
        index = Int(target / m.video.duration * (count - 1))
    end if
    index = MinValue(count - 1, Max(0, index))
    image = Int(index / (columns * rows))
    cell = index mod (columns * rows)
    url = data.image[image]
    if Left(url, 2) = "//" then url = "https:" + url
    if Left(url, 7) = "http://" then url = "https://" + Mid(url, 8)
    previewUri = url + "@800w_450h.jpg"
    if m.previewPoster.uri <> previewUri then m.previewPoster.uri = previewUri
    m.previewPoster.loadWidth = 800
    m.previewPoster.loadHeight = 450
    m.previewPoster.width = columns * 160
    m.previewPoster.height = rows * 90
    m.previewPoster.translation = [-(cell mod columns) * 160, -Int(cell / columns) * 90]
    m.previewTime.text = timeText(target)
    m.previewLayer.visible = true
    m.previewSeconds = 3
end sub
