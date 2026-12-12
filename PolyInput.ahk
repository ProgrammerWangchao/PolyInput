;=====================================================================
; PolyInput —— 多语言输入法 P0 原型 (AutoHotkey v2)
; ---------------------------------------------------------------------
; 功能：任意文本框中快速按 3 次空格(间隔<600ms) 唤起浮窗
;       输入中文 + 回车 → LLM 翻译为 en/ja
;       数字键 1/2/3 或 ↑↓+Enter 选择语种
;       选中项自动粘贴回原文本框，其余语种进入 Win+V 剪贴板历史
;       Esc 或点击浮窗外 = 取消并恢复原剪贴板
;=====================================================================
#Requires AutoHotkey v2.0
#SingleInstance Force
SendMode "Input"
SetTitleMatchMode 2
CoordMode "Mouse", "Screen"     ; 鼠标坐标统一用屏幕系（v2 默认是活动窗口客户区，会跟屏幕系钳制计算错位）

;========================= 配置（PolyInput.ini 持久化，托盘"设置"可改）=========================
global APP_NAME := "PolyInput"
global APP_VER := "0.3.0"
global APP_AUTHOR := "wangchao"
global iniPath := A_ScriptDir "\PolyInput.ini"
global MAX_TARGETS := 3                      ; 译文最多显示 3 个语种

; 支持的语种元数据：code => 浮窗label / MyMemory代码 / LLM提示词名称
global LANG_META := Map(
    "zh", {label: "中文",        mm: "zh-CN", name: "中文"},
    "en", {label: "English",    mm: "en-GB", name: "英文"},
    "ja", {label: "日本語",      mm: "ja",    name: "日文"},
    "vi", {label: "Tiếng Việt", mm: "vi",    name: "越南语"}
)

; 主题配色
global THEMES := Map(
    "dark",  {bg: "1E1F26", editBg: "2A2A33", inputFg: "E8E8E8", fg: "C9C9D0", header: "7C9EFF", status: "8E93A0", selBg: "3E63DD", selFg: "FFFFFF", rowBg: "1E1F26"},
    "light", {bg: "F4F5F9", editBg: "FFFFFF", inputFg: "222222", fg: "3A3A44", header: "3B5BDB", status: "8A8F9C", selBg: "3E63DD", selFg: "FFFFFF", rowBg: "F4F5F9"}
)

; 界面语言文案（浮窗/托盘随设置中的「界面语言」切换）；值用单行对象字面量，支持点号访问
global UI_STR := Map(
"zh", {title: "◆ PolyInput · 多语发送", hint: "输入文字回车翻译（自动识别语种） · Esc 取消", loading: "翻译中…", resultHint: "↑↓ 或数字键选择 · Enter 填入 · Esc 取消", trigOn: "三连空格触发: 开", trigOff: "三连空格触发: 关", settings: "设置", log: "打开调试日志", exit: "退出", traytip: "三连空格唤起浮窗 · 单击托盘图标打开设置", src: "已识别 ", ing: " · 翻译中…", fail: "(该语种翻译失败)", parseFail: "(该语种解析失败)", setWin: "PolyInput 设置", secSrc: "翻译源", srcFree: "免费翻译（MyMemory，无需 Key）", srcLLM: "LLM 翻译（OpenAI 兼容）", secLLM: "LLM 接口配置", lbModel: "模型:", lbMail: "MyMemory邮箱(提额):", secTheme: "主题", thDark: "暗色主题", thLight: "亮色主题", secUiLang: "界面语言（浮窗与托盘显示，重启后生效）", secLangs: "常用翻译语言（可勾选多个，译文最多显示 3 个，自动排除源语言）", btnSave: "保存并重启生效", msgEmptyLangs: "请至少勾选一种语言", msgSaved: "设置已保存，即将重启生效", author: "作者"},
"ja", {title: "◆ PolyInput · 多言語入力", hint: "入力して Enter で翻訳（自動判定） · Esc 取消", loading: "翻訳中…", resultHint: "↑↓ または数字キーで選択 · Enter 決定 · Esc 取消", trigOn: "3連スペース起動: ON", trigOff: "3連スペース起動: OFF", settings: "設定", log: "デバッグログを開く", exit: "終了", traytip: "スペース3回で浮き窓 · トレイアイコンクリックで設定", src: "認識: ", ing: " · 翻訳中…", fail: "(翻訳失敗)", parseFail: "(解析失敗)", setWin: "PolyInput 設定", secSrc: "翻訳ソース", srcFree: "無料翻訳（MyMemory、キー不要）", srcLLM: "LLM翻訳（OpenAI互換）", secLLM: "LLM API設定", lbModel: "モデル:", lbMail: "MyMemoryメール(提枠):", secTheme: "テーマ", thDark: "ダークテーマ", thLight: "ライトテーマ", secUiLang: "表示言語（ポップアップとトレイ、再起動後に有効）", secLangs: "翻訳先言語（複数選択可、最大3言語表示、ソース言語は除外）", btnSave: "保存して再起動", msgEmptyLangs: "言語を少なくとも1つ選択してください", msgSaved: "保存しました。再起動して有効化します", author: "作者"},
"en", {title: "◆ PolyInput · Multilingual", hint: "Type and press Enter to translate · Esc to cancel", loading: "Translating…", resultHint: "↑↓ or number keys to select · Enter to paste · Esc cancel", trigOn: "Triple-space trigger: ON", trigOff: "Triple-space trigger: OFF", settings: "Settings", log: "Open debug log", exit: "Exit", traytip: "Triple-space popup · click tray icon for settings", src: "Detected ", ing: " · translating…", fail: "(translation failed)", parseFail: "(parse failed)", setWin: "PolyInput Settings", secSrc: "Translation source", srcFree: "Free (MyMemory, no key)", srcLLM: "LLM (OpenAI-compatible)", secLLM: "LLM API settings", lbModel: "Model:", lbMail: "MyMemory email (quota):", secTheme: "Theme", thDark: "Dark theme", thLight: "Light theme", secUiLang: "UI language (popup && tray, restart to apply)", secLangs: "Target languages (multi-select, max 3 shown, source auto-excluded)", btnSave: "Save && restart", msgEmptyLangs: "Please select at least one language", msgSaved: "Saved. Restarting to apply", author: "Author"},
"vi", {title: "◆ PolyInput · Đa ngôn ngữ", hint: "Nhập và nhấn Enter để dịch · Esc hủy", loading: "Đang dịch…", resultHint: "↑↓ hoặc phím số để chọn · Enter dán · Esc hủy", trigOn: "Kích hoạt 3 Space: BẬT", trigOff: "Kích hoạt 3 Space: TẮT", settings: "Cài đặt", log: "Mở log debug", exit: "Thoát", traytip: "3 lần Space mở popup · nhấp icon tray để cài đặt", src: "Nhận dạng: ", ing: " · đang dịch…", fail: "(dịch thất bại)", parseFail: "(phân tích thất bại)", setWin: "PolyInput Cài đặt", secSrc: "Nguồn dịch", srcFree: "Miễn phí (MyMemory, không cần key)", srcLLM: "LLM (tương thích OpenAI)", secLLM: "Cấu hình API LLM", lbModel: "Mô hình:", lbMail: "Email MyMemory (hạn mức):", secTheme: "Chủ đề", thDark: "Chủ đề tối", thLight: "Chủ đề sáng", secUiLang: "Ngôn ngữ giao diện (popup && tray, khởi động lại để áp dụng)", secLangs: "Ngôn ngữ dịch (chọn nhiều, tối đa 3, tự loại trừ ngôn ngữ nguồn)", btnSave: "Lưu và khởi động lại", msgEmptyLangs: "Vui lòng chọn ít nhất một ngôn ngữ", msgSaved: "Đã lưu. Khởi động lại để áp dụng", author: "Tác giả"}
)

LoadConfig() {
    global UI_STR
    ini := A_ScriptDir "\PolyInput.ini"
    c := {provider: "mymemory", mymemoryEmail: "", apiBase: "https://api.deepseek.com",
          apiKey: "", model: "deepseek-chat",
          theme: "dark", langs: ["en", "ja", "vi"], uiLang: "zh",
          scene: "跨国团队日常工作沟通，语气自然、专业、简洁"}
    if FileExist(ini) {
        c.provider := IniRead(ini, "general", "provider", c.provider)
        c.mymemoryEmail := IniRead(ini, "general", "email", c.mymemoryEmail)
        c.apiBase := IniRead(ini, "general", "apiBase", c.apiBase)
        c.apiKey := IniRead(ini, "general", "apiKey", c.apiKey)
        c.model := IniRead(ini, "general", "model", c.model)
        c.theme := IniRead(ini, "general", "theme", c.theme)
        c.uiLang := IniRead(ini, "general", "uiLang", c.uiLang)
        if (!UI_STR.Has(c.uiLang))
            c.uiLang := "zh"
        csv := IniRead(ini, "general", "langs", "en,ja,vi")
        arr := []
        for word in StrSplit(csv, ",") {
            w := Trim(word)
            if (w != "" && LANG_META.Has(w))
                arr.Push(w)
        }
        if (arr.Length > 0)
            c.langs := arr
    }
    c.langsObj := []
    for _, code in c.langs
        c.langsObj.Push({code: code, label: LANG_META[code].label})
    return c
}
cfg := LoadConfig()
theme := THEMES.Has(cfg.theme) ? THEMES[cfg.theme] : THEMES["dark"]
u := UI_STR[cfg.uiLang]          ; 界面文案（随「界面语言」设置）
; 浮窗行数 = 原文 1 行 + 译文行（上限 MAX_TARGETS），窗口高度随之变化
global rowsMax := 1 + Min(MAX_TARGETS, cfg.langsObj.Length)

global popupActive := false, trigEnabled := true
global g := 0, editBox := 0, statusCtrl := 0
global resCtrls := [], results := [], selIdx := 1, state := "closed"
global origHwnd := 0, clipSaved := 0, userText := ""
global spaceTimes := [], xhr := 0
global mmQueue := [], mmResults := 0
global srcCode := "zh"
global popupShownAt := 0
global dbgEnable := true

dbg(msg) {
    global dbgEnable
    if (dbgEnable)
        FileAppend(A_TickCount " " msg "`n", A_ScriptDir "\PolyInput-debug.log", "UTF-8")
}

;------------------------- 主 GUI（常驻复用，颜色随主题）-------------------------
g := Gui("+AlwaysOnTop +ToolWindow -Caption", "PolyInput")
g.BackColor := theme.bg
g.MarginX := 14, g.MarginY := 10
g.SetFont("s9 w600", "Microsoft YaHei UI")
g.Add("Text", "w412 c" theme.header, u.title)
g.SetFont("s10 w400")
editBox := g.Add("Edit", "w412 r1 Limit500 -E0x200 Background" theme.editBg " c" theme.inputFg)
g.SetFont("s8")
statusCtrl := g.Add("Text", "w412 c" theme.status, u.hint)
g.SetFont("s9")
resCtrls := []
loop rowsMax
    resCtrls.Push(g.Add("Text", "w412 0x4000 Background" theme.rowBg " c" theme.fg " Hidden"))  ; 0x4000=SS_ENDELLIPSIS 强制单行
g.Show("Hide w440 h" (115 + rowsMax * 32))
ApplyWindowStyle(g.Hwnd)

; Win11 原生圆角+阴影；Win10 回退到 GDI 圆角区域
ApplyWindowStyle(hwnd) {
    pref := 2   ; DWMWCP_ROUND
    hr := DllCall("dwmapi\DwmSetWindowAttribute", "ptr", hwnd, "int", 33, "int*", &pref, "int", 4, "int")
    if (hr != 0) {
        WinGetPos(,, &w, &h, "ahk_id " hwnd)
        rgn := DllCall("gdi32\CreateRoundRectRgn", "int", 0, "int", 0, "int", w + 1, "int", h + 1, "int", 16, "int", 16, "ptr")
        DllCall("SetWindowRgn", "ptr", hwnd, "ptr", rgn, "int", 1)
    }
}

; 浮窗内部热键（仅在浮窗激活时生效；~ 前缀透传：IME 选词/候选键同时放行，回调按状态决定动作）
HotIfWinActive("ahk_id " g.Hwnd)
Hotkey("~Enter", OnEnter, "On")
Hotkey("~Esc",   (*) => CloseGui(true), "On")
Hotkey("~Up",    OnUp, "On")
Hotkey("~Down",  OnDown, "On")
loop rowsMax
    Hotkey("~" A_Index, NumSel.Bind(A_Index), "On")   ; 数字键覆盖原文行+所有译文行（rowsMax），而非仅勾选语言数
HotIfWinActive()
dbg("浮窗内热键注册完成 g.Hwnd=" g.Hwnd)
; 透传模式：空格永远原样放行（IME 选词不受影响），只监听三连节奏
; 三连成立时退格收回这 3 个空格，再弹浮窗
#HotIf (!popupActive)
~$Space:: SpaceTrigger()
#HotIf

SpaceTrigger() {
    global spaceTimes, trigEnabled
    if (!trigEnabled)
        return
    t := A_TickCount
    n := spaceTimes.Length
    if (n && t - spaceTimes[n] < 100)       ; 按住空格的自动重复 → 忽略
        return
    if (n && t - spaceTimes[n] > 600)       ; 间隔过长，重新计数
        spaceTimes := []
    spaceTimes.Push(t)
    dbg("空格 #" spaceTimes.Length)
    if (spaceTimes.Length >= 3) {           ; 三连成立 → 延迟验证再触发
        spaceTimes := []
        dbg("三连成立 → 250ms后验证空格是否落键")
        SetTimer(VerifyTrigger, -250)
    }
}

; 250ms 后验证：第2、3个空格是否作为真实空格落进了前台控件的文本尾部。
; IME 组词/变换（拼音选词、日语汉字变换、候选循环）会吞掉空格，文本尾部不会出现空格
; → 取消触发，避免毁掉日文/中文输入法；正常触发意图的空格会真实落键 → 弹浮窗。
; IME 候选窗口可见（日语变换选词/拼音选词中）
; 注意：必须用 IsWindowVisible 过滤——MSCTFIME UI 类窗口系统常驻（平时隐藏），
; WinExist 会连隐藏窗口一起匹配，导致回车被误判为 IME 选词而永远无法触发翻译
ImeCandidateVisible() {
    h := WinExist("ahk_class MSCTFIME UI")
    if (h && DllCall("IsWindowVisible", "ptr", h))
        return true
    h := WinExist("ahk_class Microsoft.IME.CandidateWindow.View")
    return h && DllCall("IsWindowVisible", "ptr", h)
}

VerifyTrigger() {
    global popupActive
    if (popupActive)
        return
    ; IME 候选窗口开着（日语变换选词/拼音选词中）→ 取消触发，把按键还给用户
    if (ImeCandidateVisible()) {
        dbg("Verify: IME候选窗口可见 → 取消触发")
        return
    }
    text := ReadFocusedText()
    if (text = "") {
        dbg("Verify: 焦点控件无可读文本 → 直接触发")
        OpenPopup()
        return
    }
    ; 尾部两个字符都应是空格（半角 U+0020 或全角 U+3000）
    ok := true
    loop 2 {
        o := Ord(SubStr(text, -(3 - A_Index), 1))
        if (o != 32 && o != 12288) {
            ok := false
            break
        }
    }
    if (ok) {
        dbg("Verify: 尾部为真实空格 → OpenPopup")
        OpenPopup()
    } else {
        dbg("Verify: 空格被IME吞掉（组词/变换中）→ 取消触发")
    }
}

; 读取前台焦点控件的文本（AttachThreadInput+GetFocus 跨线程；GUITHREADINFO 在部分环境下 hwndFocus 恒为0，不可用）
ReadFocusedText() {
    hwnd := WinExist("A")
    if (!hwnd)
        return ""
    tid := DllCall("GetWindowThreadProcessId", "ptr", hwnd, "uint*", 0, "uint")
    cur := DllCall("GetCurrentThreadId", "uint")
    attached := false
    if (tid && tid != cur)
        attached := DllCall("AttachThreadInput", "uint", cur, "uint", tid, "int", true)
    hwndF := DllCall("GetFocus", "ptr")
    if (attached)
        DllCall("AttachThreadInput", "uint", cur, "uint", tid, "int", false)
    dbg("ReadFocused: hwnd=" hwnd " tid=" tid " focus=" hwndF)
    if (!hwndF)
        return ""
    ; Chromium/Electron 控件（豆包、Chrome、Edge 等）：WM_GETTEXT 返回的是窗口标题
    ; 而非输入框内容，尾部空格验证必然失败 → 视为不可读，走立即触发回退
    clsBuf := Buffer(512, 0)
    DllCall("GetClassNameW", "ptr", hwndF, "ptr", clsBuf.Ptr, "int", 255)
    clsName := StrGet(clsBuf, "UTF-16")
    dbg("ReadFocused: class=" clsName)
    if (InStr(clsName, "Chrome_") = 1)
        return ""
    len := DllCall("SendMessageW", "ptr", hwndF, "uint", 0x000E, "ptr", 0, "ptr", 0, "ptr")  ; WM_GETTEXTLENGTH
    dbg("ReadFocused: len=" len)
    if (len <= 0 || len > 60000)
        return ""
    buf := Buffer((len + 1) * 2, 0)
    DllCall("SendMessageW", "ptr", hwndF, "uint", 0x000D, "ptr", len + 1, "ptr", buf.Ptr)    ; WM_GETTEXT
    txt := StrGet(buf, len, "UTF-16")
    dbg("ReadFocused: 尾部=[" SubStr(txt, -4) "]")
    return txt
}

;------------------------- 浮窗开关 -------------------------
OpenPopup() {
    global popupActive, state, results, selIdx, origHwnd, clipSaved, g, popupShownAt
    global editBox, statusCtrl, resCtrls, u
    if (popupActive)
        return
    dbg("OpenPopup 进入")
    origHwnd := WinExist("A")
    dbg("OpenPopup origHwnd=" origHwnd)
    if (!origHwnd) {
        ; 极少数情况下 "A" 取不到（焦点瞬态），借焦点控件线程重试
        Sleep 60
        origHwnd := WinExist("A")
        dbg("OpenPopup origHwnd 重试=" origHwnd)
    }
    clipSaved := ClipboardAll()             ; 备份原剪贴板（取消时恢复）
    dbg("OpenPopup step1 剪贴板备份完成")
    state := "input"
    results := []
    selIdx := 1
    editBox.Value := ""
    editBox.Opt("-Disabled")
    dbg("OpenPopup step2 输入框就绪")
    statusCtrl.Text := u.hint
    for c in resCtrls
        c.Visible := false
    dbg("OpenPopup step3 状态行/结果行就绪")
    popupActive := true
    MouseGetPos(&mx, &my)
    ; 坐标统一用物理像素：GUI 的宽高会被 DPI 放大（hWin×1.5），屏幕/鼠标坐标是物理值
    dpiF := A_ScreenDPI / 96
    hWin := 115 + rowsMax * 32
    hPhys := Round(hWin * dpiF)
    y := my + Round(24 * dpiF)
    if (y + hPhys > A_ScreenHeight - 8)     ; 下方空间不够 → 弹到鼠标上方（IME 候选窗式）
        y := my - hPhys - Round(16 * dpiF)
    x := Min(Max(mx - Round(220 * dpiF), 4), A_ScreenWidth - Round(448 * dpiF) - 4)
    y := Min(Max(y, 4), A_ScreenHeight - hPhys - 4)
    g.Show("x" x " y" y " w440 h" hWin)
    editBox.Focus()
    popupShownAt := A_TickCount
    dbg("OpenPopup 完成 x=" x " y=" y)
}

CloseGui(restore := false) {
    global popupActive, state, clipSaved, g, popupShownAt
    if (!popupActive)
        return
    dbg("CloseGui restore=" restore " 存活=" (A_TickCount - popupShownAt) "ms")
    state := "closed"
    popupActive := false
    g.Hide()
    if (restore && clipSaved)
        A_Clipboard := clipSaved            ; 还原原剪贴板
    clipSaved := 0
}

; 点击浮窗外 = 取消（防止焦点丢失后热键落进别的窗口）
SetTimer(WatchFocus, 300)
WatchFocus() {
    global popupActive, g, popupShownAt
    if (popupActive && g && !WinActive("ahk_id " g.Hwnd) && A_TickCount - popupShownAt > 500)
        CloseGui(true)
}

;------------------------- 翻译 -------------------------
OnEnter(*) {
    global state, editBox
    dbg("OnEnter 触发 state=" state)
    if (state = "input") {
        if (ImeCandidateVisible())
            return   ; IME 候选中，回车是上屏/选词，交给输入法
        t := Trim(editBox.Value)
        if (t != "")
            StartTranslate(t)
    } else if (state = "results") {
        SelectResult(selIdx)
    }
}

StartTranslate(text) {
    global state, userText, editBox, statusCtrl, srcCode, u
    srcCode := DetectLang(text)
    dbg("StartTranslate: " text " 识别=" srcCode " provider=" cfg.provider)
    userText := text
    state := "loading"
    editBox.Opt("+Disabled")
    statusCtrl.Text := u.src SrcLabel() u.ing
    statusCtrl.Opt("c888888")
    if (cfg.provider = "openai")
        StartLLM(text)
    else
        StartMM(text)
}

;---------- LLM 翻译（OpenAI 兼容，provider="openai"）----------
StartLLM(text) {
    global state, editBox, statusCtrl, xhr, cfg
    tgt := ""
    for i, L in cfg.langsObj
        tgt .= L.code "=" LANG_META[L.code].name ","
    sys := '你是跨国团队沟通助手。自动检测用户输入的语言，'
         . '将其翻译为以下启用的语言（排除源语言），译文可直接发送：' tgt '。'
         . '只输出一个JSON对象，键为目标语言的代码（' tgt '），'
         . '例如输入中文输出{"en":"英语译文","ja":"日语译文"}；输入英文输出{"zh":"中文译文","ja":"日语译文"}。'
         . '不要输出任何解释、不要markdown代码块。'
         . '译文中不要使用英文双引号，如需引用可用「」。'
         . '场景与语气：' . cfg.scene . '。'
         . '专有名词、产品名、代码保持原文。'
    body := '{"model":"' cfg.model
          . '","messages":['
          . '{"role":"system","content":"' JsonEsc(sys) '"},'
          . '{"role":"user","content":"' JsonEsc(text) '"}'
          . '],"temperature":0.3}'
    try {
        xhr := ComObject("WinHttp.WinHttpRequest.5.1")
        xhr.SetTimeouts(10000, 10000, 30000, 30000)
        xhr.Open("POST", cfg.apiBase . "/chat/completions", true)   ; 异步，不卡浮窗
        xhr.SetRequestHeader("Content-Type", "application/json")
        xhr.SetRequestHeader("Authorization", "Bearer " cfg.apiKey)
        xhr.Send(body)
        SetTimer(PollTranslate, 150)
    } catch as e {
        ShowError("请求异常: " e.Message)
    }
}

PollTranslate() {
    global state, xhr
    if (state != "loading")
        return
    try done := xhr.WaitForResponse(0)      ; 0 = 立即返回是否已完成
    catch {
        dbg("Poll: WaitForResponse 抛异常")
        SetTimer(PollTranslate, 0)
        ShowError("网络错误")
        return
    }
    if (!done) {
        dbg("Poll: 未完成 继续等")
        return
    }
    SetTimer(PollTranslate, 0)
    if (state != "loading")
        return
    dbg("Poll: 请求已完成")
    try st := xhr.Status
    catch {
        dbg("Poll: 读Status抛异常")
        ShowError("网络错误")
        return
    }
    if (st != 200) {
        msg := StrReplace(xhr.ResponseText, "`n", " ")
        dbg("HTTP " st ": " SubStr(msg, 1, 180))
        ShowError("HTTP " st ": " SubStr(msg, 1, 180))
        return
    }
    try {
        ParseResults(RespToUtf8(xhr))
    } catch as e {
        dbg("Parse 异常: " e.Message)
        ShowError("解析异常: " e.Message)
    }
}

;---------- MyMemory 免费翻译（provider="mymemory"）----------
; 每个目标语种发一次 GET，逐个串行完成；异步不卡浮窗
StartMM(text) {
    global mmQueue, mmResults, srcCode
    mmResults := Map()
    mmQueue := []
    cnt := 0
    for i, L in cfg.langsObj {
        if (L.code = srcCode)
            continue
        if (cnt >= MAX_TARGETS)
            break
        mmQueue.Push(L.code)
        cnt++
    }
    MMNext()
}

MMNext() {
    global mmQueue, xhr, userText, cfg
    if (mmQueue.Length = 0) {
        MMDone()
        return
    }
    code := mmQueue[1]
    url := "https://api.mymemory.translated.net/get?q=" UrlEncode(userText)
         . "&langpair=" MMCode(srcCode) "|" MMCode(code)
    if (cfg.mymemoryEmail != "")
        url .= "&de=" UrlEncode(cfg.mymemoryEmail)
    dbg("MMNext: " code)
    try {
        xhr := ComObject("WinHttp.WinHttpRequest.5.1")
        xhr.SetTimeouts(10000, 10000, 20000, 20000)
        xhr.Open("GET", url, true)                  ; 异步
        xhr.Send()
        SetTimer(PollMM, 150)
    } catch as e {
        dbg("MM 请求异常 → 跳过该语种: " e.Message)
        mmQueue.RemoveAt(1)
        MMNext()
    }
}

PollMM() {
    global state, xhr, mmQueue, mmResults
    if (state != "loading")
        return
    try done := xhr.WaitForResponse(0)
    catch {
        dbg("PollMM: WaitForResponse 抛异常 → 跳过该语种")
        SetTimer(PollMM, 0)
        mmQueue.RemoveAt(1)
        MMNext()
        return
    }
    if (!done)
        return
    SetTimer(PollMM, 0)
    try st := xhr.Status
    catch {
        dbg("PollMM: 读Status抛异常 → 跳过该语种")
        mmQueue.RemoveAt(1)
        MMNext()
        return
    }
    if (st != 200) {
        dbg("MM HTTP " st " → 跳过该语种")
        mmQueue.RemoveAt(1)
        MMNext()
        return
    }
    resp := RespToUtf8(xhr)
    txt := ""
    ; responseData.translatedText 是响应里第一个该字段
    if RegExMatch(resp, '"translatedText"\s*:\s*"((?:\\.|[^"\\])*)"', &m)
        txt := JsonUnescape(m[1])
    if (txt = "") {
        ; MyMemory 对部分语言对/超短词返回空 → 跳过该语种，继续下一个
        dbg("MM 响应无译文 → 跳过该语种: " SubStr(resp, 1, 120))
        mmQueue.RemoveAt(1)
        MMNext()
        return
    }
    mmResults[mmQueue[1]] := txt
    dbg("MM " mmQueue[1] ": " SubStr(txt, 1, 60))
    mmQueue.RemoveAt(1)
    MMNext()
}

MMDone() {
    global results, selIdx, state, userText, mmResults, srcCode, u
    results := [{label: SrcLabel() " (原文)", text: userText}]
    cnt := 0
    for i, L in cfg.langsObj {
        if (L.code = srcCode)
            continue
        if (cnt >= MAX_TARGETS)
            break
        results.Push({label: L.label, text: mmResults.Has(L.code) ? mmResults[L.code] : u.fail})
        cnt++
    }
    state := "results"
    selIdx := (results.Length >= 2) ? 2 : 1
    RenderResults()
}

; MyMemory 语种代码映射（来自 LANG_META）
MMCode(code) {
    return LANG_META.Has(code) ? LANG_META[code].mm : code
}

; 简易语种识别：含假名→ja；含汉字→zh；含越南语变音符→vi；其余→en
DetectLang(text) {
    kana := 0, han := 0, vi := 0
    for _, ch in StrSplit(text) {
        o := Ord(ch)
        if (o >= 0x3040 && o <= 0x30FF)
            kana++
        else if (o >= 0x4E00 && o <= 0x9FFF)
            han++
        ; 越南语特征字符：拉丁扩展附加区 1EA0-1EFF 及 ă đ ơ ư（不含法语 é è 类）
        else if ((o >= 0x1EA0 && o <= 0x1EFF) || o = 0x0103 || o = 0x0111 || o = 0x01A1 || o = 0x01B0)
            vi++
    }
    if (kana > 0)
        return "ja"
    if (han > 0)
        return "zh"
    if (vi > 0)
        return "vi"
    return "en"
}

; 原文语种的显示名
SrcLabel() {
    global srcCode
    if (LANG_META.Has(srcCode))
        return LANG_META[srcCode].label
    return srcCode
}

; UTF-8 百分号编码（URL 参数用）
UrlEncode(str) {
    buf := Buffer(StrPut(str, "UTF-8") - 1)
    StrPut(str, buf, "UTF-8")
    out := ""
    loop buf.Size {
        b := NumGet(buf, A_Index - 1, "UChar")
        c := Chr(b)
        out .= (b >= 0x30 && b <= 0x39) || (b >= 0x41 && b <= 0x5A) || (b >= 0x61 && b <= 0x7A)
             || (b = 0x2D) || (b = 0x5F) || (b = 0x2E) || (b = 0x7E)
             ? c : Format("%{:02X}", b)
    }
    return out
}

; 响应头无 charset 时 ResponseText 按系统码页解码 → 日文乱码
; 改用 ResponseStream 读原始字节，按 UTF-8 解码
RespToUtf8(xhr) {
    strm := xhr.ResponseStream
    buf := Buffer(262144, 0)
    total := 0
    loop {
        got := 0
        ComCall(3, strm, "ptr", buf.Ptr + total, "uint", buf.Size - total, "uint*", &got)  ; IStream::Read
        if (got <= 0)
            break
        total += got
        if (total >= buf.Size)
            break
    }
    return StrGet(buf.Ptr, total, "UTF-8")
}

ParseResults(resp) {
    global results, selIdx, state, userText, srcCode, u
    if !RegExMatch(resp, '"content"\s*:\s*"((?:\\.|[^"\\])*)"', &m) {
        ShowError("响应解析失败")
        return
    }
    content := JsonUnescape(m[1])
    results := [{label: SrcLabel() " (原文)", text: userText}]
    cnt := 0
    for i, L in cfg.langsObj {
        if (L.code = srcCode)
            continue
        if (cnt >= MAX_TARGETS)
            break
        if (RegExMatch(content, '"' L.code '"\s*:\s*"((?:\\.|[^"\\])*)"', &mm))
            results.Push({label: L.label, text: JsonUnescape(mm[1])})
        else
            results.Push({label: L.label, text: u.parseFail})
        cnt++
    }
    state := "results"
    selIdx := (results.Length >= 2) ? 2 : 1    ; 默认高亮第一个译语种
    RenderResults()
}

RenderResults() {
    global results, selIdx, statusCtrl, resCtrls, theme, u
    for i, r in results {
        c := resCtrls[i]
        disp := TruncDisp(r.text, 44)   ; 按显示宽度截断：CJK 全角算 2，防止换行挤爆窗口
        mark := (i = selIdx) ? " ▶ " : "    "
        c.Text := mark i ". " r.label ":  " disp
        c.Opt((i = selIdx) ? "Background" theme.selBg " c" theme.selFg : "Background" theme.rowBg " c" theme.fg)
        c.Visible := true
    }
    j := results.Length + 1
    while (j <= resCtrls.Length) {
        resCtrls[j].Visible := false
        j++
    }
    statusCtrl.Text := u.resultHint
    statusCtrl.Opt("c" theme.status)
}

ShowError(msg) {
    global state, editBox, statusCtrl
    dbg("ShowError: " msg)
    state := "input"
    editBox.Opt("-Disabled")
    editBox.Focus()
    statusCtrl.Text := msg "（回车重试 · Esc 取消）"
    statusCtrl.Opt("cFF6666")
}

;------------------------- 选择与写回 -------------------------
OnUp(*) {
    global state, selIdx, results
    if (state != "results")
        return
    selIdx := (selIdx > 1) ? selIdx - 1 : results.Length
    RenderResults()
}

OnDown(*) {
    global state, selIdx, results
    if (state != "results")
        return
    selIdx := (selIdx < results.Length) ? selIdx + 1 : 1
    RenderResults()
}

NumSel(n, *) {
    global state, results
    if (state != "results" || n > results.Length)
        return
    SelectResult(n)
}

SelectResult(i) {
    global results, origHwnd
    sel := results[i].text
    dbg("SelectResult idx=" i " 原窗口hwnd=" origHwnd)
    others := []
    for j, r in results
        if (j != i)
            others.Push(r.text)
    CloseGui(false)
    ; 防御回退：OpenPopup 时没记录到原窗口 → 浮窗隐藏后系统自动把焦点归还前一窗口，重新取
    if (!origHwnd || !WinExist("ahk_id " origHwnd)) {
        Sleep 150
        alt := WinExist("A")
        dbg("origHwnd 回退 → 重新取活动窗口: " alt)
        if (alt)
            origHwnd := alt
    }
    ; 选中项写入剪贴板
    A_Clipboard := sel
    Sleep 120
    dbg("剪贴板已写入: " SubStr(sel, 1, 60))
    ; 焦点还原 + 粘贴
    pasted := false
    if (origHwnd && WinExist("ahk_id " origHwnd)) {
        WinActivate("ahk_id " origHwnd)
        if (WinWaitActive("ahk_id " origHwnd,, 0.8)) {
            Sleep 150
            Send "{BS 3}"                   ; 先收回触发用的 3 连空格（此刻焦点已确认，无竞态）
            Sleep 40
            Send "^v"
            pasted := true
            dbg("粘贴完成")
        } else {
            dbg("焦点还原失败")
        }
    } else {
        dbg("原窗口不存在 hwnd=" origHwnd)
    }
    if (!pasted)
        ShowBrandedTip("PolyInput", "译文已在剪贴板，请手动 Ctrl+V")
    ; 其余语种逐条写入 → 自动进入 Win+V 剪贴板历史
    for t in others {
        Sleep 300
        A_Clipboard := t
    }
}

;------------------------- JSON 工具 -------------------------
; 按显示宽度截断：全角（CJK/假名/全角标点）算 2，半角算 1，超出预算加省略号
TruncDisp(s, budget) {
    out := "", w := 0
    for _, ch in StrSplit(s) {
        cw := (Ord(ch) >= 0x2E80) ? 2 : 1
        if (w + cw > budget)
            return out "…"
        out .= ch, w += cw
    }
    return s
}

JsonEsc(s) {
    s := StrReplace(s, '\', '\\')
    s := StrReplace(s, '"', '\' . '"')
    s := StrReplace(s, "`n", "\n")
    s := StrReplace(s, "`r", "")
    s := StrReplace(s, "`t", "\t")
    return s
}

JsonUnescape(s) {
    out := ""
    i := 1
    len := StrLen(s)
    while (i <= len) {
        c := SubStr(s, i, 1)
        if (c = "\") {
            n := SubStr(s, i + 1, 1)
            switch n {
                case "n": out .= "`n", i += 2
                case "t": out .= "`t", i += 2
                case '"': out .= '"',  i += 2
                case "\": out .= "\",  i += 2
                case "/": out .= "/",  i += 2
                case "u":
                    hex := SubStr(s, i + 2, 4)
                    try out .= Chr("0x" hex)
                    i += 6
                default:  out .= n, i += 2
            }
        } else {
            out .= c
            i += 1
        }
    }
    return out
}

;------------------------- 托盘 -------------------------
global trigMenuName := u.trigOn
global setGui := 0
if FileExist(A_ScriptDir "\PolyInput.ico")
    TraySetIcon(A_ScriptDir "\PolyInput.ico")   ; 自定义托盘图标，替换 AHK 默认图标
A_TrayMenu.Delete()
A_TrayMenu.Add(trigMenuName, ToggleTrig)
A_TrayMenu.Add()
A_TrayMenu.Add(u.settings, ShowSettings)
A_TrayMenu.Add()
A_TrayMenu.Add(u.log, (*) => Run('notepad.exe "' A_ScriptDir '\PolyInput-debug.log"'))
A_TrayMenu.Add()
A_TrayMenu.Add(u.exit, (*) => ExitApp())
A_IconTip := "PolyInput"
A_TrayMenu.Default := u.settings      ; 单击托盘图标 = 打开设置（避免误入 AHK 调试视图）
ShowBrandedTip("PolyInput", u.traytip)

;------------------------- 品牌提示窗 -------------------------
; 替代系统 TrayTip：系统通知的来源名"AutoHotkey 64-bit"和绿色 H 图标由发出通知的 exe 决定，无法自定义；
; 自绘窗口可完整控制图标/标题/配色，且不抢焦点
; 按 DPI 精确测量文本在指定宽度下的渲染高度（含中文行高、换行；DrawText DT_CALCRECT）
MeasureTextH(str, ptSize, fontName, wLogical) {
    scale := A_ScreenDPI / 96
    hdc := DllCall("user32\GetDC", "ptr", 0, "ptr")
    hFont := DllCall("gdi32\CreateFontW"
        , "int", -Round(ptSize * A_ScreenDPI / 72)   ; 字高（物理px，负值=字符高度）
        , "int", 0, "int", 0, "int", 0, "int", 400   ; 宽/倾斜/方向/常规字重
        , "int", 0, "int", 0, "int", 0, "int", 1     ; 斜体/下划线/删除线/默认字符集
        , "int", 0, "int", 0, "int", 4, "int", 0     ; 输出/裁剪精度/清晰化质量
        , "str", fontName, "ptr")
    hOld := DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", hFont, "ptr")
    rc := Buffer(16, 0)
    NumPut("int", Round(wLogical * scale), rc, 8)     ; 以物理宽度做换行测量
    DllCall("user32\DrawTextW", "ptr", hdc, "str", str, "int", -1, "ptr", rc, "uint", 0xC10)   ; DT_WORDBREAK|DT_NOPREFIX|DT_CALCRECT
    hPx := NumGet(rc, 12, "int")
    DllCall("gdi32\SelectObject", "ptr", hdc, "ptr", hOld)
    DllCall("gdi32\DeleteObject", "ptr", hFont)
    DllCall("user32\ReleaseDC", "ptr", 0, "ptr", hdc)
    return Ceil(hPx / scale) + 2                      ; 转回逻辑px，+2px 余量防字形裁切
}

ShowBrandedTip(title, text) {
    global theme
    static tipW := 430, pad := 12, gap := 4
    fontUI := "Microsoft YaHei UI"
    wT := tipW - 54 - pad                     ; 文本区宽度：内容起点54(14边距+30图标+10间距)，右侧内边距=12，与左缘对称

    ; 窗口高度 = 文本实测渲染高度 + 上下等量内边距（各12逻辑px），任何缩放比例下文字不裁切
    titleH := MeasureTextH(title, 10, fontUI, wT)
    textH  := MeasureTextH(text, 9, fontUI, wT)
    blockH := titleH + gap + textH
    winH   := pad + Max(blockH, 30) + pad

    tip := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x08000000", "PolyInputTip")   ; WS_EX_NOACTIVATE：永不抢焦点
    tip.BackColor := theme.bg
    tip.MarginX := 0, tip.MarginY := 0
    iconY := pad + (Max(blockH, 30) - 30) // 2     ; 图标相对文字块垂直居中
    if FileExist(A_ScriptDir "\PolyInput.ico")
        tip.Add("Picture", "x14 y" iconY " w30 h30", A_ScriptDir "\PolyInput.ico")
    tip.SetFont("s10 w600 c" theme.header, fontUI)
    tip.Add("Text", "x54 y" pad " w" wT " h" titleH, title)
    tip.SetFont("s9 w400 c" theme.fg, fontUI)
    tip.Add("Text", "x54 y" (pad + titleH + gap) " w" wT " h" textH, text)

    ; 停靠位用 DPI 换算的确定性尺寸计算（GUI 内部坐标按 DPI 缩放、WinMove 是物理像素，
    ; 之前用 WinGetPos 实测宽度存在时机漂移，导致右缘偶发出屏）
    scale := A_ScreenDPI / 96
    wPhys := Round(tipW * scale)
    finalX := A_ScreenWidth - wPhys - 20        ; 停靠位：右侧留 20px 缝隙
    finalY := A_ScreenHeight - 220
    tip.Show("x" A_ScreenWidth " y" finalY " w" tipW " h" winH " NoActivate")

    ; 圆角：Win11 走 DWM 原生平滑圆角；失败(Win10)退回区域裁剪
    hr := 1
    try hr := DllCall("dwmapi\DwmSetWindowAttribute", "ptr", tip.Hwnd, "int", 33, "int*", 2, "int", 4, "int")   ; DWMWA_WINDOW_CORNER_PREFERENCE = DWMWCP_ROUND
    if (hr != 0) {
        hPhys := Round(winH * scale)
        rgn := DllCall("gdi32\CreateRoundRectRgn", "int", 0, "int", 0, "int", wPhys + 1, "int", hPhys + 1, "int", 16, "int", 16, "ptr")
        DllCall("SetWindowRgn", "ptr", tip.Hwnd, "ptr", rgn, "int", true)
    }

    ; 投影：DWM 1px 内缩 → 无边框窗口获得标准窗口阴影，避免"贴屏/切边"感
    m := Buffer(16, 0)
    NumPut("int", 1, m, 0)
    NumPut("int", 1, m, 4)
    NumPut("int", 1, m, 8)
    NumPut("int", 1, m, 12)
    try DllCall("dwmapi\DwmExtendFrameIntoClientArea", "ptr", tip.Hwnd, "ptr", m)

    ; 吸附动画：从屏幕右侧滑入，停靠到位
    Loop 10 {
        x := finalX + (A_ScreenWidth - finalX) * (10 - A_Index) / 10
        WinMove(x, finalY, , , tip)
        Sleep 12
    }
    WinMove(finalX, finalY, , , tip)
    WinGetPos(&gx, &gy, &gw, &gh, tip)
    dbg("TipDocker: ScreenW=" A_ScreenWidth " DPI=" A_ScreenDPI " scale=" scale " wPhys=" wPhys " finalX=" finalX " finalY=" finalY " | 实际 L=" gx " T=" gy " W=" gw " H=" gh)
    SetTimer(() => tip.Destroy(), -4200)
}

; 全局快捷键仅保留三连空格触发；设置/浮窗入口统一走托盘（单击图标 = 设置，右键菜单可选）

ToggleTrig(*) {
    global trigEnabled, trigMenuName, u
    trigEnabled := !trigEnabled
    newName := trigEnabled ? u.trigOn : u.trigOff
    try {
        A_TrayMenu.Rename(trigMenuName, newName)
        dbg("触发开关: " newName)
    } catch as e {
        dbg("托盘菜单更新失败: " e.Message)
    }
    trigMenuName := newName
}

;------------------------- 设置页面 -------------------------
global sRFree := 0, sRLLM := 0, sApi := 0, sKey := 0, sModel := 0, sMail := 0
global sDark := 0, sLight := 0, sCbLangs := 0
global sUiLangs := 0

ShowSettings(*) {
    global setGui, cfg, sRFree, sRLLM, sApi, sKey, sModel, sMail, sDark, sLight, sCbLangs, sUiLangs
    if (setGui) {
        try setGui.Show()
        return
    }
    setGui := Gui("+AlwaysOnTop", u.setWin)
    if FileExist(A_ScriptDir "\PolyInput.ico") {
        try {
            hIconS := LoadPicture(A_ScriptDir "\PolyInput.ico", "Icon1 w16", &tmp1)  ; 标题栏小图标
            hIconB := LoadPicture(A_ScriptDir "\PolyInput.ico", "Icon1 w32", &tmp2)  ; 任务栏大图标
            SendMessage(0x80, 0, hIconS, setGui)   ; WM_SETICON / ICON_SMALL
            SendMessage(0x80, 1, hIconB, setGui)   ; WM_SETICON / ICON_BIG
        }
    }
    setGui.MarginX := 16, setGui.MarginY := 12
    setGui.OnEvent("Close", (*) => 0)

    setGui.SetFont("s10 w600", "Microsoft YaHei UI")
    setGui.Add("Text", "x16", u.secSrc)
    setGui.SetFont("s9 w400")
    sRFree := setGui.Add("Radio", "x16 " (cfg.provider = "mymemory" ? "Checked" : ""), u.srcFree)
    sRLLM  := setGui.Add("Radio", "x+16 " (cfg.provider = "openai" ? "Checked" : ""), u.srcLLM)

    setGui.Add("Text", "x16 w560 h1 +0x10", "")    ; 分隔细线
    setGui.SetFont("s10 w600")
    setGui.Add("Text", "x16", u.secLLM)
    setGui.SetFont("s9 w400")
    setGui.Add("Text", "x16 Section", "API Base:")
    sApi   := setGui.Add("Edit", "ys w430", cfg.apiBase)
    setGui.Add("Text", "x16", "API Key:")
    sKey   := setGui.Add("Edit", "xs w430 Password", cfg.apiKey)
    setGui.Add("Text", "x16", u.lbModel)
    sModel := setGui.Add("Edit", "xs w430", cfg.model)
    setGui.Add("Text", "x16", u.lbMail)
    sMail  := setGui.Add("Edit", "xs w430", cfg.mymemoryEmail)

    setGui.Add("Text", "x16 w560 h1 +0x10", "")
    setGui.SetFont("s10 w600")
    setGui.Add("Text", "x16", u.secTheme)
    setGui.SetFont("s9 w400")
    sDark  := setGui.Add("Radio", "x16 " (cfg.theme != "light" ? "Checked" : ""), u.thDark)
    sLight := setGui.Add("Radio", "x+16 " (cfg.theme = "light" ? "Checked" : ""), u.thLight)

    setGui.Add("Text", "x16 w560 h1 +0x10", "")
    setGui.SetFont("s10 w600")
    setGui.Add("Text", "x16", u.secUiLang)
    setGui.SetFont("s9 w400")
    sUiLangs := Map()
    first := true
    for _, code in ["zh", "ja", "en", "vi"] {
        pos := (first ? "x16 " : "x+16 yp ") (cfg.uiLang = code ? "Checked" : "")
        rb := setGui.Add("Radio", pos, LANG_META[code].label)
        sUiLangs[code] := rb
        first := false
    }

    setGui.Add("Text", "x16 w560 h1 +0x10", "")
    setGui.SetFont("s10 w600")
    setGui.Add("Text", "x16 w560", u.secLangs)
    setGui.SetFont("s9 w400")
    sCbLangs := Map()
    first := true
    for _, code in ["zh", "en", "ja", "vi"] {
        checked := false
        for _, c in cfg.langs
            if (c = code)
                checked := true
        pos := first ? "x16" : "x+16 yp"
        cb := setGui.Add("Checkbox", pos (checked ? " Checked" : ""), LANG_META[code].label)
        sCbLangs[code] := cb
        first := false
    }

    setGui.Add("Text", "x16 w560 h1 +0x10", "")
    btn := setGui.Add("Button", "x16 w560 h34 Default", u.btnSave)
    btn.OnEvent("Click", SaveSettings)

    setGui.SetFont("s8 c8A8F9C")
    setGui.Add("Text", "x16 w560 Center", APP_NAME " v" APP_VER " · " u.author " " APP_AUTHOR)

    setGui.Show("w600")
}

SaveSettings(*) {
    global cfg, sRFree, sRLLM, sApi, sKey, sModel, sMail, sDark, sLight, sCbLangs, sUiLangs, iniPath, u
    cfg.provider := sRLLM.Value ? "openai" : "mymemory"
    cfg.apiBase := Trim(sApi.Value)
    cfg.apiKey := Trim(sKey.Value)
    cfg.model := Trim(sModel.Value)
    cfg.mymemoryEmail := Trim(sMail.Value)
    cfg.theme := sLight.Value ? "light" : "dark"
    for _, code in ["zh", "ja", "en", "vi"] {
        if (sUiLangs[code].Value) {
            cfg.uiLang := code
            break
        }
    }
    langs := []
    for _, code in ["zh", "en", "ja", "vi"]
        if (sCbLangs[code].Value)
            langs.Push(code)
    if (langs.Length = 0) {
        setGui.Opt("+OwnDialogs")
        MsgBox(u.msgEmptyLangs, APP_NAME, "Icon! 4096")
        return
    }
    IniWrite(cfg.provider, iniPath, "general", "provider")
    IniWrite(cfg.mymemoryEmail, iniPath, "general", "email")
    IniWrite(cfg.apiBase, iniPath, "general", "apiBase")
    IniWrite(cfg.apiKey, iniPath, "general", "apiKey")
    IniWrite(cfg.model, iniPath, "general", "model")
    IniWrite(cfg.theme, iniPath, "general", "theme")
    IniWrite(cfg.uiLang, iniPath, "general", "uiLang")
    csv := ""
    for _, c in langs
        csv .= (csv = "" ? "" : ",") c
    IniWrite(csv, iniPath, "general", "langs")
    setGui.Opt("+OwnDialogs")
    MsgBox(u.msgSaved, APP_NAME, "Iconi 4096")
    Reload()
}
