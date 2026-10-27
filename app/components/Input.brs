sub drawConfirmation()
    if m.confirmLayer <> invalid then m.top.RemoveChild(m.confirmLayer)
    m.confirmLayer = m.top.CreateChild("Group")
    rect(m.confirmLayer, 0, 0, 1280, 720, "0x000000BB")
    rect(m.confirmLayer, 290, 210, 700, 300, "0x202028FF")
    title = label(m.confirmLayer, m.confirmTitle, 330, 248, 620, 120, 28)
    title.wrap = true
    title.maxLines = 3
    for i = 0 to 1
        color = "0x34343FFF"
        if i = m.confirmChoice then color = "0x70465BFF"
        rect(m.confirmLayer, 330 + i * 320, 410, 300, 62, color)
        text = L("cancel")
        if i = 1 then text = L("confirm")
        node = label(m.confirmLayer, text, 340 + i * 320, 422, 280, 42, 25)
        node.horizAlign = "center"
    end for
end sub

function confirmationKey(key as String, press as Boolean) as Boolean
    if not press then return true
    if key = "left" or key = "right"
        m.confirmChoice = 1 - m.confirmChoice
        drawConfirmation()
    else if key = "back"
        finishConfirmation(false)
    else if key = "OK"
        finishConfirmation(m.confirmChoice = 1)
    end if
    return true
end function

sub completeInput(term as String)
    term = term.Trim()
    if m.keyboardPurpose = "blockWords"
        words = []
        normalized = term.Replace("，", " ").Replace(",", " ").Replace(";", " ").Replace("；", " ")
        for each word in normalized.Split(" ")
            if word <> "" and words.Count() < 40 then words.Push(word)
        end for
        m.prefs.dmBlocked = words
        saveStore("preferences", m.prefs)
        showDanmakuSettings()
        return
    end if
    if term = "" then return
    newHistory = [term]
    for each old in m.searchHistory
        if old <> term and newHistory.Count() < 12 then newHistory.Push(old)
    end for
    m.searchHistory = newHistory
    saveStore("searches", newHistory)
    if Left(term, 2) = "BV"
        loadDetail({bvid: term})
    else
        m.keyword = term
        m.feed = "search"
        m.page = 1
        loadFeed()
    end if
end sub

sub openCustomKeyboard()
    m.keyboardPreviousScreen = m.screen
    m.screen = "keyboard"
    m.keyboardText = ""
    if m.keyboardPurpose = "blockWords" then m.keyboardText = m.prefs.dmBlocked.Join(" ")
    m.pinyinBuffer = ""
    m.keyboardChinese = m.lang = "zh"
    m.keyboardUpper = false
    m.keyboardIndex = 0
    m.keyboardCandidateIndex = 0
    m.keyboardActionIndex = 0
    m.keyboardCandidates = []
    m.keyboardCandidateMode = "pinyin"
    if m.pinyinMap = invalid then m.pinyinMap = ParseJson(ReadAsciiFile("pkg:/pinyin.json"))
    drawKeyboard()
end sub

sub refreshCandidates()
    m.keyboardCandidates = []
    m.keyboardCandidateIndex = 0
    m.keyboardCandidateMode = "pinyin"
    if m.pinyinBuffer <> ""
        if m.pinyinMap.DoesExist(m.pinyinBuffer)
            m.keyboardCandidates = m.pinyinMap[m.pinyinBuffer]
        else
            m.keyboardCandidates = [m.pinyinBuffer]
        end if
    end if
end sub

sub drawKeyboard()
    if m.keyboardLayer <> invalid then m.top.RemoveChild(m.keyboardLayer)
    m.keyboardLayer = m.top.CreateChild("Group")
    rect(m.keyboardLayer, 0, 0, 1280, 720, "0x101014FF")
    title = L("searchTitle")
    if m.keyboardPurpose = "blockWords" then title = L("dmBlocked")
    label(m.keyboardLayer, title, 64, 35, 1148, 54, 32)
    rect(m.keyboardLayer, 64, 106, 1152, 61, "0x24242CFF")
    label(m.keyboardLayer, m.keyboardText + "|", 82, 118, 1116, 46, 27)
    label(m.keyboardLayer, m.pinyinBuffer, 66, 177, 1150, 35, 22, "0xFB7299FF")
    first = Int(m.keyboardCandidateIndex / 8) * 8
    for slot = 0 to 7
        index = first + slot
        if index < m.keyboardCandidates.Count()
            color = "0x24242CFF"
            if m.keyboardIndex = -1 and index = m.keyboardCandidateIndex then color = "0x70465BFF"
            rect(m.keyboardLayer, 64 + slot * 144, 219, 134, 49, color)
            node = label(m.keyboardLayer, m.keyboardCandidates[index], 70 + slot * 144, 224, 122, 39, 24)
            node.horizAlign = "center"
        end if
    end for
    letters = "abcdefghijklmnopqrstuvwxyz0123456789"
    if m.keyboardUpper then letters = UCase(letters)
    for i = 0 to 35
        x = 64 + (i mod 9) * 128
        y = 289 + Int(i / 9) * 69
        color = "0x24242CFF"
        if i = m.keyboardIndex then color = "0x70465BFF"
        rect(m.keyboardLayer, x, y, 116, 58, color)
        node = label(m.keyboardLayer, Mid(letters, i + 1, 1), x + 8, y + 8, 100, 44, 28)
        node.horizAlign = "center"
    end for
    actions = ["space", "deleteKey", "clearKey", "caseKey", "inputMode", "confirm", "cancel"]
    for i = 0 to 6
        x = 64 + i * 165
        color = "0x24242CFF"
        if m.keyboardIndex = -2 and i = m.keyboardActionIndex then color = "0x70465BFF"
        rect(m.keyboardLayer, x, 584, 153, 60, color)
        text = L(actions[i])
        if i = 4
            text = "EN"
            if m.keyboardChinese then text = "拼音"
        end if
        node = label(m.keyboardLayer, text, x + 5, 597, 143, 39, 22)
        node.horizAlign = "center"
    end for
    label(m.keyboardLayer, L("keyboardHelp"), 64, 669, 1152, 33, 18, "0xB7B7C4FF")
end sub

sub closeCustomKeyboard()
    m.top.RemoveChild(m.keyboardLayer)
    m.keyboardLayer = invalid
    m.screen = m.keyboardPreviousScreen
    m.suggestCountdown = 0
end sub

sub commitCandidate()
    if m.keyboardCandidates.Count() > 0
        if m.keyboardCandidateMode = "suggest"
            m.keyboardText = m.keyboardCandidates[m.keyboardCandidateIndex]
        else
            m.keyboardText = m.keyboardText + m.keyboardCandidates[m.keyboardCandidateIndex]
        end if
        m.pinyinBuffer = ""
        refreshCandidates()
    end if
end sub

function customKeyboardKey(key as String, press as Boolean) as Boolean
    if not press then return true
    before = m.keyboardText
    if key = "back"
        closeCustomKeyboard()
        return true
    end if
    if Left(key, 4) = "Lit_"
        m.keyboardText = m.keyboardText + Mid(key, 5)
        drawKeyboard()
        return true
    end if
    if m.keyboardIndex >= 0
        if key = "left" then m.keyboardIndex = (m.keyboardIndex + 35) mod 36
        if key = "right" then m.keyboardIndex = (m.keyboardIndex + 1) mod 36
        if key = "up"
            if m.keyboardIndex >= 9 then m.keyboardIndex = m.keyboardIndex - 9 else if m.keyboardCandidates.Count() > 0 then m.keyboardIndex = -1
        end if
        if key = "down"
            if m.keyboardIndex < 27 then m.keyboardIndex = m.keyboardIndex + 9 else m.keyboardIndex = -2
        end if
        if key = "OK"
            letters = "abcdefghijklmnopqrstuvwxyz0123456789"
            if m.keyboardUpper then letters = UCase(letters)
            char = Mid(letters, m.keyboardIndex + 1, 1)
            if m.keyboardChinese and m.keyboardIndex < 26
                m.pinyinBuffer = m.pinyinBuffer + LCase(char)
                refreshCandidates()
            else
                m.keyboardText = m.keyboardText + char
            end if
        end if
    else if m.keyboardIndex = -1
        if key = "left" then m.keyboardCandidateIndex = (m.keyboardCandidateIndex + m.keyboardCandidates.Count() - 1) mod m.keyboardCandidates.Count()
        if key = "right" then m.keyboardCandidateIndex = (m.keyboardCandidateIndex + 1) mod m.keyboardCandidates.Count()
        if key = "down" then m.keyboardIndex = 0
        if key = "OK" then commitCandidate(): m.keyboardIndex = 0
    else
        if key = "left" then m.keyboardActionIndex = (m.keyboardActionIndex + 6) mod 7
        if key = "right" then m.keyboardActionIndex = (m.keyboardActionIndex + 1) mod 7
        if key = "up" then m.keyboardIndex = 27
        if key = "OK"
            action = m.keyboardActionIndex
            if action = 0
                if m.pinyinBuffer <> "" then commitCandidate() else m.keyboardText = m.keyboardText + " "
            else if action = 1
                if m.pinyinBuffer <> ""
                    m.pinyinBuffer = Left(m.pinyinBuffer, Max(0, Len(m.pinyinBuffer) - 1))
                    refreshCandidates()
                else
                    m.keyboardText = removeLastCharacter(m.keyboardText)
                end if
            else if action = 2
                m.keyboardText = ""
                m.pinyinBuffer = ""
                refreshCandidates()
            else if action = 3
                m.keyboardUpper = not m.keyboardUpper
            else if action = 4
                if m.pinyinBuffer <> "" then commitCandidate()
                m.keyboardChinese = not m.keyboardChinese
            else if action = 5
                if m.pinyinBuffer <> "" then commitCandidate()
                text = m.keyboardText
                closeCustomKeyboard()
                completeInput(text)
                return true
            else if action = 6
                closeCustomKeyboard()
                return true
            end if
        end if
    end if
    if before <> m.keyboardText and m.pinyinBuffer = "" and m.keyboardPurpose = "search"
        refreshCandidates()
        m.suggestCountdown = 2
    end if
    drawKeyboard()
    return true
end function

function removeLastCharacter(text as String) as String
    bytes = CreateObject("roByteArray")
    bytes.FromAsciiString(text)
    if bytes.Count() = 0 then return ""
    index = bytes.Count() - 1
    while index > 0
        if (bytes[index] and 192) <> 128 then exit while
        index = index - 1
    end while
    output = CreateObject("roByteArray")
    for i = 0 to index - 1
        output.Push(bytes[i])
    end for
    return output.ToAsciiString()
end function
