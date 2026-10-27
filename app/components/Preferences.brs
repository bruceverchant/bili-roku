function defaultPreferences() as Object
    return {language: "auto", sync: true, quality: "auto", qn: 80, danmaku: false, density: 6, speed: 1, nextEpisode: true, nextRelated: false, exitConfirm: true, airjump: false, seekPreview: false, theme: "pink", clock: true, miniProgress: true, finishExit: false, appExitConfirm: true, keyboard: "custom", dmOpacity: 0.8, dmFontSize: 28, dmArea: 0.5, dmSpeedScale: 0.75, dmAllowScroll: true, dmAllowTop: true, dmAllowBottom: true, dmColored: true, dmBlockColored: false, dmDeduplicate: false, dmBlocked: []}
end function

' Merge every schema default, preserving valid existing choices including false.
function normalizePreferences(saved as Dynamic) as Object
    defaults = defaultPreferences()
    if type(saved) <> "roAssociativeArray" then return defaults
    for each key in defaults
        value = saved[key]
        expected = type(defaults[key])
        actual = type(value)
        valid = false
        if expected = "Boolean" or expected = "roBoolean" then valid = actual = "Boolean" or actual = "roBoolean"
        if expected = "String" or expected = "roString" then valid = actual = "String" or actual = "roString"
        if expected = "Integer" or expected = "Float" or expected = "Double"
            valid = actual = "Integer" or actual = "roInt" or actual = "Float" or actual = "roFloat" or actual = "Double" or actual = "roDouble"
        end if
        if expected = "roArray" then valid = actual = "roArray"
        if valid then defaults[key] = value
    end for
    oldType = type(saved.dmSpeed)
    if not saved.DoesExist("dmSpeedScale") and (oldType = "Integer" or oldType = "roInt")
        if saved.dmSpeed = 3 then defaults.dmSpeedScale = 0.5
        if saved.dmSpeed = 4 then defaults.dmSpeedScale = 0.75
        if saved.dmSpeed = 6 then defaults.dmSpeedScale = 1.25
        if saved.dmSpeed = 7 then defaults.dmSpeedScale = 1.5
    end if
    if defaults.language <> "auto" and defaults.language <> "en" and defaults.language <> "zh" then defaults.language = "auto"
    if defaults.keyboard <> "native" then defaults.keyboard = "custom"
    limits = {dmOpacity: [0.25, 1], dmFontSize: [20, 36], dmArea: [0.25, 1], dmSpeedScale: [0.5, 2], speed: [0.5, 2], density: [3, 6], qn: [6, 120]}
    for each key in limits
        defaults[key] = MinValue(limits[key][1], Max(limits[key][0], defaults[key]))
    end for
    words = []
    for each word in defaults.dmBlocked
        if type(word) = "String" or type(word) = "roString"
            if word <> "" and words.Count() < 40 then words.Push(word)
        end if
    end for
    defaults.dmBlocked = words
    return defaults
end function
