/* 鼠标移到底栏，滚轮进行音量调节
作者：「已註銷」
链接：https://www.zhihu.com/question/19645501/answer/251954144
来源：知乎
著作权归作者所有。商业转载请先联系作者获得授权，非商业转载请注明出处。
*/

#Requires AutoHotkey v2.0

~LButton & Enter:: ExitApp

~WheelUp:: {
    if ExistClass("ahk_class Shell_TrayWnd")
        Send "{Volume_Up}"
}

~WheelDown:: {
    if ExistClass("ahk_class Shell_TrayWnd")
        Send "{Volume_Down}"
}

~MButton:: {
    if ExistClass("ahk_class Shell_TrayWnd")
        Send "{Volume_Mute}"
}

ExistClass(class)
{
    MouseGetPos , , &win
    try
        winid := WinGetID(class)
    catch
        return false
    return win = winid
}
