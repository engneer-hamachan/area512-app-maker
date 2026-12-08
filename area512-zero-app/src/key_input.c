#include "key_input.h"

#include "hal.h"

#include <SDL.h>
#include <pty.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>

#define ASCII_CONTROL_CHARACTER_MASK 0x1f

typedef struct {
  const char *key_name;
  SDL_Keycode keycode;
} KeyNameAndKeycode;

static const KeyNameAndKeycode KEY_NAMES_AND_KEYCODES[] = {
  {"a", SDLK_a},
  {"b", SDLK_b},
  {"c", SDLK_c},
  {"d", SDLK_d},
  {"e", SDLK_e},
  {"f", SDLK_f},
  {"g", SDLK_g},
  {"h", SDLK_h},
  {"i", SDLK_i},
  {"j", SDLK_j},
  {"k", SDLK_k},
  {"l", SDLK_l},
  {"m", SDLK_m},
  {"n", SDLK_n},
  {"o", SDLK_o},
  {"p", SDLK_p},
  {"q", SDLK_q},
  {"r", SDLK_r},
  {"s", SDLK_s},
  {"t", SDLK_t},
  {"u", SDLK_u},
  {"v", SDLK_v},
  {"w", SDLK_w},
  {"x", SDLK_x},
  {"y", SDLK_y},
  {"z", SDLK_z},
  {"up", SDLK_UP},
  {"down", SDLK_DOWN},
  {"left", SDLK_LEFT},
  {"right", SDLK_RIGHT},
  {"space", SDLK_SPACE},
  {"return", SDLK_RETURN},
  {"escape", SDLK_ESCAPE},
  {"tab", SDLK_TAB},
  {"backspace", SDLK_BACKSPACE},
};

#define KEY_NAME_COUNT \
  (sizeof(KEY_NAMES_AND_KEYCODES) / sizeof(KEY_NAMES_AND_KEYCODES[0]))

static atomic_bool is_key_pressed_by_key_name_index[KEY_NAME_COUNT];

static bool
find_key_name_index_of_keycode(SDL_Keycode keycode, size_t *key_name_index) {
  for (size_t i = 0; i < KEY_NAME_COUNT; i++) {
    if (KEY_NAMES_AND_KEYCODES[i].keycode == keycode) {
      *key_name_index = i;
      return true;
    }
  }

  return false;
}

static bool
find_key_name_index_of_key_name(const char *key_name, size_t *key_name_index) {
  for (size_t i = 0; i < KEY_NAME_COUNT; i++) {
    if (strcmp(KEY_NAMES_AND_KEYCODES[i].key_name, key_name) == 0) {
      *key_name_index = i;
      return true;
    }
  }

  return false;
}

static void
store_is_key_pressed(SDL_Keycode keycode, bool is_key_pressed) {
  size_t key_name_index;

  if (find_key_name_index_of_keycode(keycode, &key_name_index))
    atomic_store(
      &is_key_pressed_by_key_name_index[key_name_index],
      is_key_pressed
    );
}

// A key typed while PicoRuby's stdin buffer is full is dropped.
static void
push_key_bytes(const char *key_bytes) {
  while (*key_bytes)
    picorb_hal_stdin_push((uint8_t)*key_bytes++);
}

static const char *
find_sequence_of_pressed_key(SDL_Keycode keycode) {
  switch (keycode) {
  case SDLK_RETURN:
  case SDLK_KP_ENTER:
    return "\r";
  case SDLK_TAB:
    return "\t";
  case SDLK_BACKSPACE:
    return "\b";
  case SDLK_ESCAPE:
    return "\x1b";
  case SDLK_UP:
    return "\x1b[A";
  case SDLK_DOWN:
    return "\x1b[B";
  case SDLK_RIGHT:
    return "\x1b[C";
  case SDLK_LEFT:
    return "\x1b[D";
  default:
    return NULL;
  }
}

static void
push_key_bytes_of_pressed_key(const SDL_KeyboardEvent *keyboard_event) {
  SDL_Keycode keycode = keyboard_event->keysym.sym;
  const char *key_sequence = find_sequence_of_pressed_key(keycode);

  if (key_sequence) {
    push_key_bytes(key_sequence);
    return;
  }

  if ((keyboard_event->keysym.mod & KMOD_CTRL) && keycode >= SDLK_a &&
      keycode <= SDLK_z)
    picorb_hal_stdin_push((uint8_t)(keycode & ASCII_CONTROL_CHARACTER_MASK));
}

static int SDLCALL
push_key_bytes_and_store_is_key_pressed_on_key_event(
  void *user_data,
  SDL_Event *event
) {

  (void)user_data;

  switch (event->type) {
  case SDL_TEXTINPUT:
    // The keys that send a control byte are pushed on SDL_KEYDOWN.
    if ((uint8_t)event->text.text[0] >= ' ')
      push_key_bytes(event->text.text);
    break;
  case SDL_KEYDOWN:
    store_is_key_pressed(event->key.keysym.sym, true);
    push_key_bytes_of_pressed_key(&event->key);
    break;
  case SDL_KEYUP:
    store_is_key_pressed(event->key.keysym.sym, false);
    break;
  default:
    break;
  }

  // SDL ignores the result of an event watch.
  return 1;
}

// PicoRuby's POSIX port reads fd 0 for keys and sets its terminal modes for
// raw! and cooked!. A terminal nothing is typed into keeps both working while
// the keys come from the window: /dev/null would read as the end of input, a
// pipe has no terminal modes, and the terminal the app may have started from
// would have its modes changed.
bool
zero_app_start_key_input(void) {
  int terminal_master_file_descriptor;
  int terminal_slave_file_descriptor;

  if (openpty(
        &terminal_master_file_descriptor,
        &terminal_slave_file_descriptor,
        NULL,
        NULL,
        NULL
      ) != 0)
    return false;

  // The master stays open: closing it would hang up fd 0.
  if (dup2(terminal_slave_file_descriptor, STDIN_FILENO) < 0)
    return false;

  close(terminal_slave_file_descriptor);

  SDL_AddEventWatch(push_key_bytes_and_store_is_key_pressed_on_key_event, NULL);

  return true;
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
