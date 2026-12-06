; CapsLock + 鼠标滚轮控制屏幕亮度
; 来源：https://autohotkey.com/board/topic/83100-laptop-screen-brightness/
; 有修改

#Requires AutoHotkey v2.0

~CapsLock & WheelUp:: MoveBrightness(1)
~CapsLock & WheelDown:: MoveBrightness(-1)

MoveBrightness(IndexMove)
{
    SupportedBRightness := Buffer(256, 0)
    SupportedBRightnessSize := Buffer(4, 0)
    BRightnessSize := Buffer(4, 0)
    BRightness := Buffer(3, 0)

    hLCD := DllCall("CreateFile"
        , "Str", "\\.\LCD"
        , "UInt", 0x80000000 | 0x40000000   ; Read | Write
        , "UInt", 0x1 | 0x2                 ; File Read | File Write
        , "UInt", 0
        , "UInt", 0x3                       ; open any existing file
        , "UInt", 0
        , "Ptr", 0
        , "Ptr")

    if (hLCD != -1)   ; INVALID_HANDLE_VALUE
    {
        DevVideo := 0x00000023, BuffMethod := 0, Fileacces := 0
        NumPut("UChar", 0x03, BRightness, 0)   ; 0x01 = Set AC, 0x02 = Set DC, 0x03 = Set both
        NumPut("UChar", 0x00, BRightness, 1)   ; The AC bRightness level
        NumPut("UChar", 0x00, BRightness, 2)   ; The DC bRightness level

        DllCall("DeviceIoControl"
            , "Ptr", hLCD
            , "UInt", (DevVideo << 16 | 0x126 << 2 | BuffMethod << 14 | Fileacces)   ; IOCTL_VIDEO_QUERY_DISPLAY_BRIGHTNESS
            , "Ptr", 0
            , "UInt", 0
            , "Ptr", BRightness
            , "UInt", 3
            , "Ptr", BRightnessSize
            , "Ptr", 0
            , "Int")

        DllCall("DeviceIoControl"
            , "Ptr", hLCD
            , "UInt", (DevVideo << 16 | 0x125 << 2 | BuffMethod << 14 | Fileacces)   ; IOCTL_VIDEO_QUERY_SUPPORTED_BRIGHTNESS
            , "Ptr", 0
            , "UInt", 0
            , "Ptr", SupportedBRightness
            , "UInt", 256
            , "Ptr", SupportedBRightnessSize
            , "Ptr", 0
            , "Int")

        ACBRightness := NumGet(BRightness, 1, "UChar")
        ACIndex := 0
        DCBRightness := NumGet(BRightness, 2, "UChar")
        DCIndex := 0
        BufferSize := NumGet(SupportedBRightnessSize, 0, "UInt")
        MaxIndex := BufferSize - 1

        Loop BufferSize
        {
            ThisIndex := A_Index - 1
            ThisBRightness := NumGet(SupportedBRightness, ThisIndex, "UChar")
            if (ACBRightness = ThisBRightness)
                ACIndex := ThisIndex
            if (DCBRightness = ThisBRightness)
                DCIndex := ThisIndex
        }

        if (DCIndex >= ACIndex)
            BRightnessIndex := DCIndex
        else
            BRightnessIndex := ACIndex

        BRightnessIndex += IndexMove

        if (BRightnessIndex > MaxIndex)
            BRightnessIndex := MaxIndex

        if (BRightnessIndex < 0)
            BRightnessIndex := 0

        NewBRightness := NumGet(SupportedBRightness, BRightnessIndex, "UChar")

        NumPut("UChar", 0x03, BRightness, 0)           ; 0x01 = Set AC, 0x02 = Set DC, 0x03 = Set both
        NumPut("UChar", NewBRightness, BRightness, 1)  ; The AC bRightness level
        NumPut("UChar", NewBRightness, BRightness, 2)  ; The DC bRightness level

        DllCall("DeviceIoControl"
            , "Ptr", hLCD
            , "UInt", (DevVideo << 16 | 0x127 << 2 | BuffMethod << 14 | Fileacces)   ; IOCTL_VIDEO_SET_DISPLAY_BRIGHTNESS
            , "Ptr", BRightness
            , "UInt", 3
            , "Ptr", 0
            , "UInt", 0
            , "Ptr", 0
            , "Ptr", 0
            , "Int")

        DllCall("CloseHandle", "Ptr", hLCD)
    }
}
