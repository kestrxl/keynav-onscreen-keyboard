# KeyNav

An AutoHotkey v2 on-screen keyboard that you drive entirely from the keyboard. It docks to the top or bottom of the screen and lets you type, edit text, move the mouse and insert saved snippets using only arrows, Tab, Enter, Space, F6 and Esc.

Single file, no libraries, no admin rights, no internet.

## Requirements

- Windows 10 or 11
- [AutoHotkey v2](https://www.autohotkey.com/)

## Use

1. Run `KB Nav.ahk`.
2. Press **Ctrl + '** to show or hide the keyboard.
3. Use **Arrows** to move between keys and **Enter** or **Space** to press one.
4. Press **F6** to change mode (**Shift + F6** goes back), and **Esc** to hide.

## Modes

- **Typing**: letters, numbers and symbols, and an F1-F12 / media page. Switch pages with the abc / 123 / F1-12 tabs on the top row.
- **Navigate**: cursor and editing keys (word and page jumps, undo, copy, paste, find, save, tab and app switching).
- **Mouse**: the pointer starts at screen centre. Arrows move it, Enter or Space left-clicks, the Menu key or Shift + F10 right-clicks. Tab cycles tools:
  - **Glide**: tap for a small step, hold to speed up.
  - **Targets**: step through the clickable items in the current window.
  - **Scroll**: arrows scroll the wheel.
  - **Drag**: hold the left button while you move.
- **Snippets**: each `.txt` file in the `snippets` folder next to the script becomes a key that pastes its text. The folder and an example are created the first time.

## Keys

- **Tab**: cycle columns (main keys > modifiers > mode buttons). **Shift + Tab** goes back.
- **Modifiers** (Shift, Ctrl, Alt, Win): select once to hold for the next key. Select twice in a row for a single tap (e.g. Win opens Start).
- **Suggestions bar**: Enter opens the Windows text suggestion list. Left/Right choose, Enter inserts, Esc or Tab cancels. Needs Settings > Time & language > Typing > "Show text suggestions when typing on the physical keyboard".
- **Ctrl + Alt + '**: sounds on or off.

Typing on a real keyboard or clicking outside the keyboard hides it (or pauses it; see Settings).

## Tray icon

- **Sound feedback**: turn the sounds on or off.
- **Flip dock top/bottom**: move the keyboard to the other edge of the screen.
- **Open snippets folder**

## Settings

Edit the values at the top of the script:

- `KB_MONITOR`: which monitor to dock on (0 = primary).
- `AWAY_ACTION`: `"hide"` or `"pause"` when you use a real keyboard or click elsewhere.
- `MOUSE_STEP`, `MOUSE_DELAY`, `MOUSE_MIN`, `MOUSE_MAX`, `MOUSE_ACCEL`: mouse speed and glide.

Sound and dock position are saved in `KeyNav.ini` next to the script.
