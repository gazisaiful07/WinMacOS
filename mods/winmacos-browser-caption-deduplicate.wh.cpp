// ==WindhawkMod==
// @id              winmacos-browser-caption-deduplicate
// @name            WinMacOS Browser Caption Deduplicate (Experimental)
// @description     Hide Chromium client-drawn window controls while keeping native caption controls
// @version         0.1
// @author          WinMacOS contributors
// @github          https://github.com/gazisaiful07/WinMacOS
// @include         chrome.exe
// @include         msedge.exe
// @architecture    x86-64
// @license         MIT
// @compilerOptions -lshell32
// ==/WindhawkMod==

// ==WindhawkModReadme==
/*
Experimental, uncompiled on the requested browser builds. Requires Titlebar For
Everyone and Caption Buttons Customizer to already show three working native
left-side buttons. Do not use with an absent native title bar. No offsets,
binary patches, DWM injection, or browser security changes. Only exact symbol
matches are accepted. Edge may not publish the necessary private symbols.
Apply while the browser main process is running, then open a new browser window
(Ctrl+N). Restarting the browser after disabling this mod restores its own UI.
This prototype does not reclaim all reserved tab-bar space. PWA and fullscreen
layout may differ; do not use those windows until validated.
Chrome's debug symbol download can require several GB of disk space.
*/
// ==/WindhawkModReadme==

#include <windows.h>
#include <shellapi.h>
#include <windhawk_utils.h>
#include <atomic>
#include <mutex>
#include <unordered_set>
#include <cwchar>

using ViewVisible = void (*)(void*, bool);
using ContainerMethod = void (*)(void*);
using HitTest = int (*)(const void*, const void*);
static ViewVisible originalVisible;
static ContainerMethod originalAdded;
static ContainerMethod originalRemoved;
static HitTest originalHitTest;
static std::atomic<bool> ready{false};
static std::mutex containersMutex;
static std::unordered_set<const void*> containers;

static bool IsContainer(const void* self) {
    std::lock_guard<std::mutex> lock(containersMutex);
    return containers.count(self) != 0;
}

static void AddedHook(void* self) {
    originalAdded(self);
    if (!ready.load()) return;
    {
        std::lock_guard<std::mutex> lock(containersMutex);
        containers.insert(self);
    }
    // Chromium's BrowserCaptionButtonContainer has views::View as its primary base.
    originalVisible(self, false);
    Wh_Log(L"Hidden client caption container %p", self);
}

static void RemovedHook(void* self) {
    {
        std::lock_guard<std::mutex> lock(containersMutex);
        containers.erase(self);
    }
    originalRemoved(self);
}

static void VisibleHook(void* self, bool visible) {
    if (visible && ready.load() && IsContainer(self)) visible = false;
    originalVisible(self, visible);
}

static int HitTestHook(const void* self, const void* point) {
    // Prevent hidden Chromium buttons from receiving non-client clicks.
    if (ready.load() && IsContainer(self)) return HTNOWHERE;
    return originalHitTest(self, point);
}

static bool IsBrowserMainProcess() {
    int argc = 0;
    LPWSTR* argv = CommandLineToArgvW(GetCommandLineW(), &argc);
    if (!argv) return false;
    bool main = true;
    for (int i = 1; i < argc; ++i) {
        if (wcsncmp(argv[i], L"--type=", 7) == 0 ||
            wcscmp(argv[i], L"--type") == 0 ||
            wcsncmp(argv[i], L"--remote-debugging-", 19) == 0) {
            main = false;
            break;
        }
    }
    LocalFree(argv);
    return main;
}

BOOL Wh_ModInit() {
    if (!IsBrowserMainProcess()) return FALSE;
    HMODULE module = GetModuleHandleW(L"chrome.dll");
    bool chrome = module != nullptr;
    if (!module) module = GetModuleHandleW(L"msedge.dll");
    if (!module) {
        Wh_Log(L"Browser module not yet loaded. Enable this mod after browser startup.");
        return FALSE;
    }
    // Resolve only exact signatures; fail closed on absent symbols.
    WindhawkUtils::SYMBOL_HOOK hooks[] = {
        {{LR"(?SetVisible@View@views@@QEAAX_N@Z)"}, &originalVisible, VisibleHook, false},
        {{LR"(?AddedToWidget@BrowserCaptionButtonContainer@@EEAAXXZ)"}, &originalAdded, AddedHook, false},
        {{LR"(?RemovedFromWidget@BrowserCaptionButtonContainer@@EEAAXXZ)"}, &originalRemoved, RemovedHook, false},
        {{LR"(?NonClientHitTest@BrowserCaptionButtonContainer@@QEBAHAEBVPoint@gfx@@@Z)"}, &originalHitTest, HitTestHook, false},
    };
    WH_HOOK_SYMBOLS_OPTIONS options = {};
    options.optionsSize = sizeof(options);
    options.noUndecoratedSymbols = TRUE;
    if (chrome) options.symbolServer = L"https://chromium-browser-symsrv.commondatastorage.googleapis.com";
    if (!WindhawkUtils::HookSymbols(module, hooks, ARRAYSIZE(hooks), &options) ||
        !originalVisible || !originalAdded || !originalRemoved || !originalHitTest) {
        Wh_Log(L"Required browser symbols missing. No caption changes applied.");
        return FALSE;
    }
    return TRUE;
}

void Wh_ModAfterInit() {
    ready.store(true);
    Wh_Log(L"Experimental caption hooks ready. Open a NEW browser window for testing.");
}

void Wh_ModBeforeUninit() {
    ready.store(false);
    // Do not call into UI objects from the Windhawk unloading thread.
    // Close and reopen affected browser windows after disabling.
}

void Wh_ModUninit() {
    std::lock_guard<std::mutex> lock(containersMutex);
    containers.clear();
}
