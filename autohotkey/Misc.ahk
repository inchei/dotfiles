; 屏蔽 win 键弹出菜单
~LWin:: Send "{Blind}{vk07}"

; 清空回收站
LWin & C:: {
    FileRecycleEmpty()
    MsgBox("回收站已清空。", "　提示", "Iconi")
}
