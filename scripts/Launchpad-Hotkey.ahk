#Requires AutoHotkey v2.0
#SingleInstance Force
A_MenuMaskKey := "vkE8"

; One private auto-reset event and worker per hotkey process.
ownerPid := DllCall("GetCurrentProcessId", "UInt")
signal := DllCall("CreateEventW", "Ptr", 0, "Int", 0, "Int", 0, "Str", "Local\WinMacOS.Launchpad.Toggle." ownerPid, "Ptr")
workerPid := 0
if !signal {
    MsgBox "Cannot create WinMacOS Launchpad event."
    ExitApp
}
OnExit ReleaseSignal
StartResident()

~LWin::Send "{Blind}{vkE8}"
~RWin::Send "{Blind}{vkE8}"

~LWin Up::{
    if (A_PriorKey = "LWin")
        SetTimer ToggleLaunchpad, -1
}
~RWin Up::{
    if (A_PriorKey = "RWin")
        SetTimer ToggleLaunchpad, -1
}
^!l::ToggleLaunchpad()

StartResident() {
    global workerPid, ownerPid
    if workerPid && ProcessExist(workerPid)
        return true
    path := A_ScriptDir "\Open-Launchpad.ps1"
    if !FileExist(path) {
        MsgBox "WinMacOS Launchpad is missing: " path
        return false
    }
    ps := A_WinDir "\System32\WindowsPowerShell\v1.0\powershell.exe"
    try {
        Run '"' ps '" -NoLogo -NoProfile -STA -WindowStyle Hidden -File "' path '" -Resident -OwnerPid ' ownerPid, , "Hide", &workerPid
        return true
    } catch Error as err {
        MsgBox "Cannot start Launchpad: " err.Message
        return false
    }
}
ToggleLaunchpad() {
    global signal
    if StartResident()
        DllCall("SetEvent", "Ptr", signal)
}
ReleaseSignal(*) {
    global signal
    if signal
        DllCall("CloseHandle", "Ptr", signal)
}
