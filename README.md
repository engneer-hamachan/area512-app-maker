![Area512 App Maker](images/main.png)

Ask an AI agent for an app in plain words, and it builds one for
[Area512](https://github.com/engneer-hamachan/area512) on the M5Stack Cardputer,
the CardputerZero or the ESP32-2432S028. It
writes the app, plays it in an emulator to prove that it works, and tells you how
to put it on the device.

Works with Claude Code and Codex. All you need is Docker.

## Start

```sh
git clone <this repository>
cd area512-app-maker
docker compose build
```

The first build takes several minutes. Then open the project in Claude Code or
Codex and ask for an app:

> Make a game where I dodge falling rocks.

Claude Code asks once to approve the project's MCP server. Codex asks to trust the
project, and asks before each `docker` command unless you allow them.

## See an app yourself

```sh
docker compose up -d emulator
```

Open http://localhost:8080. Your apps are in `/home/apps`: press `t` for the
terminal, then:

```text
cd /home/apps/snake
compile --all
cd ..
run snake
```

| On your keyboard | On the Cardputer |
|---|---|
| Arrow keys | Fn + `;` `.` `,` `/` |
| Esc | The `` ` `` key |
| F1 | Fn |
| Win / Cmd | Opt |

After an app changes, press **Reload apps and reboot**. To use another port, set
`AREA512_EMULATOR_PORT`.

For the ESP32-2432S028 touch board:

```sh
docker compose up -d emulator-2432s028
```

Open http://localhost:8081 and click the screen to touch it. To use another port,
set `AREA512_EMULATOR_2432S028_PORT`.

For the CardputerZero:

```sh
docker compose up -d emulator-cardputerzero
```

Open http://localhost:8082, pick an app from the list, then click the screen and
type. After an app changes, press **Reload apps and start again**. To use
another port, set `AREA512_EMULATOR_CARDPUTERZERO_PORT`.

## Put an app on the device

Connect the Cardputer by USB, press `t` in its file list, type `recv` and press
Enter, then ask the agent to put the app on the device. On the ESP32-2432S028, tap
`TRM` in the file list, type `recv` and tap `Enter`. You can also send it
yourself from http://localhost:8080 (2432S028: http://localhost:8081) in Chrome or
Edge, under "Send to the device".

The CardputerZero takes apps over ssh, once Area512 is installed on it with
`make install-cardputerzero` of area512-zero. Tell the agent the user name and
address you log in with, such as `user@192.168.1.20`, and ask it to put the app on
the device. Then open the launcher, type the app's name and press Enter.

## What is here

| Path | What it is |
|---|---|
| `apps/` | The apps |
| `bots/` | Scripts that play each app in the emulator to test it |
| `docs/` | How to build an app, and the Area512 reference, for the agent |
| `emulator/` | The emulator: Area512's firmware sources built for the browser |
| `tools/assets/` | Makes dot images and start screens |
| `tools/device/` | Sends an app to the device over USB |
| `tools/cardputerzero-send/` | Sends an app to the CardputerZero over ssh |
| `area512-zero-app/` | The runtime of CardputerZero apps, from area512-zero, for its emulator and type checker |
| `docker/picoruby-ti-mcp/` | The type checker that tells the agent which methods exist |
