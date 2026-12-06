---
name: area512-app-maker
description: Build, fix or check an Area512 app in this project, for the M5Stack Cardputer, the CardputerZero or the ESP32-2432S028 touch board, from the request through the emulator to the device. Use for any request to make or change an app or game, to draw its images, to run it in the emulator, or to install it on the device.
---

Read `docs/app-development.md` in the project root and follow it.

Settle the device first, as its "Which device" section says. The device picks the
emulator (`emulator-browser`, `emulator-browser-2432s028` or
`emulator-browser-cardputerzero`), the MCP server (`picoruby-ti`,
`picoruby-ti-2432s028` or `picoruby-ti-cardputerzero`), the examples, the
memory (100 KB, 80 KB or no fixed limit), the input (keys or touch buttons)
and how the app is sent (`area512-send`, `area512-send --board 2432s028` or
`send-cardputerzero`).

The CardputerZero has classes of its own (`Sprite`, `Display`, `Theme`,
`Area512Data`) and runs each app as a program of its own: read "The
CardputerZero" in `docs/app-development.md` before writing for it.

On the Cardputer and the 2432S028, a game of several apps keeps them all in one
folder: the first app is `apps/<name>/`, and every other app is a folder inside
it, such as `apps/<name>/battle/`, started with
`Area512.run_next("/home/apps/<name>/battle")`. Never make `apps/<name>-battle/`
next to it: it shows as a separate app in the file list, it is not sent with
`apps/<name>`, and the hand-off goes back to the file manager. See "Hand off to
another app" in `docs/app-development.md`.
