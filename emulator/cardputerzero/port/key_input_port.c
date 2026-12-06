// Takes the place of area512-zero-app's key_input.c: the page turns each key
// into the bytes key_input.c pushes for it, and pushes them here.
#include "hal.h"

#include <emscripten/emscripten.h>
#include <stdint.h>

// A key typed while PicoRuby's stdin buffer is full is dropped, as in
// key_input.c.
EMSCRIPTEN_KEEPALIVE void
area512_zero_emulator_push_key_bytes(const char *key_bytes) {
  while (*key_bytes)
    picorb_hal_stdin_push((uint8_t)*key_bytes++);
}
