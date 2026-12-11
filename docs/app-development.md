# Making an Area512 app

## Which device

Area512 runs on three devices. Use the one the person names. If they do not
say, ask whether they have the Cardputer, the CardputerZero or the
ESP32-2432S028 (a board with a 2.8 inch touch screen, also called CYD). The
device decides every row below, so use one column for the whole app.

| | Cardputer | ESP32-2432S028 | CardputerZero |
|---|---|---|---|
| Input | its keyboard | touching the screen; see "The 2432S028" | its keyboard; see "The CardputerZero" |
| Screen of the app | 240x135 | 240x135 | 320x170 |
| Ruby memory per app | 100 KB | 80 KB | no fixed limit; see "The CardputerZero" |
| MCP server | `picoruby-ti` | `picoruby-ti-2432s028` | `picoruby-ti-cardputerzero` |
| Examples | `docs/reference/examples/` | `docs/reference/examples-2432s028/` | `docs/reference/examples-cardputerzero/` |
| Emulator for you | `emulator-browser` | `emulator-browser-2432s028` | `emulator-browser-cardputerzero` |
| Emulator for the person | `emulator`, http://localhost:8080 | `emulator-2432s028`, http://localhost:8081 | `emulator-cardputerzero`, http://localhost:8082/?app=<name> |
| Sending | `area512-send apps/<name>` | `area512-send --board 2432s028 apps/<name>` | `send-cardputerzero`; see "Put it on the device" |

The commands below are written for the Cardputer. For the 2432S028, put the
service names of its column in their place, for example
`docker compose exec -T emulator-browser-2432s028 area512 screenshot`.

The CardputerZero is a Linux board, and Area512 runs its apps in another way:
its own classes (`Sprite`, `Display`, `Theme`, `Area512Data`), each app a
program of its own, and no 100 KB memory. Read "The CardputerZero" first. It
says which sections below do not apply.

## The steps

1. Agree on what the app does, in the person's words. See "Talking with the
   person who asked" in `AGENTS.md`. Settle which device it is for: see "Which
   device".
2. Start the tools, once per session:

   ```sh
   docker compose build     # the first time takes several minutes
   docker compose up -d emulator-browser
   ```

   For the 2432S028:

   ```sh
   docker compose build emulator-2432s028 emulator-browser-2432s028 picoruby-ti-mcp-2432s028
   docker compose up -d emulator-browser-2432s028
   ```

   For the CardputerZero:

   ```sh
   docker compose build emulator-cardputerzero emulator-browser-cardputerzero picoruby-ti-mcp-cardputerzero
   docker compose up -d emulator-browser-cardputerzero
   ```

3. Create `apps/<name>/` with `main.manifest` and `.ti-loader.manifest`.
4. Look up what you need: read "Where things are", then the closest example.
   Design the screens to `docs/area512-world.md`.
5. Write the code, checking each method with the MCP.
6. Draw the images, if the app has any. See "Images".
7. Do a light check. See "Check the app".
8. Tell the person how to try it: `docker compose up -d emulator`, then
   http://localhost:8080. For the 2432S028: `docker compose up -d
   emulator-2432s028`, then http://localhost:8081. For the CardputerZero:
   `docker compose up -d emulator-cardputerzero`, then
   http://localhost:8082/?app=<name>.
9. Put it on the device when they ask. See "Put it on the device".

## Where things are

| You need | Look in |
|---|---|
| The world of Area512: look, colors, words, how mistakes are shown | `docs/area512-world.md` |
| Classes and methods, with argument types | the MCP |
| What each API is for | `docs/reference/ruby-api.md` (CardputerZero: "The CardputerZero" below) |
| Screens, lists, menus, dialogs, colors | `docs/reference/widget-api.md` (not on the CardputerZero) |
| A small game: board, keys, drawing | `docs/reference/examples/bomb/` |
| Saving data, many files | `docs/reference/examples/solitair/` |
| A calendar or list tool, dates | `docs/reference/examples/scheduler/` |
| Text entry, documents | `docs/reference/examples/writer/` |
| Every Widget in use | `docs/reference/examples/gallery/` |
| Filer, editor and dot editor keys | `docs/reference/device/*.md` (not on the CardputerZero) |
| A bot and the app it plays | `bots/snake.mjs`, `apps/snake/` |
| 2432S028: touch buttons and taps on a board | `docs/reference/examples-2432s028/bomb/` |
| 2432S028: drawing by dragging | `docs/reference/examples-2432s028/paint/` |
| 2432S028: text entry with the soft keyboard | `docs/reference/examples-2432s028/writer/` |
| 2432S028: saving data, many files | `docs/reference/examples-2432s028/solitair/` |
| 2432S028: a calendar or list tool | `docs/reference/examples-2432s028/scheduler/` |
| CardputerZero: a card game that waits for keys, saving | `docs/reference/examples-cardputerzero/solitair/` |
| CardputerZero: menus, several screens, a race that plays by itself | `docs/reference/examples-cardputerzero/yonku/` |
| CardputerZero: a game drawn every frame | `docs/reference/examples-cardputerzero/freekick/` |

## Check that a method exists

Before you write a call, list the methods of the receiver's class. **If a method
is not in the list, it does not exist.** Never write one from memory.

Use the MCP server of the device: `picoruby-ti` for the Cardputer,
`picoruby-ti-2432s028` for the 2432S028, `picoruby-ti-cardputerzero` for the
CardputerZero. Only the 2432S028's knows `Touch` and the window methods of
`Display`. Only the CardputerZero's knows `Theme` and `Area512Data`, and its
`Sprite` and `Display` are not the Cardputer's.

| picoruby-ti MCP tool | Use |
|---|---|
| `classes(file_path)` | Classes available to that file |
| `methods(file_path, class_name)` | Methods of a class, with signatures |
| `hover(file_path, line, character)` | The signature at a place in your code |
| `completion(file_path, line, character)` | What can follow a `.` at that place |

`file_path` is relative to the project root, like `apps/foo/main.rb`. An absolute
path from your machine is not found: the server runs in a container. `line` and
`character` count from 0.

- Do not use `diagnostic`.
- `methods` also lists what every object inherits. Call it for `"Object"` and
  ignore those names to see what the class itself adds.
- `methods` on a class of your own leaves out each method whose return type it
  cannot work out. Read your own code for those.

Always use the MCP. If its tools are not connected, stop and tell the person;
do not check methods any other way.

## App files

```text
apps/mygame/
├── main.manifest       # the compiled files, in load order
├── .ti-loader.manifest # the same list of .rb files, for the MCP
├── const.rb
├── render.rb
├── main.rb             # ends by starting the app: MyGame.new.run
├── image.h             # optional start screen, shown for 3 seconds
└── ship.a5d            # optional dot image
```

```text
# main.manifest          # .ti-loader.manifest
const.mrb                const.rb
render.mrb               render.rb
main.mrb                 main.rb
```

`main.manifest` loads the listed `.mrb` files top to bottom in one VM, so one class
can be reopened across files. The last file starts the app.

`.ti-loader.manifest` is for the MCP and the device's editor: they read the listed
files first, then the file being edited. Without it they cannot see your own
classes. Both lists keep the same order.

### Split by role

On the CardputerZero, skip this section and the next three ("Memory budget",
"Optimize before you split", "Hand off to another app"): there is no 100 KB
memory and no `Area512.run_next`. Split the files by role all the same, so
that each is easy to read.

Each file is compiled on its own, in the same memory the VM uses: 100 KB on the
Cardputer, 80 KB on the 2432S028. An app grows by adding files to the manifests. Split by role (constants, input,
logic, drawing, saving, `main`) and keep each file the size of the apps that ship
with Area512: their largest is 165 lines with 14 methods, and `solitair` is 11
files. A file far denser than that does not give a compile error: **the device
crashes with "Out of memory"**. The 2432S028 has 20 KB less, so keep its files
and data smaller than the Cardputer's.

### Memory budget

Measured in the Cardputer emulator. Plan with these numbers before you write a
large app; finding them out while building costs hours.

- Every file in the manifest stays loaded for the whole run. Its bytecode, its
  methods and every object the app makes share one memory. About 70 KB of it is
  left for them. Estimate a file's cost as its `.mrb` size plus about 42 bytes
  for each method, block and lambda.
- Optimize first, split only if it is still needed (see "Optimize before you
  split"). Before writing, add up the planned `.mrb` sizes. A game that does
  not fit after the optimization is split at its changes of scene (title,
  the play, the shop, the results), never where a switch of screen would look
  unnatural. Do not force a large game into one app either.
- In a chain of apps, each app loads its own copy of every file it lists. Files
  that every app needs (constants, tables, save and load) are paid for in each
  app, so keep them small.
- Fewer, larger methods cost less than many small ones, and fewer files cost
  less than many tiny ones. `require` costs nothing measurable.
- Long string literals stay in memory. Keep messages short. Keep a large table
  as one packed string and read a row when it is needed.
- Garbage runs out too. Building a long string or array with repeated `+=`, or
  splitting a long text into hundreds of small strings at once, can exhaust the
  memory although the code fits. Append to one string with `<<`, and read
  numbers out of a text in place.
- A long computation fills the memory as it runs, although every file fits:
  a game that simulates many stages, turns or items in one launch can stop
  with "Out of memory" partway. Plan it from the start to run a few steps per
  launch: keep its state in a file under `/data`, and let the app start
  itself again with `Area512.run_next` until it is done (see "Hand off to
  another app"). Each launch starts with the memory empty.
- When "Out of memory" appears, do not search for what fills the memory
  byte by byte: measure the files (`ls -l` of the `.mrb` files and the count
  of methods), then make the code smaller as "Optimize before you split" says.
  Split only if it still does not fit, and only at a change of scene.
- In the emulator, running out of memory may not print "Out of memory": the
  screen stays black and the browser reports `Aborted()`. A black screen right
  after loading means the app does not fit.
- To see how much is left, load the files, then make filler objects until the
  app stops, and count them.

### Optimize before you split

1. **Always optimize first, in every app.** Whether or not the game could be
   split there, make the code of every app as small as it can be before any
   split, and measure the `.mrb` sizes after each step below.
2. **Split only when it still does not fit**, and only where a switch of
   screen looks natural: at a change of scene (title, the play, the shop, the
   results).
3. **Never split where a switch of screen would look unnatural**: inside one
   scene, while the player stays on one screen and acts (a tap, a move, a
   play, a choice in a dialog, a panel over the play). A switch shows the file
   manager for a moment and makes the player wait.
4. **Do not force the game into one app from the start.** When the
   optimized code still does not fit, split it as point 2 says.

The steps of the optimization, in this order:

1. **Content as data, not code.** Many items of one kind (charms, cards,
   enemies, levels, spells) are rows of one packed table string, run by a few
   general methods: an effect is a kind and a number, not a method or a
   `case` branch of its own.
2. **Compute only what the screen needs now.** Work out the result of the
   current selection when it changes; do not compute every possible choice in
   advance.
3. **One copy of each piece of code** in the app: drawing helpers, the button
   row and the rules are written once.
4. **Only what this app uses.** Code of other scenes, debug menus, cheats and
   test drivers stay out of its manifest; tests call the rules without the
   screen (see "Test the logic without the screen").
5. **Fewer, larger methods and files**, short strings, and no long-lived
   arrays of objects where one packed string does.
6. **Simpler content last**: fewer frames of an effect, smaller pictures.

Every app of the game keeps the same window place and the same button row, so
nothing moves when the next scene's app starts.

### Hand off to another app

When the optimized game still does not fit, split it at a change of scene into apps
and switch between them with `Area512.run_next(path)`: when the current app
returns, the file manager runs `path` right away, such as `/home/apps/<name>/battle`.

Put every other app of the game inside the first app's folder, each in a folder
of its own with its own `main.manifest`: `apps/<name>/battle/`. Never put one
next to it as `apps/<name>-battle/`: every folder in `apps/` shows in the file
list as an app of its own, and `area512-send apps/<name>` sends only
`apps/<name>`, so `run_next` finds nothing there and the file manager comes
back. Files that the first app reads, such as tables, are read from the other
apps by their full path, such as `/home/apps/<name>/names.txt`.

The compiler compiles only the `.rb` files right in the folder it is given. Run
it once for each folder: `docker compose run --rm compiler apps/<name>`, then
`docker compose run --rm compiler apps/<name>/battle`.
Pass what the next app needs through a file under `/data` with `SD.write`, and
read it back with `SD.read`. See "Area512" in `docs/reference/ruby-api.md`.

### require

Most built-ins need a `require`:

| Class | `require` |
|---|---|
| `Display`, `Sprite`, `BandedSprite` | `'area512-sprite'` |
| `Widget`, `WidgetList`, `WidgetTextView` | `'area512-widget'` |
| `Dot` | `'area512-dot'` |
| `Touch` (2432S028) | `'area512-touch'` |
| `RNG` | `'rng'` |
| `STDIN.raw`, `getch`, `read_nonblock` | `'io/console'` |
| `GPIO` / `I2C` / `SPI` / `ADC` | `'gpio'` / `'i2c'` / `'spi'` / `'adc'` |
| `Time` | `'time'` |
| `Machine`, `SD`, `File`, `Dir`, `Sandbox` | Loaded already (on the CardputerZero there is no `SD` or `Dir`) |
| `Sprite`, `Display`, `Theme` (CardputerZero) | `'area512-zero-sprite'` |
| `Area512Data` (CardputerZero) | `'area512-zero-data'` |
| `Keyboard` (CardputerZero) | `'area512-zero-keyboard'` |

### The Cardputer

- The screen is 240x135. `Display.width` and `Display.height` give it.
- There is no mouse or touch, and arrow keys need Fn. Prefer `h j k l` or
  `w a s d`, and also accept the bare arrow keys `;` `.` `,` `/`.
- Read keys with `STDIN.getch` inside `STDIN.raw` when the app waits for a key, or
  with `STDIN.raw!` and `STDIN.read_nonblock(1)` in a game that keeps moving. Put
  the terminal back with `STDIN.cooked!` in an `ensure`.
- Draw with `BandedSprite.new(12)` and `while sprite.draw; render; end`: `render`
  runs once per band of the screen and draws everything each time.
- `/` in a Ruby path is the card's data folder. Your app is at
  `/home/apps/<name>`. Save data with `SD.write(path, text)` and `SD.read(path)`
  under `/data`. `File` cannot write.
- Put constants under your class with `unless const_defined?(:NAME)`, as
  `apps/snake/const.rb` does: runs share one VM.

### The 2432S028

What is not listed here is as on the Cardputer: drawing, files, `/data`, one VM.

- The app draws in a 240x135 window, as on the Cardputer: `Display.width` and
  `Display.height` are 240 and 135. The screen around it is 320x240, and the
  file manager's frame stays around the window.
- There is no keyboard. The person touches the screen, so every action needs a
  place to tap: a button, or a spot on the app's own board.
- Put the app's commands in **a column of buttons right of the window**, as every
  app that ships for the 2432S028 does:
  1. Copy `touch_button_column.rb` from `docs/reference/examples-2432s028/bomb/`
     and change its class to yours. Add it to both manifests before the files
     that use it.
  2. At the start of `run`, move the window left so the column fits:
     `Display.move_window(12, Display.read_window_top_without_soft_keyboard)`,
     then `push_touch_button_column(-1)`.
  3. `show_touch_button_column(["FLAG", "NEW", "QUIT"])` draws the buttons, top
     to bottom. `set_touch_button_on(index, true)` lights one, for a mode such as
     FLAG. A label fits 8 letters; the shipped apps use 1 to 5 buttons, and
     `scheduler/touch.rb` shows another set on each screen.
  4. Always have a QUIT button: there is no Esc key.
- Read touches with `read_touch_event` from that file, in the loop where a
  Cardputer app reads keys. It returns `nil` when nothing happened,
  `["BUTTON", index, 0]` for a button, and otherwise the event of `Touch.read`:
  `["TAP", x, y]`, `["DRAG", x, y]` while a finger moves, `["RELEASE", x, y]`
  when it lifts. `x` and `y` are in window coordinates, the ones you draw with.
  Sleep 10 ms with `sleep_ms` between reads. `bomb/io.rb` turns a tap into the
  cell under it, and `paint/io.rb` draws while dragging.
- For typing, `Touch.open_keyboard` shows the soft keyboard below the window
  and moves the window up; `Touch.close_keyboard` hides it. Draw the app again
  after either. The keys arrive on `STDIN`, read with `STDIN.read_nonblock(1)`
  in `STDIN.raw`. `writer/touch.rb` has a `Kbd` button that opens and closes
  it, and `run_with_soft_keyboard`, which keeps it open only around a
  `Widget.input` (`writer/files.rb`).

### The CardputerZero

Area512 on the CardputerZero is a desktop on Linux. Each app is a program of
its own, and its window fills the screen. On the CardputerZero,
`area512-compile-app` compiles the app's `.rb` files in the order of
`main.manifest`, and the launcher starts the program it makes.

- The screen is 320x170. `Display.width` and `Display.height` give it.
- Draw the whole screen into one `Sprite.new(Display.width, Display.height,
  font_size)` and show it with `sprite.push(0, 0)`, once per frame. `font_size`
  is 10 (default), 12, 14, 16 or 24, and the font draws Japanese too. Colors
  are `0xRRGGBB`.
- `Theme.background_color`, `Theme.text_color`, `Theme.select_color` and the
  other methods of `Theme` give the colors the person chose for Area512 on the
  CardputerZero. Draw with them, as the examples do. The emulator has the
  default colors.
- There is no `BandedSprite`, `Widget`, `Dot`, `SD`, `Dir`, `Area512`
  (`Area512.run_next`), dot image or start screen. Check every class with
  `picoruby-ti-cardputerzero`.
- The classes of its own, from the `.rbs` files in `area512-zero-app/sig/`
  (the MCP gives their signatures):

  ```text
  Sprite.new(width, height, font_size = 10, text_scale = 1)
  sprite.fill(color)  .pixel(x, y, color)  .line(x0, y0, x1, y1, color)
  sprite.rect / .fill_rect(x, y, width, height, color)
  sprite.circle / .fill_circle(x, y, radius, color)
  sprite.text(x, y, string, color)   top-left at (x, y)
  sprite.push(x, y, transparent_color = none)   onto the screen
  sprite.width  .height  .delete
  Display.width  Display.height  Display.fill_screen(color)
  Theme.background_color  .outside_color  .border_color  .text_color
       .title_color  .dim_color  .select_color  .warning_color  .ink_color
       .lit_line_color  .lit_line_center_color  .glow_color
  Area512Data.load(name)  Area512Data.save(name, text)
  Keyboard.pressed?(:a)   true while the key is held down
  ```

- Read keys from `STDIN`, as on the Cardputer: `STDIN.getch` after `STDIN.raw!`
  when the app waits for a key, or `STDIN.read_nonblock(1)` in a game that keeps
  moving, with `sleep_ms` between reads. Put the terminal back with
  `STDIN.cooked!` in an `ensure`. The keys arrive as these bytes:

  ```text
  a letter or symbol   itself
  Enter                "\r"
  Tab                  "\t"
  Backspace            "\b"
  Esc                  "\e"
  up down right left   "\e[A" "\e[B" "\e[C" "\e[D"
  Ctrl + a letter      its control byte, such as "\x03" for Ctrl+C
  ```

  Also take `h j k l`, as the examples do. `yonku/key_input.rb` reads both.
- `Keyboard.pressed?(key)` is true while the key is held down, for a game that
  moves while a key is held. `key` is `:a` to `:z`, `:up`, `:down`, `:left`,
  `:right`, `:space`, `:return`, `:escape`, `:tab` or `:backspace`; any other
  raises `ArgumentError`. Keys still send their bytes to `STDIN` too. In the
  emulator only keys pressed on the page are held: `area512 key` sends bytes
  and does not hold a key.
- Make it rich. The CardputerZero has a fast processor and memory to
  spare, so an app for it is held to a higher standard of finish than one
  for the Cardputer. Take great care over motion and detail:
  - Animate every change the player causes: a panel slides or unfolds
    instead of appearing, a cursor or selection glides to its place, a
    success gives a short burst (a flash, a sparkle, a stamp), a mistake
    gives a short shake or an alarm blink. Keep each to 100 to 400 ms so
    that it never slows a person down, and let a key pressed during a
    motion finish it at once.
  - Give the screen life while idle through its working parts only: a soft
    cursor pulse, the lamp of a state that is on, never so much that it
    distracts. Nothing moves or shows that does not stand for a real value
    of the app (section 4 of `docs/area512-world.md`).
  - Finish the details: parts meant to line up share an edge to the
    pixel (the right ends of bars and panels, the tops and heights of parts
    on one bar, the left of text in one column), equal gaps for equal
    relations, the same part drawn the same way on every screen, shadows
    and edges one pixel at a time, aligned columns, numbers in fixed widths, labels that never overlap or get cut
    off, and every state (empty, full, long names, long text) drawn on
    purpose.
  - Redraw at a steady 30 frames or more per second while anything moves,
    and draw only on a change or a motion when nothing moves.
- Give the app a key that quits it, such as `q`. The app ends when its last
  line returns, and its window closes.
- Save with `Area512Data.save(name, text)` and read with
  `Area512Data.load(name)`, which returns `nil` when nothing is saved. `name`
  is a file name without `/`. The CardputerZero keeps it in
  `~/.local/share/<app name>`.
- The VM takes its memory from Linux as any program does, so there is no 100
  KB limit. The board has about 353 MB for everything it runs.
- A Ruby error ends the app and closes its window. Its message is not drawn on
  the screen: in the emulator, read it with `area512 errors`.
- Constants need no `unless const_defined?` guard: no other app shares the VM.
- Run the logic tests of "Test the logic without the screen" with
  `--cardputerzero`: they then run with the CardputerZero's VM settings, and
  `Display.width` and `Display.height` are 320 and 170.

### Python

Write Ruby. The MCP covers only Ruby. In the emulator, a built-in called on a
class with an argument, such as `Display.fill_screen(color)`, raises `TypeError:
argument has wrong type`.

## Images

Not on the CardputerZero: draw there with the shapes and text of `Sprite`.

Run these from the project root. Paths are relative to it.

```sh
docker compose run --rm assets dot apps/mygame/ship.txt apps/mygame/ship.a5d
docker compose run --rm assets dot apps/mygame/rock.png apps/mygame/rock.a5d
docker compose run --rm assets splash title.png apps/mygame/image.h
docker compose run --rm assets preview apps/mygame/ship.a5d screenshots/ship.png
```

### Dot images (`.a5d`)

A dot image has up to 15 colors plus transparent, and an even width. Draw one in a
text file, or use a PNG where transparent pixels stay transparent.

```text
palette
R #E04030
W #FFFFFF
pixels
..RR..
.RWWR.
..RR..
hitbox
......
.xxxx.
......
```

`.` is transparent. The `hitbox` section is optional. Keep only the `.a5d` in
`apps/`: every file there is copied to the card.

```ruby
require 'area512-sprite'
require 'area512-dot'

ship = Dot.load("/home/apps/mygame/ship.a5d")
ship.push(sprite, x, y)                               # on a Sprite or BandedSprite
Dot.overlap?(ship, x, y, rock, rock_x, rock_y)        # do painted dots touch?
Dot.overlap?(ship, x, y, rock, rock_x, rock_y, true)  # do hitboxes touch?
ship.delete
```

`Dot.overlap?` with `true` needs a hitbox in both images. It is false otherwise.
Only 32x32 images open in the device's dot editor.

### Start screen (`image.h`)

`splash` takes a 240x135 PNG and keeps black and white only, so use strong shapes.
The device paints it in the theme's colors and shows it for 3 seconds before the
app starts.

## The emulator

It has the same filer, compiler and Ruby memory as the device. Each command is one
call:

```sh
docker compose exec -T emulator-browser area512 reboot
docker compose exec -T emulator-browser area512 key t
docker compose exec -T emulator-browser area512 type 'cd /home/apps/mygame'
docker compose exec -T emulator-browser area512 key enter
docker compose exec -T emulator-browser area512 screenshot
docker compose exec -T emulator-browser area512 serial
docker compose exec -T emulator-browser area512 errors
docker compose exec -T emulator-browser area512 bot bots/mygame.mjs
```

- `reboot` loads the current `apps/` and empties the card of what the last run
  saved. Do it after each edit.
- `key` taps keys in order: a character, `enter`, `backspace`, `tab`, `space`, `esc`,
  `up`, `down`, `left`, `right`, `fn`, `ctrl`, `shift`, `opt`, `alt`. `+` holds keys
  together: `ctrl+c`.
- `screenshot` saves `screenshots/screen.png`, or the path you give under
  `/workspace/screenshots/`. Open the file and look at it.
- `serial` prints what `puts` wrote. `errors` prints crashes of the emulator.

To compile and run by hand, press `t` from the file list for the terminal:

```text
cd /home/apps/mygame
compile --all
cd ..
run mygame
```

`compile --all` stops at the first error. A Ruby error while an app runs is shown
on the screen.

### The 2432S028 emulator

Run the same commands in `emulator-browser-2432s028`. Coordinates are screen
pixels of the 320x240 screenshot, not window coordinates: take a screenshot and
tap where you see the button.

```sh
docker compose exec -T emulator-browser-2432s028 area512 tap 280 60
docker compose exec -T emulator-browser-2432s028 area512 drag 40 100 200 100
```

- `tap X Y` touches the screen briefly. `drag X1 Y1 X2 Y2` moves a finger from
  one point to the other.
- `type` and `key` send what the soft keyboard would, without drawing it, and
  work also while it is closed. `key` has `enter`, `backspace`, `tab`,
  `space`, `esc`, `up`, `down`, `left`, `right`, characters, and `ctrl+` a key.
  There is no `fn`, `shift`, `opt` or `alt`.
- `key t` in the file list opens the terminal, as tapping `TRM` does.

### The CardputerZero emulator

It runs one app: `area512 run <name>` copies `apps/<name>`, compiles it as
`area512-compile-app` does on the CardputerZero, and runs it. A compile error
and a Ruby error are in `area512 errors`.

```sh
docker compose exec -T emulator-browser-cardputerzero area512 run mygame
docker compose exec -T emulator-browser-cardputerzero area512 key l space
docker compose exec -T emulator-browser-cardputerzero area512 type 'hello'
docker compose exec -T emulator-browser-cardputerzero area512 screenshot
docker compose exec -T emulator-browser-cardputerzero area512 errors
```

- `reboot` runs the same app again with the current `apps/`. `run` and
  `reboot` both empty what the last run saved.
- `key` has `enter`, `backspace`, `tab`, `space`, `esc`, `up`, `down`, `left`,
  `right`, characters, and `ctrl+` a letter. There is no `fn`, `shift`, `opt`
  or `alt`.
- A bot starts the app with `await emulator.runApp('mygame')`, in place of
  `compileAndRunApp`.
- The emulator has no desktop around the app: no launcher and no Mod keys.

### What the emulator does not have

The emulator has no Bluetooth or app images, and `recv` does nothing. Pins keep what you write
to them, and I2C and SPI answer nothing. Timing is not the device's: check speed on
the device.

## Check the app

Unless the person asks for more, a light check is enough:

1. Compile and run the app. `compile --all` must succeed. On the
   CardputerZero, `area512 run <name>` must print nothing and `area512 errors`
   must stay empty.
2. Press the keys of its main action. On the 2432S028, tap its buttons and its
   board instead.
3. Look at one screenshot, and run `area512 errors`.

Stop there and report. Do not play it to the end, repeat runs or write a bot.

## Test deeper with a bot

Only when the person asks for deeper testing, write a bot in `bots/<name>.mjs`. A
bot plays the app the way a person would: it reads the screen, presses keys, and
throws an error when the app misbehaves. `bots/snake.mjs` is a full example.

```js
export default async function run(emulator) {
  await emulator.compileAndRunApp('mygame');   // boot, compile, run

  await emulator.key('j', 'space');            // tap keys
  await emulator.sleep(200);

  const screen = await emulator.readScreen();  // the screen at this moment
  const [red, green, blue] = screen.pixel(120, 60);

  if (red < 200) {
    throw new Error('the cursor did not move');
  }

  await emulator.screenshot('mygame-playing'); // screenshots/mygame-playing.png
}
```

On the 2432S028, `emulator.tap(x, y)` and `emulator.drag(x1, y1, x2, y2)` touch
the screen in screen pixels, and `readScreen` reads the 320x240 screen. Run the
bot in `emulator-browser-2432s028`.

```sh
docker compose exec -T emulator-browser area512 bot bots/mygame.mjs
```

The command fails when the bot throws or the emulator crashed, and then saves
`screenshots/bot-failure.png`. The object also has `type(text)`, `serial()`,
`errors()` and `reboot()`. A bot runs inside the container, fast enough to react to
a game step by step, which separate `area512 key` commands are not.

Check rules and numbers that need many tries with a logic test instead (next
section); a bot checks what the screen shows.

A bot should cover what the person asked to test, check each result on the screen,
and use the colors of your `render`. A panel can hide what is under it, and the
screen can be read in the middle of a redraw.

Never leave `puts`, `print`, `p`, `pp` or `printf` in an app, not for debugging
and not for a bot: what the app prints is drawn on the screen over its window,
and the screen flickers. A bot reads results from the screen, not from `serial()`.

## Test the logic without the screen

Only when the person asks for deeper testing. What the rules and numbers of the
app decide (random setups, odds, physics, what an opponent chooses, difficulty,
scores, which choice pays off over many tries) does not need the screen: run
the app's own code many times in a **logic test** and count. Keep the screen
and the bot for what is drawn, how it moves, and what keys do.

A logic test runs outside the emulator, with PicoRuby built for this machine
from the firmware's own source: the same VM and the same numbers, but no 100 KB
limit and no frames to wait for, so thousands of tries take seconds.

```sh
docker compose build picoruby     # once
docker compose run --rm picoruby apps/mygame tests/mygame/test_rules.rb
docker compose run --rm picoruby --cardputerzero apps/mygame tests/mygame/test_rules.rb   # CardputerZero
```

On the CardputerZero it first prints "warning: already initialized constant."
a few times: `machine` is loaded twice. They do not matter.

It loads, as one program: stand-ins for the device's screen, keyboard, card and
pins (every method does nothing and returns nil), the app's files in the order
of its `main.manifest`, and the test files. The last line of the app's last
file, which starts the app (`MyGame.new.run`), is left out, so the test creates
the object and calls its methods. The app's files are read, never changed.

```ruby
# test_rules.rb
game = MyGame.new
wins = 0
200.times do
  game.new_round
  wins += 1 if game.resolve(:safe) == :win
end
puts "safe wins #{wins}/200"
```

- Never write the app's logic again in a test, and never replace a method the
  test is about: a test of a rewritten copy proves nothing about the app.
- Only the PicoRuby methods exist, as on the device: check them as the guide
  says. An error names a line of the joined program; the run prints which
  lines came from which file.
- It does not find "Out of memory": the screen tests in the emulator do.
- For this to work, keep each rule in a method that takes values and returns
  or stores a result, without drawing, reading keys or waiting. The game loop
  calls these methods and then draws. Creating the app object and setting up
  its state (`MyGame.new`, then the method `run` calls first) must not draw or
  wait either.
- End the app's last file with the one line that starts the app.

## Put it on the device

You do this when the person asks for it. First ask the person to connect the
Cardputer by USB, press `t` in the file list for the terminal, type `recv` and press
Enter. The Cardputer then shows "Receiving over USB. Esc to exit" and waits. Send
only after that.

For the 2432S028, ask the person to connect it by USB, tap `TRM` in the file list,
type `recv` on the soft keyboard and tap `Enter`.

```sh
docker compose run --rm compiler apps/mygame    # writes the .mrb files
docker compose run --rm compiler apps/mygame/battle   # and those of each app inside it
bin/area512-send-linux-amd64 apps/mygame        # sends the folder
bin/area512-send-linux-amd64 --board 2432s028 apps/mygame   # to the 2432S028
```

Run the tool for the computer you are on, outside Docker:

| Computer | Tool |
|---|---|
| Linux | `bin/area512-send-linux-amd64`, `bin/area512-send-linux-arm64` |
| Mac | `bin/area512-send-darwin-arm64`, `bin/area512-send-darwin-amd64` |
| Windows | `bin\area512-send-windows-amd64.exe`, `bin\area512-send-windows-arm64.exe` |

The tool copies the app to `/home/apps/<name>`. If it reports several serial
ports, pass the right one with `--port`. Then tell the person to open `/home/apps`,
select the app and press `R`. On the 2432S028, they select the app's folder and
tap `RUN`.

The person can also send an app by themselves from the emulator page in Chrome or
Edge, under "Send to the device".

### The CardputerZero

The CardputerZero takes apps over the network, with ssh. Area512 must be
installed on it with `make install-cardputerzero` of area512-zero, which also
installs `area512-compile-app` there. Its guide has the person set up ssh with
a key (`ssh-copy-id`).

Ask the person for the user name and the address they log in with, such as
`user@192.168.1.20`. Then:

```sh
docker compose run --rm send-cardputerzero user@192.168.1.20 apps/mygame
```

It copies the app's `.rb` files and `main.manifest` to `~/apps/mygame` on the
CardputerZero, compiles them there, and links the program into `~/.local/bin`.
A compile error is printed here. The computer's `~/.ssh` is used for the
login; without a key, ssh asks for the password. Then tell the person to open
the launcher (Mod+d, Mod is Alt unless they changed it), type the app's name
and press Enter.
