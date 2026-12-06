; Shift + 鼠标滚轮 窗口透明度渐变
; Shift + 鼠标中键 透明度为100%

#Requires AutoHotkey v2.0

RemoveToolTip()
{
    ToolTip()
}

~LShift & WheelUp:: {
    ; 增加透明度
    Transparent := WinGetTransparent("A")
    if (Transparent = "")
        Transparent := 255
    Transparent_New := Transparent + 10   ; 速度
    if (Transparent_New > 254)
        Transparent_New := 255
    WinSetTransparent(Transparent_New, "A")

    ToolTip("透明度: " Transparent_New)   ; 查看当前透明度
    SetTimer RemoveToolTip, -300
}

~LShift & WheelDown:: {
    ; 减少透明度
    Transparent := WinGetTransparent("A")
    if (Transparent = "")
        Transparent := 255
    Transparent_New := Transparent - 10   ; 速度
    if (Transparent_New < 125)            ; 最小透明度
        Transparent_New := 125
    WinSetTransparent(Transparent_New, "A")

    ToolTip("透明度: " Transparent_New)   ; 查看当前透明度
    SetTimer RemoveToolTip, -300
}

~LShift & MButton:: {
    ; 直接恢复不透明
    WinSetTransparent(255, "A")

    ToolTip("透明度: 255")   ; 查看当前透明度
    SetTimer RemoveToolTip, -300
}
