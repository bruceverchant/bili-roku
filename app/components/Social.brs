sub drawSocialRow(parent as Object)
    actions = ["like", "coin", "favorite"]
    for i = 0 to 2
        action = actions[i]
        x = 282 + i * 172
        selected = m.detailIndex = -1 and m.socialIndex = i
        variant = ""
        surface = "0x24242CFF"
        if selected then surface = "0x302833FF"
        if m.socialState[action] then variant = "-pink"
        rect(parent, x, 358, 158, 62, surface)
        icon(parent, action, x + 15, 373, 31, variant)
        title = L(action)
        if action = "coin" then title = L("coinShort")
        if action = "favorite" then title = L("favoriteShort")
        if m.socialState[action] then title = L(action + "Done")
        textColor = "0xF7F7FAFF"
        if m.socialState[action] then textColor = "0xFB7299FF"
        label(parent, title, x + 57, 374, 94, 37, 20, textColor)
    end for
    hint = label(parent, L("holdTriple"), 818, 358, 380, 71, 18, "0xB7B7C4FF")
    hint.wrap = true
    hint.maxLines = 2
    rect(parent, 282, 430, 502, 3, "0x34343FFF")
    m.holdProgress = rect(parent, 282, 430, 0, 3, "0xFB7299FF")
end sub

sub cancelHold()
    m.holdTimer.control = "stop"
    m.holdPressed = false
    if m.holdProgress <> invalid then m.holdProgress.width = 0
end sub

sub holdTick()
    if not m.holdPressed then return
    if m.screen <> "detail" or m.detailIndex <> -1
        cancelHold()
        return
    end if
    elapsed = m.holdTime.TotalMilliseconds()
    if m.holdProgress <> invalid then m.holdProgress.width = 502 * MinValue(1, elapsed / 1200)
    if elapsed >= 1200 and not m.holdTriggered
        m.holdTriggered = true
        m.holdTimer.control = "stop"
        if not loggedIn()
            m.status.text = L("loginRequired")
            return
        end if
        request("triple", {bvid: m.detail.bvid})
    end if
end sub

sub socialShortPress()
    if m.screen <> "detail" or m.detailIndex <> -1 then return
    if not loggedIn()
        m.status.text = L("loginRequired")
        return
    end if
    if m.busy then return
    action = ["like", "coin", "favorite"][m.socialIndex]
    if action = "like"
        request("like", {bvid: m.detail.bvid, unlike: m.socialState.like})
    else if action = "coin"
        confirmAction("coin", L("coinQuestion"))
    else
        request("favfolders", {})
    end if
end sub

function MinValue(a as Dynamic, b as Dynamic) as Dynamic
    if a < b then return a
    return b
end function
