#include "key_input.h"

#include "hal.h"

#include <SDL.h>
#include <pty.h>
#include <stdbool.h>
#include <stdint.h>
#include <unistd.h>

#define ASCII_CONTROL_CHARACTER_MASK 0x1f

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
push_key_bytes_on_key_event(void *user_data, SDL_Event *event) {
  (void)user_data;

  switch (event->type) {
  case SDL_TEXTINPUT:
    // The keys that send a control byte are pushed on SDL_KEYDOWN.
    if ((uint8_t)event->text.text[0] >= ' ')
      push_key_bytes(event->text.text);
    break;
  case SDL_KEYDOWN:
    push_key_bytes_of_pressed_key(&event->key);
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

  SDL_AddEventWatch(push_key_bytes_on_key_event, NULL);

  return true;
}
