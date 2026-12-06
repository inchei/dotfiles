#Requires AutoHotkey v2.0
SetTitleMatchMode 2
DetectHiddenWindows False

SetTimer CheckWindow, 1000
Persistent

CheckWindow()
{
    winList := WinGetList("ahk_class MozillaWindowClass")
    for hWnd in winList
    {
        title := WinGetTitle("ahk_id " hWnd)
        if (InStr(title, "开发者工具 —") || InStr(title, "浏览器工具箱")
            || InStr(title, "Developer Tools —") || InStr(title, "Browser Toolbox"))
        {
            ExStyle := WinGetExStyle("ahk_id " hWnd)
            if !(ExStyle & 0x8)
                WinSetAlwaysOnTop(true, "ahk_id " hWnd)
        }
    }
}
