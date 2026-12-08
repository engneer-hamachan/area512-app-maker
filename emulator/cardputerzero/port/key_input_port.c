// Takes the place of area512-zero-app's key_input.c: the page turns each key
// into the bytes key_input.c pushes for it, and pushes them here.
#include "hal.h"
#include "key_input.h"

#include <emscripten/emscripten.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

static const char *const KEY_NAMES[] = {
  "a", "b", "c", "d", "e", "f", "g", "h", "i", "j", "k", "l", "m",
  "n", "o", "p", "q", "r", "s", "t", "u", "v", "w", "x", "y", "z",
  "up", "down", "left", "right",
  "space", "return", "escape", "tab", "backspace",
};

#define KEY_NAME_COUNT (sizeof(KEY_NAMES) / sizeof(KEY_NAMES[0]))

static atomic_bool is_key_pressed_by_key_name_index[KEY_NAME_COUNT];

static bool
find_key_name_index_of_key_name(const char *key_name, size_t *key_name_index) {
  for (size_t i = 0; i < KEY_NAME_COUNT; i++) {
    if (strcmp(KEY_NAMES[i], key_name) == 0) {
      *key_name_index = i;
      return true;
    }
  }

  return false;
}

// A key typed while PicoRuby's stdin buffer is full is dropped, as in
// key_input.c.
EMSCRIPTEN_KEEPALIVE void
area512_zero_emulator_push_key_bytes(const char *key_bytes) {
  while (*key_bytes)
    picorb_hal_stdin_push((uint8_t)*key_bytes++);
}

EMSCRIPTEN_KEEPALIVE void
area512_zero_emulator_store_is_key_pressed(
  const char *key_name,
  bool is_key_pressed
) {

  size_t key_name_index;

  if (find_key_name_index_of_key_name(key_name, &key_name_index))
    atomic_store(
      &is_key_pressed_by_key_name_index[key_name_index],
      is_key_pressed
    );
}

bool
zero_app_read_is_key_pressed(const char *key_name, bool *is_key_pressed) {
  size_t key_name_index;

  if (!find_key_name_index_of_key_name(key_name, &key_name_index))
    return false;

  *is_key_pressed =
    atomic_load(&is_key_pressed_by_key_name_index[key_name_index]);

  return true;
}
