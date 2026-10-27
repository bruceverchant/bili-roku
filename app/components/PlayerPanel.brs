' Lightweight player-local popovers, separate from application Settings.
sub openInlinePlayerPanel(title as String, entries as Object)
    m.playerPanelTitle = title
    m.playerPanelEntries = entries
    m.playerPanelIndex = 0
    m.screen = "playerPanel"
    m.body.visible = false
    m.hud.visible = false
    m.hudSeconds = 0
    drawInlinePlayerPanel()
end sub

sub drawInlinePlayerPanel()
    if m.playerPanel <> invalid then m.top.RemoveChild(m.playerPanel)
    m.playerPanel = m.top.CreateChild("Group")
    rows = MinValue(7, m.playerPanelEntries.Count())
    height = 143 + rows * 61
    y = Int((720 - height) / 2)
    rect(m.playerPanel, 742, y, 490, height, "0x16161FF5")
    label(m.playerPanel, m.playerPanelTitle, 768, y + 18, 435, 48, 27)
    first = Int(m.playerPanelIndex / 7) * 7
    for slot = 0 to rows - 1
        index = first + slot
        if index < m.playerPanelEntries.Count()
            top = y + 77 + slot * 61
            color = "0xF7F7FAFF"
            if index = m.playerPanelIndex
                rect(m.playerPanel, 757, top, 460, 54, "0x49303FFF")
                color = "0xFB7299FF"
            end if
            node = label(m.playerPanel, m.playerPanelEntries[index].label, 776, top + 9, 420, 43, 22, color)
        end if
    end for
    hint = textValue(m.playerPanelIndex + 1) + "/" + textValue(m.playerPanelEntries.Count()) + "    " + L("panelHelp")
    label(m.playerPanel, hint, 769, y + height - 47, 437, 32, 17, "0xB7B7C4FF")
end sub

sub closeInlinePlayerPanel()
    if m.playerPanel <> invalid then m.top.RemoveChild(m.playerPanel)
    m.playerPanel = invalid
    returnToPlayer()
end sub

function inlinePlayerPanelKey(key as String, press as Boolean) as Boolean
    if not press then return true
    if key = "back" or key = "left" or key = "options"
        closeInlinePlayerPanel()
    else if m.playerPanelEntries.Count() > 0
        if key = "down" then m.playerPanelIndex = (m.playerPanelIndex + 1) mod m.playerPanelEntries.Count()
        if key = "up" then m.playerPanelIndex = (m.playerPanelIndex + m.playerPanelEntries.Count() - 1) mod m.playerPanelEntries.Count()
        if key = "OK" or key = "right"
            entry = m.playerPanelEntries[m.playerPanelIndex]
            closeInlinePlayerPanel()
            m.menu = [entry]
            m.menuIndex = 0
            chooseMenu()
            return true
        end if
        drawInlinePlayerPanel()
    end if
    return true
end function
