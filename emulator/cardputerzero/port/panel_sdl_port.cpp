// The panel that display_port.cpp draws on: a framebuffer the page copies to
// its canvas, in place of the CardputerZero's SDL window.
#include "cardputer_zero_screen.h"

#include <lgfx/v1/Bus.hpp>
#include <lgfx/v1/platforms/sdl/Panel_sdl.hpp>

#include <atomic>
#include <emscripten/emscripten.h>
#include <stdint.h>

// display_port.cpp leaves the panel at its default depth, rgb565_2Byte.
static constexpr int PIXEL_BYTE_SIZE = 2;

alignas(4) static uint8_t s_framebuffer
  [CARDPUTER_ZERO_SCREEN_WIDTH * CARDPUTER_ZERO_SCREEN_HEIGHT * PIXEL_BYTE_SIZE];
static uint8_t *s_framebuffer_rows[CARDPUTER_ZERO_SCREEN_HEIGHT];

// Odd while the app draws into the framebuffer, even between drawings. The
// page copies the framebuffer only when the count is even and unchanged, so it
// never shows a drawing half done.
static std::atomic<uint32_t> s_drawing_count{0};

static lgfx::Bus_NULL s_null_bus;

namespace lgfx {
inline namespace v1 {

Panel_sdl::Panel_sdl(void) {
  setBus(&s_null_bus);
}

bool
Panel_sdl::init(bool use_reset) {
  for (int row = 0; row < CARDPUTER_ZERO_SCREEN_HEIGHT; row++)
    s_framebuffer_rows[row] =
      &s_framebuffer[row * CARDPUTER_ZERO_SCREEN_WIDTH * PIXEL_BYTE_SIZE];

  _lines_buffer = s_framebuffer_rows;

  return Panel_FrameBufferBase::init(use_reset);
}

// A drawing starts and ends here: the outermost startWrite and endWrite.
void
Panel_sdl::beginTransaction(void) {
  s_drawing_count.fetch_add(1);
}

void
Panel_sdl::endTransaction(void) {
  s_drawing_count.fetch_add(1);
}

// The page shows no window title.
void
Panel_sdl::setWindowTitle(const char *window_title) {
  (void)window_title;
}

// Panel_sdl's setup, loop and close run the SDL window, which the page
// replaces.
int
Panel_sdl::setup(void) {
  return 0;
}

int
Panel_sdl::loop(void) {
  return 0;
}

int
Panel_sdl::close(void) {
  return 0;
}

// The shortcuts of the SDL window, which the page has none of.
void
Panel_sdl::setShortcutKeymod(SDL_Keymod keymod) {
  (void)keymod;
}

}
}

extern "C" EMSCRIPTEN_KEEPALIVE uint8_t *
area512_emulator_framebuffer(void) {
  return s_framebuffer;
}

extern "C" EMSCRIPTEN_KEEPALIVE uint32_t *
area512_emulator_drawing_count(void) {
  static_assert(sizeof(s_drawing_count) == sizeof(uint32_t));

  return reinterpret_cast<uint32_t *>(&s_drawing_count);
}
