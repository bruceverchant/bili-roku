        if m.diagnostics <> invalid
            if m.diagnostics.mode = "about"
                chooseAbout()
            else if m.diagnostics.mode = "suite"
                m.testPhase = 0
                m.testTicks = 0
                m.testResults = []
                m.testPreferences = {}
                for each key in m.prefs
                    m.testPreferences[key] = m.prefs[key]
                end for
            else if m.diagnostics.mode = "authsuite"
                m.testPhase = 30
                m.testTicks = 0
                m.testResults = []
                m.testPopular = m.items
                m.testPreferences = {}
                for each key in m.prefs
                    m.testPreferences[key] = m.prefs[key]
                end for
                testResult("session-loaded-after-reinstall", loggedIn())
            else if m.diagnostics.mode = "visualsuite" or m.diagnostics.mode = "dmproof"
                m.testPhase = 40
                m.testTicks = 0
                m.testResults = []
                m.testPreferences = {}
                for each key in m.prefs
                    m.testPreferences[key] = m.prefs[key]
                end for
                m.prefs.danmaku = true
                m.prefs.seekPreview = true
                m.prefs.dmAllowTop = true
                m.prefs.dmAllowBottom = true
                m.prefs.dmAllowScroll = true
                m.prefs.dmColored = true
                m.prefs.dmBlocked = []
                m.prefs.dmDeduplicate = false
                m.prefs.quality = "auto"
                m.prefs.qn = 80
                m.lang = "zh"
                m.autoStart = true
                m.forceStart = true
                loadDetail({bvid: "BV19wnQ6sExk", aid: "117502839360536", cid: "43053026889", title: "【2026全球总决赛】10月26日 IG vs HLE", cover: "", author: "哔哩哔哩英雄联盟赛事", mid: ""})
            else if m.diagnostics.mode = "detail"
                m.lang = "zh"
                drawSidebar()
                if m.items.Count() > 0 then loadDetail(m.items[0])
            else if m.diagnostics.mode = "login"
                m.lang = "zh"
                drawSidebar()
                showAccount()
            else if m.diagnostics.mode = "dash"
                m.prefs.quality = "720p"
                m.prefs.qn = 64
                m.lang = "zh"
                drawSidebar()
                m.autoStart = true
                if m.items.Count() > 0 then loadDetail(m.items[0])
            else if m.diagnostics.mode = "play"
                m.lang = "zh"
                drawSidebar()
                m.autoStart = true
                if m.items.Count() > 0 then loadDetail(m.items[0])
            end if
        end if
