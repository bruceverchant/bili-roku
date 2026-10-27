' Bilibili DmSegMobileReply, only the fields required for display.
' Large unknown IDs are skipped bytewise rather than converted to 32-bit values.
function pbVarint(bytes as Object, cursor as Object) as Integer
    value = 0
    shift = 0
    for i = 0 to 9
        if cursor.at >= cursor.limit then return -1
        b = bytes[cursor.at]
        cursor.at = cursor.at + 1
        if shift < 28 then value = value or ((b and 127) << shift)
        if b < 128 then return value
        shift = shift + 7
    end for
    return -1
end function

function pbSkip(bytes as Object, cursor as Object, wire as Integer) as Boolean
    if wire = 0
        for i = 0 to 9
            if cursor.at >= cursor.limit then return false
            b = bytes[cursor.at]
            cursor.at = cursor.at + 1
            if b < 128 then return true
        end for
        return false
    else if wire = 1
        cursor.at = cursor.at + 8
    else if wire = 2
        size = pbVarint(bytes, cursor)
        if size < 0 then return false
        cursor.at = cursor.at + size
    else if wire = 5
        cursor.at = cursor.at + 4
    else
        return false
    end if
    return cursor.at <= cursor.limit
end function

function parseDanmakuElement(bytes as Object, startAt as Integer, endAt as Integer) as Object
    cursor = {at: startAt, limit: endAt}
    entry = {time: 0, mode: 1, color: 16777215, text: ""}
    while cursor.at < cursor.limit
        tag = pbVarint(bytes, cursor)
        if tag < 0 then exit while
        field = tag >> 3
        wire = tag and 7
        if wire = 0 and field = 2
            entry.time = pbVarint(bytes, cursor) / 1000
        else if wire = 0 and field = 3
            entry.mode = pbVarint(bytes, cursor)
        else if wire = 0 and field = 5
            entry.color = pbVarint(bytes, cursor)
        else if wire = 2 and field = 7
            size = pbVarint(bytes, cursor)
            if size < 0 or cursor.at + size > cursor.limit then exit while
            if size <= 512
                textBytes = CreateObject("roByteArray")
                for i = cursor.at to cursor.at + size - 1
                    textBytes.Push(bytes[i])
                end for
                entry.text = textBytes.ToAsciiString()
            end if
            cursor.at = cursor.at + size
        else
            if not pbSkip(bytes, cursor, wire) then exit while
        end if
    end while
    return entry
end function

function MinProto(a as Integer, b as Integer) as Integer
    if a < b then return a
    return b
end function

function parseDanmakuSegment(filename as String) as Object
    bytes = CreateObject("roByteArray")
    if not bytes.ReadFile(filename) then return []
    if bytes.Count() > 2097152 then return []
    cursor = {at: 0, limit: bytes.Count()}
    output = []
    while cursor.at < cursor.limit
        tag = pbVarint(bytes, cursor)
        if tag < 0 then exit while
        field = tag >> 3
        wire = tag and 7
        if field = 1 and wire = 2
            size = pbVarint(bytes, cursor)
            endAt = cursor.at + size
            if size < 0 or endAt > cursor.limit then exit while
            entry = parseDanmakuElement(bytes, cursor.at, endAt)
            if entry.text <> "" and (entry.mode = 1 or entry.mode = 4 or entry.mode = 5) then output.Push(entry)
            cursor.at = endAt
            if output.Count() >= 1800 then exit while
        else
            if not pbSkip(bytes, cursor, wire) then exit while
        end if
    end while
    output.SortBy("time")
    return output
end function
