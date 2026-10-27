sub Main()
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.SetMessagePort(port)
    scene = screen.CreateScene("BiliScene")
    scene.ObserveField("exitRequested", port)
    screen.Show()
    while true
        message = wait(0, port)
        if type(message) = "roSGScreenEvent"
            if message.IsScreenClosed() then return
        else if type(message) = "roSGNodeEvent"
            if scene.exitRequested
                screen.Close()
                return
            end if
        end if
    end while
end sub
