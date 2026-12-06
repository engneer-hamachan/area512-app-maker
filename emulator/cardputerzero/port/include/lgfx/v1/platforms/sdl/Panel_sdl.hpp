// Takes the place of M5GFX's Panel_sdl.hpp, so that area512-zero-app's
// display_port.cpp compiles unchanged for the browser. There is no SDL window:
// the page copies this panel's framebuffer to its canvas.
#pragma once

#include <SDL.h>
#include <lgfx/v1/panel/Panel_FrameBufferBase.hpp>

namespace lgfx {
inline namespace v1 {

struct Panel_sdl : public Panel_FrameBufferBase {
  Panel_sdl(void);

  bool init(bool use_reset) override;

  void beginTransaction(void) override;
  void endTransaction(void) override;

  void setWindowTitle(const char *window_title);

  static int setup(void);
  static int loop(void);
  static int close(void);
  static void setShortcutKeymod(SDL_Keymod keymod);
};

}
}
