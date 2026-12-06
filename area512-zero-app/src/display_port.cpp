#include "display_port.h"

#include "cardputer_zero_screen.h"
#include "compositor_theme.h"

#include <lgfx/v1/LGFXBase.hpp>
#include <lgfx/v1/LGFX_Sprite.hpp>
#include <lgfx/v1/platforms/sdl/Panel_sdl.hpp>

#include <new>

// Panel_sdl rotates the window on r and l, and scales it on 1 to 6, when they
// are typed with exactly these modifiers. With all of them at once, those
// keys reach the app.
static constexpr SDL_Keymod WINDOW_SHORTCUT_KEYMOD =
  (SDL_Keymod)(KMOD_CTRL | KMOD_SHIFT | KMOD_ALT | KMOD_GUI);

static constexpr int SPRITE_COLOR_DEPTH = 16;

static lgfx::v1::LGFX_Device *s_display = nullptr;

static lgfx::v1::LGFX_Sprite *
cast_to_lgfx_sprite(ZeroAppSprite *sprite) {
  return reinterpret_cast<lgfx::v1::LGFX_Sprite *>(sprite);
}

// efontJA, so that full-width glyphs render.
static const lgfx::v1::IFont *
find_font_of_size(int font_size) {
  switch (font_size) {
  case 10:
    return &lgfx::v1::fonts::efontJA_10;
  case 12:
    return &lgfx::v1::fonts::efontJA_12;
  case 14:
    return &lgfx::v1::fonts::efontJA_14;
  case 16:
    return &lgfx::v1::fonts::efontJA_16;
  case 24:
    return &lgfx::v1::fonts::efontJA_24;
  default:
    return nullptr;
  }
}

extern "C" void
zero_app_open_display_window(const char *window_title) {
  // Panel_sdl makes its window without SDL_WINDOW_OPENGL. SDL makes the window
  // again for an OpenGL renderer, and for the OpenGL texture it would show the
  // software renderer's frames on, so the window shows, hides and shows. The
  // software renderer on the X11 window's own framebuffer keeps the first one.
  SDL_SetHint(SDL_HINT_RENDER_DRIVER, "software");
  SDL_SetHint(SDL_HINT_FRAMEBUFFER_ACCELERATION, "0");
  lgfx::Panel_sdl::setup();
  lgfx::Panel_sdl::setShortcutKeymod(WINDOW_SHORTCUT_KEYMOD);

  lgfx::Panel_sdl *panel = new lgfx::Panel_sdl();

  auto panel_config = panel->config();

  panel_config.memory_width = CARDPUTER_ZERO_SCREEN_WIDTH;
  panel_config.panel_width = CARDPUTER_ZERO_SCREEN_WIDTH;
  panel_config.memory_height = CARDPUTER_ZERO_SCREEN_HEIGHT;
  panel_config.panel_height = CARDPUTER_ZERO_SCREEN_HEIGHT;
  panel_config.bus_shared = false;
  panel->config(panel_config);
  panel->setWindowTitle(window_title);

  s_display = new lgfx::v1::LGFX_Device();
  s_display->setPanel(panel);
  s_display->init();
  s_display->fillScreen(
    zero_app_read_compositor_color(COMPOSITOR_BACKGROUND_COLOR)
  );
}

extern "C" bool
zero_app_update_display_window(void) {
  return lgfx::Panel_sdl::loop() == 0;
}

extern "C" void
zero_app_close_display_window(void) {
  lgfx::Panel_sdl::close();
}

extern "C" int
zero_app_read_display_width(void) {
  return (int)s_display->width();
}

extern "C" int
zero_app_read_display_height(void) {
  return (int)s_display->height();
}

extern "C" void
zero_app_fill_display(uint32_t color) {
  s_display->fillScreen(color);
}

extern "C" bool
zero_app_is_sprite_font_size(int font_size) {
  return find_font_of_size(font_size) != nullptr;
}

extern "C" ZeroAppSprite *
zero_app_create_sprite(int width, int height, int font_size, int text_scale) {
  lgfx::v1::LGFX_Sprite *sprite =
    new (std::nothrow) lgfx::v1::LGFX_Sprite(s_display);

  if (sprite == nullptr)
    return nullptr;

  sprite->setColorDepth(SPRITE_COLOR_DEPTH);

  if (sprite->createSprite(width, height) == nullptr) {
    delete sprite;
    return nullptr;
  }

  sprite->setFont(find_font_of_size(font_size));
  sprite->setTextSize(text_scale);
  sprite->setTextDatum(lgfx::v1::textdatum_t::top_left);
  sprite->fillScreen((uint32_t)0x000000);

  return reinterpret_cast<ZeroAppSprite *>(sprite);
}

extern "C" void
zero_app_delete_sprite(ZeroAppSprite *sprite) {
  lgfx::v1::LGFX_Sprite *lgfx_sprite = cast_to_lgfx_sprite(sprite);

  lgfx_sprite->deleteSprite();

  delete lgfx_sprite;
}

extern "C" int
zero_app_read_sprite_width(ZeroAppSprite *sprite) {
  return (int)cast_to_lgfx_sprite(sprite)->width();
}

extern "C" int
zero_app_read_sprite_height(ZeroAppSprite *sprite) {
  return (int)cast_to_lgfx_sprite(sprite)->height();
}

extern "C" void
zero_app_fill_sprite(ZeroAppSprite *sprite, uint32_t color) {
  cast_to_lgfx_sprite(sprite)->fillScreen(color);
}

extern "C" void
zero_app_draw_pixel_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  uint32_t color
) {

  cast_to_lgfx_sprite(sprite)->drawPixel(sprite_x, sprite_y, color);
}

extern "C" void
zero_app_draw_line_on_sprite(
  ZeroAppSprite *sprite,
  int start_sprite_x,
  int start_sprite_y,
  int end_sprite_x,
  int end_sprite_y,
  uint32_t color
) {

  cast_to_lgfx_sprite(sprite)->drawLine(
    start_sprite_x,
    start_sprite_y,
    end_sprite_x,
    end_sprite_y,
    color
  );
}

extern "C" void
zero_app_draw_rect_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  int width,
  int height,
  uint32_t color
) {

  cast_to_lgfx_sprite(sprite)->drawRect(
    sprite_x,
    sprite_y,
    width,
    height,
    color
  );
}

extern "C" void
zero_app_fill_rect_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  int width,
  int height,
  uint32_t color
) {

  cast_to_lgfx_sprite(sprite)->fillRect(
    sprite_x,
    sprite_y,
    width,
    height,
    color
  );
}

extern "C" void
zero_app_draw_circle_on_sprite(
  ZeroAppSprite *sprite,
  int center_sprite_x,
  int center_sprite_y,
  int radius,
  uint32_t color
) {

  cast_to_lgfx_sprite(sprite)->drawCircle(
    center_sprite_x,
    center_sprite_y,
    radius,
    color
  );
}

extern "C" void
zero_app_fill_circle_on_sprite(
  ZeroAppSprite *sprite,
  int center_sprite_x,
  int center_sprite_y,
  int radius,
  uint32_t color
) {

  cast_to_lgfx_sprite(sprite)->fillCircle(
    center_sprite_x,
    center_sprite_y,
    radius,
    color
  );
}

extern "C" void
zero_app_draw_text_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  const char *text,
  uint32_t color
) {

  lgfx::v1::LGFX_Sprite *lgfx_sprite = cast_to_lgfx_sprite(sprite);

  lgfx_sprite->setTextColor(color);
  lgfx_sprite->drawString(text, sprite_x, sprite_y);
}

extern "C" void
zero_app_push_sprite_to_display(
  ZeroAppSprite *sprite,
  int screen_x,
  int screen_y
) {

  cast_to_lgfx_sprite(sprite)->pushSprite(s_display, screen_x, screen_y);
}

extern "C" void
zero_app_push_sprite_to_display_without_color(
  ZeroAppSprite *sprite,
  int screen_x,
  int screen_y,
  uint32_t transparent_color
) {

  cast_to_lgfx_sprite(sprite)->pushSprite(
    s_display,
    screen_x,
    screen_y,
    transparent_color
  );
}
