#Requires AutoHotkey v2.0
#SingleInstance Force
A_MenuMaskKey := "vkE8"
DetectHiddenWindows false
SetTitleMatchMode 3

; Pass through modifier combinations and mask the native Start menu.
~LWin::Send "{Blind}{vkE8}"
~RWin::Send "{Blind}{vkE8}"

~LWin Up::{
    if (A_PriorKey = "LWin")
        SetTimer ToggleLaunchpad, -100
}
~RWin Up::{
    if (A_PriorKey = "RWin")
        SetTimer ToggleLaunchpad, -100
}

; Independent fallback for diagnosing the Windows key binding.
^!l::ToggleLaunchpad()

ToggleLaunchpad() {
    static lastLaunch := 0
    if hwnd := WinExist("WinMacOS Launchpad ahk_exe powershell.exe") {
        WinClose "ahk_id " hwnd
        return
    }
    if (lastLaunch && A_TickCount-lastLaunch < 1500)
        return
    path := A_ScriptDir "\Open-Launchpad.ps1"
    if !FileExist(path) {
        MsgBox "WinMacOS Launchpad is missing: " path
        return
    }
    ps := A_WinDir "\System32\WindowsPowerShell\v1.0\powershell.exe"
    try {
        lastLaunch := A_TickCount
        Run '"' ps '" -NoLogo -NoProfile -STA -WindowStyle Hidden -File "' path '"', , "Hide"
    } catch Error as err {
        MsgBox "Cannot open Launchpad: " err.Message
    }
}
