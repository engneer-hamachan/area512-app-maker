# area512-zero-app

The runtime of Area512 apps on the CardputerZero, copied from `area512-zero-app/`
of area512-zero (commit `ec140eb`, with its uncommitted `Keyboard`:
`mrbgems/picoruby-area512-zero-keyboard/`, `sig/keyboard.rbs`, `src/key_input.c`
and `src/key_input.h`): `src/`, `mrbgems/` and `sig/`, unchanged.

- `emulator/cardputerzero/` builds `src/` and `mrbgems/` for the browser.
- `docker/picoruby-ti-mcp/Dockerfile.cardputerzero` builds the type checker
  from `sig/`.

When area512-zero changes them, copy them here again.
