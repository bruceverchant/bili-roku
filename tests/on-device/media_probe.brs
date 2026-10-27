function probeMediaRange(url as String, name as String) as Integer
    host = url.Split("/")
    if host.Count() > 2 then print "[PLAYBACK-PROBE] "; name; " host="; host[2]
    transfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    transfer.SetMessagePort(port)
    transfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
    transfer.InitClientCertificates()
    transfer.AddHeader("User-Agent", "Mozilla/5.0")
    transfer.AddHeader("Referer", "https://www.bilibili.com/")
    transfer.AddHeader("Range", "bytes=0-1023")
    transfer.SetUrl(url)
    path = "tmp:/media-probe.bin"
    transfer.AsyncGetToFile(path)
    event = wait(5000, port)
    code = -999
    if event <> invalid then code = event.GetResponseCode()
    transfer.AsyncCancel()
    CreateObject("roFileSystem").Delete(path)
    print "[PLAYBACK-PROBE] "; name; " range HTTP="; code
    return code
end function
