' Replays responses into the real UI handler. Does not send a social write.
sub settingsRegressionProbe()
    m.probeRunning = true
    m.probePhase = 0
    m.probeTicks = 0
    m.autoStart = false
    loadDetail({bvid: "BV19wnQ6sExk", aid: "117502839360536", cid: "43053026889", title: "三连状态回归测试", cover: "", author: "", mid: ""})
end sub

function socialProbeEvent(payload as Object) as Object
    return {payload: payload, GetData: function() as Object
        return m.payload
    end function}
end function

sub playerRegressionTick()
    if not m.probeRunning then return
    m.probeTicks = m.probeTicks + 1
    if m.probePhase = 0 and m.screen = "detail" and not m.busy
        m.socialRevision = 10
        event = socialProbeEvent({id: "fixture", background: true, action: "triple", ok: true, social: {like: true, coin: true, fav: true}})
        requestDone(event)
        if not m.socialState.like or not m.socialState.coin or not m.socialState.favorite
            print "[PLAYER-PROBE] FAIL triple result not reflected"
            m.probeRunning = false
            return
        end if
        stale = socialProbeEvent({id: "fixture-old", background: true, action: "socialStatus", ok: true, bvid: m.detail.bvid, revision: 9, social: {like: false, coin: false, favorite: false}})
        requestDone(stale)
        if not m.socialState.like or not m.socialState.coin or not m.socialState.favorite
            print "[PLAYER-PROBE] FAIL stale read overwrote triple success"
            m.probeRunning = false
            return
        end if
        print "[PLAYER-PROBE] PASS triple result and stale-read protection (response fixture, no write)"
        print "[PLAYER-PROBE] phase socialfixture"
        m.probePhase = 1
        m.probeTicks = 0
    else if m.probePhase = 1 and m.probeTicks >= 3
        m.socialState = {like: false, coin: false, favorite: false}
        m.socialConfirmed = {like: false, coin: false, favorite: false}
        drawDetailActions()
        request("socialStatus", {bvid: m.detail.bvid, aid: m.detail.aid}, true)
        m.probeRunning = false
        print "[PLAYER-PROBE] COMPLETE"
    end if
end sub
