sub init()
    m.top.functionName = "serveManifest"
end sub

' Serve only a generated MPD to the native player on this TV's loopback.
' Video/audio bytes still come directly from Bilibili CDNs.
sub serveManifest()
    mpd = ReadAsciiFile(m.top.filename)
    if mpd = ""
        m.top.failed = true
        return
    end if
    port = CreateObject("roMessagePort")
    address = CreateObject("roSocketAddress")
    address.SetAddress("127.0.0.1:0")
    listener = CreateObject("roStreamSocket")
    listener.SetMessagePort(port)
    if not listener.SetAddress(address)
        m.top.failed = true
        return
    end if
    listener.NotifyReadable(true)
    if not listener.Listen(2)
        m.top.failed = true
        listener.Close()
        return
    end if
    m.top.readyUrl = "http://127.0.0.1:" + listener.GetAddress().GetPort().ToStr() + "/manifest.mpd"
    connections = {}
    buffer = CreateObject("roByteArray")
    buffer[4095] = 0
    while not m.top.shutdown
        event = wait(500, port)
        if type(event) = "roSocketEvent"
            id = event.GetSocketID()
            key = id.ToStr()
            if id = listener.GetID() and listener.IsReadable()
                client = listener.Accept()
                if client <> invalid
                    client.SetMessagePort(port)
                    client.NotifyReadable(true)
                    connections[client.GetID().ToStr()] = {socket: client, input: "", output: invalid, sent: 0}
                end if
            else if connections.DoesExist(key)
                state = connections[key]
                socket = state.socket
                closeNow = false
                if socket.IsReadable()
                    received = socket.Receive(buffer, 0, 4095)
                    if received > 0
                        state.input = state.input + Left(buffer.ToAsciiString(), received)
                        if Instr(1, state.input, Chr(13) + Chr(10) + Chr(13) + Chr(10)) > 0
                            body = mpd
                            status = "200 OK"
                            if Instr(1, state.input, "/manifest.mpd") = 0
                                body = "Not found"
                                status = "404 Not Found"
                            end if
                            header = "HTTP/1.1 " + status + Chr(13) + Chr(10) + "Content-Type: application/dash+xml" + Chr(13) + Chr(10) + "Content-Length: " + Len(body).ToStr() + Chr(13) + Chr(10) + "Cache-Control: no-store" + Chr(13) + Chr(10) + "Connection: close" + Chr(13) + Chr(10) + Chr(13) + Chr(10)
                            if Left(state.input, 5) = "HEAD " then body = ""
                            state.output = CreateObject("roByteArray")
                            state.output.FromAsciiString(header + body)
                            socket.NotifyReadable(false)
                            socket.NotifyWritable(true)
                        else if Len(state.input) > 8192
                            closeNow = true
                        end if
                    else if received = 0
                        closeNow = true
                    end if
                end if
                if state.output <> invalid and socket.IsWritable()
                    sent = socket.Send(state.output, state.sent, state.output.Count() - state.sent)
                    if sent > 0 then state.sent = state.sent + sent
                    if state.sent >= state.output.Count() then closeNow = true
                end if
                if closeNow or not socket.EOK()
                    socket.Close()
                    connections.Delete(key)
                end if
            end if
        end if
    end while
    listener.Close()
    for each key in connections
        connections[key].socket.Close()
    end for
    CreateObject("roFileSystem").Delete(m.top.filename)
end sub
