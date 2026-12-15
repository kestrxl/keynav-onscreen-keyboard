#Requires AutoHotkey v2.0
#SingleInstance Force
; ==============================================================================
;  KeyNav - docked on-screen keyboard driven by arrows, Tab, Enter, Space, F6, Esc
; ------------------------------------------------------------------------------
;  SETTINGS
global KB_MONITOR  := 0         ; 0 = primary monitor, or a monitor number (1, 2...)
global SNIP_DIR    := A_ScriptDir "\snippets"   ; snippet .txt files live here
global AWAY_ACTION := "hide"   ; typing on a real keyboard or clicking elsewhere:
                                ; "pause" = stop navigating (Ctrl+' resumes)
                                ; "hide"  = close the keyboard
global MOUSE_STEP  := 3         ; mouse mode: pixels moved by a single tap
global MOUSE_DELAY := 180       ; ms an arrow is held before gliding starts
global MOUSE_MIN   := 2         ; glide speed at start (pixels per tick)
global MOUSE_MAX   := 30        ; top glide speed (pixels per tick)
global MOUSE_ACCEL := 0.02      ; speed gained per ms of holding
; ------------------------------------------------------------------------------
;  Ctrl+'      show / hide the keyboard (resumes it if paused)
;  Ctrl+Alt+'  sounds on/off (also in tray menu)
;  F6          next mode: Typing > Navigate > Mouse > Snippets (Shift+F6 back)
;  Esc         hide the keyboard (cancels the suggestion list first)
;  TYPING / NAVIGATE / SNIPPETS:
;    Arrows    move between keys; rows wrap through all three columns
;    Tab       cycle columns: main keys > modifiers > mode buttons (Shift+Tab back)
;    Enter / Space   press the selected key
;    Modifiers: select = held for the next action, then released.
;               Select twice in a row = single tap (e.g. Win opens Start).
;    Top row:  abc / 123 / F1-12 page tabs, then the Suggestions bar
;              (Enter opens Windows' suggestion list: Left/Right choose,
;              Enter inserts, Esc or Tab cancels. Needs Settings > Time &
;              language > Typing > "Show text suggestions ... physical keyboard")
;  MOUSE (pointer starts at screen centre):
;    Arrows    move, by tool          Enter / Space   left-click (double on desktop)
;    Menu key or Shift+F10   right-click
;    Tab       tools: Glide > Targets > Scroll > Drag
;  Typing on a real keyboard or clicking outside the keyboard pauses it.
; ==============================================================================
DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")
CoordMode("Mouse", "Screen")
SendMode("Input")
A_MaxHotkeysPerInterval := 1000
A_HotkeyInterval := 0

; ----- Theme (dark) -------------------------------------------------------------
global C := {bg: "1B1B1B", key: "2D2D2D", text: "E8E8E8", sel: "0A64C8", selText: "FFFFFF"
    , held: "9A6400", heldText: "FFFFFF", mod: "252A33", bar: "1F3347"
    , btn: "333333", btnOn: "4B3F8F", status: "A8A8A8"}

; ----- Saved settings -----------------------------------------------------------
global IniFile := A_ScriptDir "\KeyNav.ini"
global SoundsOn := IniRead(IniFile, "Settings", "Sounds", 1) + 0
global Edge := IniRead(IniFile, "Settings", "Edge", "bottom")

; ----- Layouts ------------------------------------------------------------------
; Main keys are laid out on a grid of "units" (12 wide unless set). Gap() adds an
; empty unit to separate groups. The modifier column (left) and mode column
; (right) are added to every row automatically.
TopRow() => [K("abc", "page:abc"), K("123", "page:123"), K("F1-12", "page:fn")
    , K("Suggestions   (Enter opens Windows' suggestion list)", "suggest", 9)]
ModColumn() => [K("Caps", "CapsLock"), K("Shift", "mod:LShift"), K("Ctrl", "mod:LCtrl")
    , K("Alt", "mod:LAlt"), K("Win", "mod:LWin")]
Gap() => K("", "gap", 1)

global LayoutDefs := Map(
    "abc", {units: 12, rows: [TopRow()
        , Cat(Keys("q w e r t y u i o p"), K("Bksp", "Backspace"), K("Bksp word", "^Backspace"))
        , Cat(Keys("a s d f g h j k l '"), K("Enter", "Enter", 2))
        , Cat(Keys("z x c v b n m , . /"), K("Del", "Delete"), K("Tab", "Tab"))
        , [K("Space", "Space", 5), K("-"), K("Home", "Home"), K("←", "Left"), K("→", "Right"), K("End", "End"), K("Esc", "Escape"), K("Menu", "AppsKey")]]},
    "123", {units: 12, rows: [TopRow()
        , Cat(Keys("1 2 3 4 5 6 7 8 9 0"), K("Bksp", "Backspace"), K("Bksp word", "^Backspace"))
        , Cat(Keys("! @ # $ % ^ & * ( )"), K("Enter", "Enter", 2))
        , Keys('`` ~ - _ = + [ ] { } \ |')
        , Cat(K("Space", "Space", 2), Keys('; : " <'), K("Home", "Home"), K("←", "Left"), K("→", "Right"), K("End", "End"), Keys("> ?"))]},
    "fn", {units: 12, rows: [TopRow()
        , Keys("F1 F2 F3 F4 F5 F6 F7 F8 F9 F10 F11 F12")
        , [K("Esc", "Escape"), K("Ins", "Insert"), K("Del", "Delete"), K("PrtSc", "PrintScreen")
            , K("ScrLk", "ScrollLock"), K("Pause", "Pause"), K("NumLk", "NumLock"), K("Menu", "AppsKey")
            , K("Home", "Home"), K("End", "End"), K("PgUp", "PgUp"), K("PgDn", "PgDn")]
        , [K("Vol -", "Volume_Down"), K("Vol +", "Volume_Up"), K("Mute", "Volume_Mute")
            , K("Play", "Media_Play_Pause"), K("Prev", "Media_Prev"), K("Next", "Media_Next")
            , K("Back", "Browser_Back"), K("Fwd", "Browser_Forward"), K("Desktop", "#d")
            , K("Task view", "#Tab"), K("Explorer", "#e"), K("Settings", "#i")]
        , [K("Space", "Space", 4), K("Tab", "Tab"), K("Enter", "Enter"), K("Home", "Home"), K("←", "Left")
            , K("→", "Right"), K("End", "End"), K("Bksp", "Backspace"), K("Esc", "Escape")]]},
    "nav", {units: 16, rows: [
          [K("Home", "Home", 2), K("↑", "Up", 2), K("End", "End", 2), Gap()
            , K("Undo", "^z", 2), K("Redo", "^y", 2), Gap()
            , K("Bksp", "Backspace", 2), K("Bksp word", "^Backspace", 2)]
        , [K("←", "Left", 2), K("↓", "Down", 2), K("→", "Right", 2), Gap()
            , K("Cut", "^x", 2), K("Copy", "^c", 2), Gap()
            , K("Del", "Delete", 2), K("Del word", "^Delete", 2)]
        , [K("← word", "^Left", 2), K("PgUp", "PgUp", 2), K("word →", "^Right", 2), Gap()
            , K("Paste", "^v", 2), K("Select all", "^a", 2), Gap()
            , K("Enter", "Enter", 2), K("Tab", "Tab", 2)]
        , [K("Doc top", "^Home", 2), K("PgDn", "PgDn", 2), K("Doc end", "^End", 2), Gap()
            , K("Find", "^f", 2), K("Save", "^s", 2), Gap()
            , K("Esc", "Escape", 2), K("Menu", "AppsKey", 2)]
        , [K("Space", "Space", 6), Gap()
            , K("Prev tab", "^+Tab", 2), K("Next tab", "^Tab", 2), Gap()
            , K("Close tab", "^w", 2), K("Switch app", "!Tab", 2)]]})

global DefaultSend := Map("abc", "g", "123", "5", "fn", "F5", "nav", "Down")
global SelectKeys := Map("Up", 1, "Down", 1, "Left", 1, "Right", 1, "Home", 1, "End", 1, "PgUp", 1, "PgDn", 1)
global CtrlWord := Map("Left", "word", "Right", "word", "Backspace", "word", "Delete", "word"
    , "Up", "paragraph", "Down", "paragraph", "Home", "doc start", "End", "doc end")
global ModNames := Map("LShift", "Shift", "LCtrl", "Ctrl", "LAlt", "Alt", "LWin", "Win")
global ModeOrder := ["typing", "nav", "mouse", "snip"]
global ModeLabels := ["Typing", "Navigate", "Mouse", "Snippets"]
global ModeTitles := Map("typing", "TYPING", "nav", "NAVIGATE", "mouse", "MOUSE", "snip", "SNIPPETS")
global Tools := ["Glide", "Targets", "Scroll", "Drag"]
global MOUSE_HELP := "Arrows: move (tap = small step, hold = glide)`n"
    . "Enter / Space: left-click (double-click on the desktop)`n"
    . "Menu key or Shift+F10: right-click`n"
    . "Tab: next tool     Targets: arrows step through clickable items`n"
    . "F6: next mode     Esc: hide keyboard"

; ----- State --------------------------------------------------------------------
global Visible := false, Paused := false, Mode := "typing", Page := "abc", InSuggest := false
global Cur := "", CurLayout := "", WantCol := 0, LastMain := "", BlockMem := Map()
global Held := Map("LShift", 0, "LCtrl", 0, "LAlt", 0, "LWin", 0)
global Tool := "Glide", Dragging := false, MoveStart := 0, Targets := [], TIdx := 0
global AB_Registered := false
global AB_MSG := DllCall("RegisterWindowMessage", "str", "KeyNavAppBar", "uint")
OnMessage(AB_MSG, AppBarNotify)

; ----- Build the window ---------------------------------------------------------
global GEO := ComputeGeo()
global G := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000000")   ; never takes focus
G.BackColor := C.bg
G.MarginX := 0, G.MarginY := 0
G.SetFont("s" Round(12 * GEO.fontScale) " c" C.text, "Segoe UI")
global Layouts := Map()
BuildLayouts()
global StatusCtrl := G.AddText(Format("x{} y{} w{} h{} +0x280 c{}", GEO.pad, RowY(6)
    , GEO.W - 2 * GEO.pad, GEO.statusH, C.status), "")

; Highlight frame for mouse Targets (click-through, transparent middle)
global Frame := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20 +E0x08000000")
Frame.BackColor := "FFB000"
global FrameHole := Frame.AddText("x0 y0 w10 h10 Background010101")
WinSetTransColor("010101", Frame)

; Watches for real typing (our own keystrokes are ignored)
global Watch := InputHook("V I")
Watch.KeyOpt("{All}", "N")
Watch.KeyOpt("{Up}{Down}{Left}{Right}{Tab}{Enter}{NumpadEnter}{Space}{Esc}{F6}{F10}{AppsKey}"
    . "{LShift}{RShift}{LCtrl}{RCtrl}{LAlt}{RAlt}{LWin}{RWin}{CapsLock}", "-N")
Watch.OnKeyDown := (ih, vk, sc) => Away()

A_TrayMenu.Insert("1&", "Sound feedback", ToggleSounds)
A_TrayMenu.Insert("2&", "Flip dock top/bottom", FlipDock)
A_TrayMenu.Insert("3&", "Open snippets folder", (*) => (FillSnippets(), Run(SNIP_DIR)))
A_TrayMenu.Insert("4&")
if SoundsOn
    A_TrayMenu.Check("Sound feedback")
OnExit((*) => HideKB())

; ----- Hotkeys ------------------------------------------------------------------
^'::ToggleKB()
^!'::ToggleSounds()

global NavKeys := Map(
    "*Up",          (*) => Arrow(0, -1, "Up"),
    "*Down",        (*) => Arrow(0, 1, "Down"),
    "*Left",        (*) => Arrow(-1, 0, "Left"),
    "*Right",       (*) => Arrow(1, 0, "Right"),
    "*Tab",         (*) => TabPressed(GetKeyState("Shift", "P") ? -1 : 1),
    "*Enter",       (*) => Select(),
    "*NumpadEnter", (*) => Select(),
    "*Space",       (*) => Select(),
    "*AppsKey",     (*) => AppsPressed("AppsKey"),
    "$+F10",        (*) => AppsPressed("F10"),
    "*F6",          (*) => NextMode(GetKeyState("Shift", "P") ? -1 : 1),
    "*Esc",         (*) => EscPressed(),
    "~*LButton",    AwayClick,
    "~*RButton",    AwayClick,
    "~*MButton",    AwayClick)
for key, fn in NavKeys
    Hotkey(key, fn, "Off")

SetNavKeys(state) {
    for key in NavKeys
        Hotkey(key, state)
}

; ==============================================================================
;  Layout building
; ==============================================================================
K(label, send := "", w := 1) => {label: label, send: (send = "" ? label : send), w: w}

Keys(str) {
    arr := []
    for s in StrSplit(str, " ")
        arr.Push(K(s))
    return arr
}

Cat(parts*) {
    row := []
    for p in parts
        if (p is Array)
            for k in p
                row.Push(k)
        else
            row.Push(p)
    return row
}

ComputeGeo() {
    MonitorGet(KBMon(), &ml, &mt, &mr, &mb)
    dpi := MonitorDpi(ml + 10, mt + 10)
    s := dpi / 96
    o := {s: s, W: mr - ml, pad: Round(6 * s), gap: Round(4 * s), rowH: Round(50 * s)
        , statusH: Round(24 * s), modW: Round(100 * s), modeW: Round(140 * s)
        , fontScale: dpi / A_ScreenDPI}
    o.mainX := o.pad + o.modW + o.gap
    o.mainW := o.W - o.mainX - o.gap - o.modeW - o.pad
    o.H := o.pad * 2 + 5 * o.rowH + 5 * o.gap + o.statusH
    return o
}

RowY(r) => GEO.pad + (r - 1) * (GEO.rowH + GEO.gap)
UnitW(units) => (GEO.mainW + GEO.gap) / units
KBMon() => KB_MONITOR ? KB_MONITOR : MonitorGetPrimary()

MonitorDpi(x, y) {
    hMon := (A_PtrSize = 8)
        ? DllCall("MonitorFromPoint", "int64", (y << 32) | (x & 0xFFFFFFFF), "uint", 2, "ptr")
        : DllCall("MonitorFromPoint", "int", x, "int", y, "uint", 2, "ptr")
    dx := 96, dy := 96
    try DllCall("Shcore\GetDpiForMonitor", "ptr", hMon, "int", 0, "uint*", &dx, "uint*", &dy)
    return dx
}

BuildLayouts() {
    for name, def in LayoutDefs {
        uw := UnitW(def.units)
        lay := {name: name, rows: [], ctrls: []}
        for r, rowDef in def.rows {
            row := []
            AddKey(lay, row, ModColumn()[r], -1, -1, r, "mods", GEO.pad, GEO.modW)
            x := 0
            for kd in rowDef {
                if (kd.send != "gap")
                    AddKey(lay, row, kd, x, x + kd.w - 1, r, "main"
                        , GEO.mainX + Round(x * uw), Round(kd.w * uw) - GEO.gap)
                x += kd.w
            }
            lay.rows.Push(row)
        }
        AddModeColumn(lay, lay.rows, def.units)
        Layouts[name] := lay
    }
    uw := UnitW(12)
    ; Mouse panel: tool keys, help text, mode column (only mode keys are clickable)
    lay := {name: "mouse", rows: [[], [], [], [], []], ctrls: []}
    for i, t in Tools {
        x := (i - 1) * 3
        AddKey(lay, lay.rows[1], K(t, "tool:" t), x, x + 2, 1, "main"
            , GEO.mainX + Round(x * uw), Round(3 * uw) - GEO.gap)
    }
    help := G.AddText(Format("x{} y{} w{} h{} Hidden +0x80 c{}", GEO.mainX, RowY(2) + GEO.gap
        , GEO.mainW, 3 * GEO.rowH, C.text), MOUSE_HELP)
    lay.ctrls.Push(help)
    AddModeColumn(lay, lay.rows, 12)
    Layouts["mouse"] := lay
    ; Snippets panel: 20 slots filled when the mode opens, plus mode column
    lay := {name: "snip", rows: [], ctrls: [], slots: [], modeRows: [[], [], [], [], []]}
    Loop 5 {
        r := A_Index, tmp := []
        Loop 4 {
            x := (A_Index - 1) * 3
            lay.slots.Push(AddKey(lay, tmp, K(" ", ""), x, x + 2, r, "main"
                , GEO.mainX + Round(x * uw), Round(3 * uw) - GEO.gap))
        }
    }
    AddModeColumn(lay, lay.modeRows, 12)
    Layouts["snip"] := lay
}

AddModeColumn(lay, rowsArr, units) {
    x := GEO.W - GEO.pad - GEO.modeW
    for i, m in ModeOrder
        AddKey(lay, rowsArr[i], K(ModeLabels[i], "mode:" m), units, units, i, "modes", x, GEO.modeW)
    half := (GEO.modeW - GEO.gap) // 2
    AddKey(lay, rowsArr[5], K("Flip dock", "cmd:flip"), units, units, 5, "modes", x, half)
    AddKey(lay, rowsArr[5], K("Hide", "cmd:hide"), units + 1, units + 1, 5, "modes", x + half + GEO.gap, half)
}

AddKey(lay, row, kd, c1, c2, r, block, px, pw) {
    label := StrReplace(StrReplace(StrReplace(StrReplace(kd.label, "←", "◀"), "→", "▶"), "↑", "▲"), "↓", "▼")
    if (StrLen(label) = 1 && IsAlpha(label))
        label := StrUpper(label)                    ; shown as capitals; still types lowercase
    k := {label: label, send: kd.send, c1: c1, c2: c2, r: r, block: block
        , layout: lay.name, show: true}
    k.ctrl := G.AddText(Format("x{} y{} w{} h{} +0x280 Center Hidden Background{}"
        , px, RowY(r), pw, GEO.rowH, C.key), label)
    if (StrLen(label) = 1)                          ; single characters: larger and bold
        k.ctrl.SetFont("s" Round(16 * GEO.fontScale) " Bold")
    else if RegExMatch(label, "[◀▶▲▼]")             ; arrow keys: bold
        k.ctrl.SetFont("Bold")
    k.ctrl.OnEvent("Click", KeyClicked.Bind(k))
    row.Push(k)
    lay.ctrls.Push(k.ctrl)
    return k
}

; ==============================================================================
;  Docking (registers as an "app bar" like the taskbar, so windows make room)
; ==============================================================================
ABData(edgeNum := 0, l := 0, t := 0, r := 0, b := 0) {
    x64 := (A_PtrSize = 8)
    abd := Buffer(x64 ? 48 : 36, 0)
    NumPut("uint", abd.Size, abd, 0)
    NumPut("ptr", G.Hwnd, abd, x64 ? 8 : 4)
    NumPut("uint", AB_MSG, abd, x64 ? 16 : 8)
    NumPut("uint", edgeNum, abd, x64 ? 20 : 12)
    NumPut("int", l, "int", t, "int", r, "int", b, abd, x64 ? 24 : 16)
    return abd
}

AppBarDock() {
    global AB_Registered
    if !AB_Registered {
        DllCall("Shell32\SHAppBarMessage", "uint", 0, "ptr", ABData(), "uptr")   ; ABM_NEW
        AB_Registered := true
    }
    AppBarPos()
}

AppBarPos() {
    static busy := false
    if busy
        return
    busy := true
    MonitorGet(KBMon(), &ml, &mt, &mr, &mb)
    e := (Edge = "top") ? 1 : 3                     ; ABE_TOP / ABE_BOTTOM
    h := GEO.H
    abd := (e = 1) ? ABData(e, ml, mt, mr, mt + h) : ABData(e, ml, mb - h, mr, mb)
    o := (A_PtrSize = 8) ? 24 : 16
    DllCall("Shell32\SHAppBarMessage", "uint", 2, "ptr", abd, "uptr")         ; QUERYPOS
    l := NumGet(abd, o, "int"), t := NumGet(abd, o + 4, "int")
    r := NumGet(abd, o + 8, "int"), b := NumGet(abd, o + 12, "int")
    if (e = 1)
        b := t + h
    else
        t := b - h
    NumPut("int", l, "int", t, "int", r, "int", b, abd, o)
    DllCall("Shell32\SHAppBarMessage", "uint", 3, "ptr", abd, "uptr")         ; SETPOS
    l := NumGet(abd, o, "int"), t := NumGet(abd, o + 4, "int")
    r := NumGet(abd, o + 8, "int"), b := NumGet(abd, o + 12, "int")
    G.Show(Format("NA x{} y{} w{} h{}", l, t, r - l, b - t))
    busy := false
}

AppBarRemove() {
    global AB_Registered
    if AB_Registered {
        DllCall("Shell32\SHAppBarMessage", "uint", 1, "ptr", ABData(), "uptr")   ; ABM_REMOVE
        AB_Registered := false
    }
}

AppBarNotify(wParam, lParam, msg, hwnd) {
    if (wParam = 1 && Visible)                      ; ABN_POSCHANGED
        AppBarPos()
}

FlipDock(*) {
    global Edge
    Edge := (Edge = "top") ? "bottom" : "top"
    IniWrite(Edge, IniFile, "Settings", "Edge")
    if Visible
        AppBarPos()
    Play("mode")
}

; ==============================================================================
;  Show / hide / pause / modes
; ==============================================================================
ToggleKB(*) {
    if !Visible
        ShowKB()
    else if Paused
        ResumeKB()
    else
        HideKB()
}

ShowKB() {
    global Visible, Paused, Mode
    if Visible
        return
    Visible := true, Paused := false
    AppBarDock()
    SetNavKeys("On")
    Watch.Start()
    if (Mode = "mouse")
        Mode := "typing"
    SetMode(Mode)
    Play("on")
}

HideKB() {
    global Visible, Paused, InSuggest
    if !Visible
        return
    StopMouse()
    HideFrame()
    ReleaseAll()
    InSuggest := false
    SetNavKeys("Off")
    Watch.Stop()
    G.Hide()
    AppBarRemove()
    Visible := false, Paused := false
    Play("off")
}

; Real typing or a click outside the keyboard
Away() {
    if (!Visible || Paused)
        return
    if (GetKeyState("Ctrl", "P") || GetKeyState("Alt", "P") || GetKeyState("LWin", "P"))
        return                                      ; a shortcut, e.g. Ctrl+'
    if (AWAY_ACTION = "hide")
        HideKB()
    else
        PauseKB()
}

AwayClick(*) {
    MouseGetPos(, , &win)
    if (win != G.Hwnd)
        Away()
}

PauseKB() {
    global Paused, InSuggest
    Paused := true
    StopMouse()
    HideFrame()
    ReleaseAll()
    InSuggest := false
    SetNavKeys("Off")
    Watch.Stop()
    PaintAll()
    StatusCtrl.Text := "PAUSED  -  Ctrl+' or click a key to resume"
    Play("off")
}

ResumeKB() {
    global Paused
    Paused := false
    SetNavKeys("On")
    Watch.Start()
    PaintAll()
    UpdateStatus()
    Play("on")
}

NextMode(dir) {
    idx := 1
    for i, m in ModeOrder
        if (m = Mode)
            idx := i
    idx := Mod(idx - 1 + dir + ModeOrder.Length, ModeOrder.Length) + 1
    SetMode(ModeOrder[idx])
    Play("mode")
}

SetMode(m) {
    global Mode, InSuggest, Tool
    Critical
    ReleaseAll()
    if (Mode = "mouse" && m != "mouse") {
        StopMouse()
        HideFrame()
    }
    InSuggest := false
    Mode := m
    if (m = "typing") {
        ShowLayout(Page)
        RestoreCur()
    } else if (m = "nav") {
        ShowLayout("nav")
        RestoreCur()
    } else if (m = "snip") {
        FillSnippets()
        ShowLayout("snip")
        RestoreCur()
    } else {
        Tool := "Glide"
        ShowLayout("mouse")
        CenterMouse()
    }
    UpdateStatus()
}

ShowLayout(name) {
    global CurLayout
    if IsObject(CurLayout)
        for c in CurLayout.ctrls
            c.Visible := false
    CurLayout := Layouts[name]
    for c in CurLayout.ctrls
        c.Visible := true
    if (name = "snip")
        for s in CurLayout.slots
            s.ctrl.Visible := s.show
    PaintAll()
}

RestoreCur() {
    global WantCol
    k := BlockMem.Get(CurLayout.name "|main", "")
    if (!IsObject(k) || !k.show)
        k := DefaultKey()
    WantCol := k.c1
    SetCur(k)
}

DefaultKey() {
    if DefaultSend.Has(CurLayout.name)
        for row in CurLayout.rows
            for k in row
                if (k.send = DefaultSend[CurLayout.name])
                    return k
    for row in CurLayout.rows
        for k in row
            if (k.block = "main")
                return k
    return CurLayout.rows[1][1]
}

; ==============================================================================
;  Key handlers (branch on mode)
; ==============================================================================
Arrow(dx, dy, name) {
    if (Mode = "mouse")
        return MouseArrow(dx, dy)
    if InSuggest
        return Send("{Blind}{" name "}")
    Move(dx, dy)
}

TabPressed(dir) {
    if (Mode = "mouse")
        return NextTool(dir)
    if InSuggest {
        Send("{Blind}{Esc}")
        return LeaveSuggest()
    }
    SwitchBlock(dir)
}

Select() {
    if (Mode = "mouse")
        return LeftClick()
    if InSuggest {
        Send("{Blind}{Enter}")
        Play("send")
        return LeaveSuggest()
    }
    DoKey(Cur)
}

AppsPressed(name) {
    if (Mode = "mouse")
        RightClick()
    else
        Send("{Blind}{" name "}")
}

EscPressed() {
    if InSuggest {
        Send("{Blind}{Esc}")
        LeaveSuggest()
    } else
        HideKB()
}

KeyClicked(k, *) {
    if (!Visible || k.layout != CurLayout.name)
        return
    if (Mode = "mouse" && k.block != "modes")
        return
    if Paused
        ResumeKB()
    if (Mode != "mouse")
        SetCur(k)
    DoKey(k)
}

; ==============================================================================
;  Typing / navigation / snippets
; ==============================================================================
SetCur(k) {
    global Cur, LastMain
    old := Cur
    Cur := k
    if (IsObject(old) && old != k)
        Paint(old)
    Paint(k)
    BlockMem[CurLayout.name "|" k.block] := k
    if (k.block = "main" && k.send != "suggest" && SubStr(k.send, 1, 5) != "page:")
        LastMain := k
    UpdateStatus()
}

IndexIn(row, k) {
    for i, x in row
        if (x = k)
            return i
    return 1
}

Move(dx, dy) {
    global WantCol
    Critical
    rows := CurLayout.rows
    if !rows.Length
        return
    wrapped := false
    if dx {
        row := rows[Cur.r]
        i := IndexIn(row, Cur) + dx
        if (i < 1)
            i := row.Length, wrapped := true
        else if (i > row.Length)
            i := 1, wrapped := true
        nk := row[i]
        WantCol := (dx > 0) ? nk.c1 : nk.c2
    } else {
        r := Cur.r
        Loop rows.Length {                          ; skip empty rows
            r += dy
            if (r < 1)
                r := rows.Length, wrapped := true
            else if (r > rows.Length)
                r := 1, wrapped := true
            if rows[r].Length
                break
        }
        nk := ByCol(rows[r], WantCol)
    }
    if wrapped
        Play("wrap")
    SetCur(nk)
}

ByCol(row, col) {
    best := row[1], bestD := 999
    for k in row {
        d := (col < k.c1) ? k.c1 - col : (col > k.c2) ? col - k.c2 : 0
        if (d < bestD)
            best := k, bestD := d
    }
    return best
}

SwitchBlock(dir) {
    global WantCol
    blocks := (CurLayout.name = "snip") ? ["main", "modes"] : ["main", "mods", "modes"]
    idx := 1
    for i, b in blocks
        if (b = Cur.block)
            idx := i
    idx := Mod(idx - 1 + dir + blocks.Length, blocks.Length) + 1
    target := blocks[idx]
    k := BlockMem.Get(CurLayout.name "|" target, "")
    if (!IsObject(k) || !k.show)
        k := FirstInBlock(Cur.r, target)
    if !IsObject(k)
        return
    WantCol := k.c1
    SetCur(k)
    Play("group")
}

FirstInBlock(r, block) {
    for k in CurLayout.rows[r]
        if (k.block = block)
            return k
    for row in CurLayout.rows
        for k in row
            if (k.block = block)
                return k
}

DoKey(k) {
    Critical
    s := k.send
    if (s = "" || SubStr(s, 1, 5) = "tool:")
        return
    if (SubStr(s, 1, 5) = "mode:") {
        SetMode(SubStr(s, 6))
        return Play("mode")
    }
    if (s = "cmd:flip")
        return FlipDock()
    if (s = "cmd:hide")
        return HideKB()
    if (SubStr(s, 1, 4) = "mod:")
        return ToggleHold(SubStr(s, 5))
    if (SubStr(s, 1, 5) = "page:")
        return SwitchPage(SubStr(s, 6))
    if (s = "suggest")
        return EnterSuggest()
    if (SubStr(s, 1, 5) = "snip:")
        return InsertSnippet(SubStr(s, 6))
    if (s = "open:snippets")
        return Run(SNIP_DIR)
    RegExMatch(s, "^([\^+!#]*)(.+)$", &m)          ; fixed modifiers, e.g. ^Backspace
    Send("{Blind}" m[1] "{" m[2] "}")
    Play("send")
    if (m[2] = "CapsLock")
        SetTimer(PaintAll, -100)
    else
        ReleaseAll(false)                           ; modifiers last for one action
    UpdateStatus()
}

ToggleHold(name) {
    Held[name] := !Held[name]
    Send("{Blind}{" name (Held[name] ? " down}" : " up}"))
    Play("mod")
    PaintAll()
    UpdateStatus()
}

; Release held modifiers. mask = true stops a lone Alt/Win release opening menus.
ReleaseAll(mask := true) {
    any := false
    for name, on in Held
        if on
            any := true
    if !any
        return
    if mask
        Send("{Blind}{vkE8}")
    for name, on in Held.Clone()
        if on {
            Send("{Blind}{" name " up}")
            Held[name] := 0
        }
    PaintAll()
}

SwitchPage(p) {
    global Page
    r := Cur.r, blk := Cur.block
    Page := p
    ShowLayout(p)
    row := CurLayout.rows[Min(r, CurLayout.rows.Length)]
    SetCur((blk = "main") ? ByCol(row, WantCol) : FirstInBlock(r, blk))
    Play("group")
}

EnterSuggest() {
    global InSuggest
    InSuggest := true
    Send("{Blind}{Up}")
    Paint(Cur)
    Play("group")
    UpdateStatus()
}

LeaveSuggest() {
    global InSuggest, WantCol
    InSuggest := false
    k := (IsObject(LastMain) && LastMain.layout = CurLayout.name) ? LastMain : DefaultKey()
    WantCol := k.c1
    SetCur(k)
}

FillSnippets() {
    if !DirExist(SNIP_DIR) {
        DirCreate(SNIP_DIR)
        FileAppend("This is an example snippet. Edit or delete me.", SNIP_DIR "\Example.txt", "UTF-8")
    }
    files := []
    Loop Files SNIP_DIR "\*.txt"
        files.Push(A_LoopFileFullPath)
    lay := Layouts["snip"]
    lay.rows := [[], [], [], [], []]
    for idx, slot in lay.slots {
        if (idx <= files.Length) {
            SplitPath(files[idx], , , , &nameNoExt)
            slot.label := nameNoExt, slot.send := "snip:" files[idx]
        } else if (idx = 1) {
            slot.label := "No snippets yet: Enter opens the folder", slot.send := "open:snippets"
        } else
            slot.label := " ", slot.send := ""
        slot.ctrl.Text := slot.label
        slot.show := (slot.send != "")
        if slot.show
            lay.rows[slot.r].Push(slot)
    }
    for r, mrow in lay.modeRows
        for mk in mrow
            lay.rows[r].Push(mk)
}

InsertSnippet(path) {
    text := FileRead(path, "UTF-8")
    saved := ClipboardAll()
    A_Clipboard := ""
    A_Clipboard := text
    if ClipWait(1) {
        Send("^v")
        Sleep(200)
    }
    A_Clipboard := saved
    Play("send")
}

; ==============================================================================
;  Mouse mode
; ==============================================================================
CenterMouse() {
    MonitorGetWorkArea(KBMon(), &l, &t, &r, &b)
    MouseMove((l + r) // 2, (t + b) // 2, 0)
}

MouseArrow(dx, dy) {
    global MoveStart
    if (Tool = "Scroll") {
        Send("{Blind}{" (dy < 0 ? "WheelUp" : dy > 0 ? "WheelDown" : dx < 0 ? "WheelLeft" : "WheelRight") "}")
        return
    }
    if (Tool = "Targets")
        return TargetStep((dx > 0 || dy > 0) ? 1 : -1)
    if MoveStart                                    ; already gliding: ignore key repeat
        return
    MouseMove(dx * MOUSE_STEP, dy * MOUSE_STEP, 0, "R")
    MoveStart := A_TickCount
    SetTimer(MouseTick, 15)
}

MouseTick() {
    global MoveStart
    dx := GetKeyState("Right", "P") - GetKeyState("Left", "P")
    dy := GetKeyState("Down", "P") - GetKeyState("Up", "P")
    if (!dx && !dy) {
        SetTimer(MouseTick, 0)
        MoveStart := 0
        return
    }
    t := A_TickCount - MoveStart
    if (t < MOUSE_DELAY)
        return
    speed := Min(MOUSE_MAX, MOUSE_MIN + (t - MOUSE_DELAY) * MOUSE_ACCEL)
    MouseMove(Round(dx * speed), Round(dy * speed), 0, "R")
}

StopMouse() {
    global Dragging, MoveStart
    SetTimer(MouseTick, 0)
    MoveStart := 0
    if Dragging {
        Send("{Blind}{Click Up}")
        Dragging := false
    }
}

LeftClick() {
    global Dragging
    Critical
    if (Tool = "Drag") {
        Send(Dragging ? "{Blind}{Click Up}" : "{Blind}{Click Down}")
        Dragging := !Dragging
        Play("send")
        UpdateStatus()
        return
    }
    cls := ""
    MouseGetPos(, , &win)
    try cls := WinGetClass(win)
    Send("{Blind}" ((cls = "Progman" || cls = "WorkerW") ? "{Click 2}" : "{Click}"))
    Play("send")
    if (Tool = "Targets")
        SetTimer(RescanTargets, -600)
}

RightClick() {
    Send("{Blind}{Click Right}")
    Play("send")
    if (Tool = "Targets")
        SetTimer(RescanTargets, -600)
}

NextTool(dir) {
    global Tool, Dragging
    Critical
    if Dragging {
        Send("{Blind}{Click Up}")
        Dragging := false
    }
    idx := 1
    for i, t in Tools
        if (t = Tool)
            idx := i
    idx := Mod(idx - 1 + dir + Tools.Length, Tools.Length) + 1
    Tool := Tools[idx]
    HideFrame()
    PaintAll()
    Play("group")
    UpdateStatus()
    if (Tool = "Targets") {
        ScanTargets()
        if Targets.Length
            TargetStep(1)
    }
}

; ----- Targets: step through clickable items (UI Automation) --------------------
ScanTargets() {
    global Targets, TIdx
    StatusCtrl.Text := "Scanning for clickable items..."
    hwnd := WinExist("A")
    if (!hwnd || hwnd = G.Hwnd)
        hwnd := DllCall("GetShellWindow", "ptr")
    try
        Targets := UIA_FindClickables(hwnd)
    catch as e {
        Targets := []
        StatusCtrl.Text := "Couldn't read this window: " e.Message
    }
    TIdx := 0
    if !Targets.Length
        StatusCtrl.Text := "No clickable items found in this window"
}

TargetStep(d) {
    global TIdx
    if !Targets.Length
        ScanTargets()
    if !Targets.Length
        return
    TIdx := Mod(TIdx - 1 + d + Targets.Length, Targets.Length) + 1
    ShowTarget()
}

ShowTarget() {
    t := Targets[TIdx]
    MouseMove((t.l + t.r) // 2, (t.t + t.b) // 2, 0)
    ShowFrame(t.l, t.t, t.r, t.b)
    StatusCtrl.Text := Format("TARGETS {}/{}:  {}      Arrows: next/previous · Enter: click · Menu key: right-click · Tab: next tool"
        , TIdx, Targets.Length, (t.name = "") ? "(unnamed)" : t.name)
}

RescanTargets() {
    global TIdx
    if (Mode != "mouse" || Tool != "Targets" || Paused)
        return
    MouseGetPos(&mx, &my)
    ScanTargets()
    if !Targets.Length {
        HideFrame()
        return
    }
    best := 1, bestD := 1e12
    for i, t in Targets {
        d := ((t.l + t.r) / 2 - mx) ** 2 + ((t.t + t.b) / 2 - my) ** 2
        if (d < bestD)
            best := i, bestD := d
    }
    TIdx := best
    ShowTarget()
}

ShowFrame(l, t, r, b) {
    bw := Max(3, Round(3 * GEO.s))
    FrameHole.Move(bw, bw, r - l, b - t)
    Frame.Show(Format("NA x{} y{} w{} h{}", l - bw, t - bw, r - l + 2 * bw, b - t + 2 * bw))
}

HideFrame() => Frame.Hide()

UIA() {
    static uia := ""
    if !uia
        uia := ComObject("{ff48dba4-60ef-4201-aa87-54103eef594e}", "{30cbe57d-d9d0-452a-ab13-7ac5ac4825ee}")
    return uia
}

UIA_TypeCond(uia, typeId) {
    var := Buffer(24, 0)
    NumPut("ushort", 3, var, 0)                     ; VT_I4
    NumPut("int", typeId, var, 8)
    cond := 0
    if (A_PtrSize = 8)
        ComCall(23, uia, "int", 30003, "ptr", var, "ptr*", &cond)
    else
        ComCall(23, uia, "int", 30003, "int64", NumGet(var, 0, "int64"), "int64", NumGet(var, 8, "int64"), "ptr*", &cond)
    return cond
}

UIA_FindClickables(hwnd) {
    static types := [50000, 50002, 50003, 50004, 50005, 50007, 50011, 50013, 50019, 50024, 50029, 50031]
    uia := UIA()
    cond := 0
    for t in types {
        c := UIA_TypeCond(uia, t)
        if !cond {
            cond := c
            continue
        }
        nc := 0
        ComCall(28, uia, "ptr", cond, "ptr", c, "ptr*", &nc)     ; CreateOrCondition
        ObjRelease(cond), ObjRelease(c)
        cond := nc
    }
    root := 0, arr := 0
    ComCall(6, uia, "ptr", hwnd, "ptr*", &root)                  ; ElementFromHandle
    ComCall(6, root, "int", 4, "ptr", cond, "ptr*", &arr)        ; FindAll, descendants
    ObjRelease(cond), ObjRelease(root)
    if !arr
        return []
    len := 0
    ComCall(3, arr, "int*", &len)
    items := [], list := ""
    rc := Buffer(16)
    Loop Min(len, 400) {
        el := 0
        try {
            ComCall(4, arr, "int", A_Index - 1, "ptr*", &el)
            off := 0, bstr := 0
            ComCall(38, el, "int*", &off)                        ; IsOffscreen
            ComCall(43, el, "ptr", rc)                           ; BoundingRectangle
            ComCall(23, el, "ptr*", &bstr)                       ; Name
            name := bstr ? StrGet(bstr) : ""
            if bstr
                DllCall("OleAut32\SysFreeString", "ptr", bstr)
            l := NumGet(rc, 0, "int"), t := NumGet(rc, 4, "int")
            r := NumGet(rc, 8, "int"), b := NumGet(rc, 12, "int")
            if (!off && r - l >= 3 && b - t >= 3) {
                items.Push({l: l, t: t, r: r, b: b, name: name})
                list .= Format("{:06}{:06}{:05}", (t + 20000) // 12, l + 20000, items.Length) "`n"
            }
        }
        if el
            ObjRelease(el)
    }
    ObjRelease(arr)
    if !items.Length
        return []
    sorted := []
    for line in StrSplit(Sort(RTrim(list, "`n")), "`n")       ; reading order
        sorted.Push(items[Integer(SubStr(line, 13))])
    return sorted
}

; ==============================================================================
;  Painting and feedback
; ==============================================================================
Paint(k) {
    s := k.send
    if (SubStr(s, 1, 5) = "tool:")
        on := !Paused && (s = "tool:" Tool)
    else
        on := !Paused && Mode != "mouse" && (k = Cur)
    if on
        bg := C.sel, fg := C.selText
    else if IsHeld(k)
        bg := C.held, fg := C.heldText
    else if (SubStr(s, 1, 5) = "mode:")
        bg := (s = "mode:" Mode) ? C.btnOn : C.btn, fg := C.text
    else if (SubStr(s, 1, 5) = "page:")
        bg := (s = "page:" Page) ? C.btnOn : C.btn, fg := C.text
    else if (SubStr(s, 1, 4) = "cmd:")
        bg := C.btn, fg := C.text
    else if (k.block = "mods")
        bg := C.mod, fg := C.text
    else if (s = "suggest")
        bg := C.bar, fg := C.text
    else
        bg := C.key, fg := C.text
    if (StrLen(k.label) = 1 && IsAlpha(k.label)) {             ; show capitals when shifted
        t := (Held["LShift"] ^ GetKeyState("CapsLock", "T")) ? StrUpper(k.label) : k.label
        if (k.ctrl.Text != t)
            k.ctrl.Text := t
    }
    k.ctrl.Opt("+Background" bg)
    k.ctrl.SetFont("c" fg)
    k.ctrl.Redraw()
}

IsHeld(k) {
    if (k.send = "CapsLock")
        return GetKeyState("CapsLock", "T")
    if (SubStr(k.send, 1, 4) = "mod:")
        return Held[SubStr(k.send, 5)]
    if (k.send = "suggest")
        return InSuggest
    return false
}

PaintAll(*) {
    if !IsObject(CurLayout)
        return
    for row in CurLayout.rows
        for k in row
            Paint(k)
}

KeyTags(k) {
    if !RegExMatch(k.send, "^[\^+!#]*(.+)$", &m)
        return ""
    base := m[1], tags := ""
    if (Held["LShift"] && SelectKeys.Has(base))
        tags .= " select"
    if (Held["LCtrl"] && CtrlWord.Has(base))
        tags .= " " CtrlWord[base]
    return (tags = "") ? "" : " (" LTrim(tags) ")"
}

ToolHelp() {
    switch Tool {
        case "Glide":   return "Glide: arrows move (hold to speed up) · Enter: click · Menu key: right-click"
        case "Targets": return "Targets: arrows step through clickable items · Enter: click · Menu key: right-click"
        case "Scroll":  return "Scroll: arrows scroll · Enter: click · Menu key: right-click"
        default:        return Dragging ? "Drag: holding - arrows move, Enter drops" : "Drag: Enter grabs, arrows move, Enter drops"
    }
}

UpdateStatus() {
    if Paused
        return
    heldTxt := ""
    for name, on in Held
        if on
            heldTxt .= "     " ModNames[name] " held"
    if (Mode = "mouse")
        txt := "MOUSE · " ToolHelp()
    else if InSuggest
        txt := "SUGGEST · Left/Right: choose · Enter: insert · Esc/Tab: cancel"
    else if IsObject(Cur)
        txt := ModeTitles[Mode] "   [ " Cur.label KeyTags(Cur) " ]"
    else
        txt := ModeTitles[Mode]
    StatusCtrl.Text := txt heldTxt "          F6: next mode · Tab: next column · Esc: hide"
}

Play(kind) {
    static files := Map(
        "send",  A_WinDir "\Media\Windows Navigation Start.wav",
        "wrap",  A_WinDir "\Media\Windows Information Bar.wav",
        "group", A_WinDir "\Media\Windows Menu Command.wav",
        "mod",   A_WinDir "\Media\Speech Disambiguation.wav",
        "mode",  A_WinDir "\Media\Windows Restore.wav",
        "on",    A_WinDir "\Media\Speech On.wav",
        "off",   A_WinDir "\Media\Speech Off.wav")
    if !SoundsOn || !files.Has(kind)
        return
    if FileExist(files[kind])
        try SoundPlay(files[kind])
}

ToggleSounds(*) {
    global SoundsOn
    SoundsOn := !SoundsOn
    IniWrite(SoundsOn, IniFile, "Settings", "Sounds")
    if SoundsOn
        A_TrayMenu.Check("Sound feedback")
    else
        A_TrayMenu.Uncheck("Sound feedback")
}