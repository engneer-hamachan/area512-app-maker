#pragma once

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef struct ZeroAppSprite ZeroAppSprite;

void zero_app_open_display_window(const char *window_title);

// False once the window is closed.
bool zero_app_update_display_window(void);

void zero_app_close_display_window(void);

int zero_app_read_display_width(void);
int zero_app_read_display_height(void);
void zero_app_fill_display(uint32_t color);

bool zero_app_is_sprite_font_size(int font_size);

// Null when the sprite's pixels cannot be allocated.
// Each glyph is drawn text_scale times as wide and tall as the font has it.
ZeroAppSprite *zero_app_create_sprite(
  int width,
  int height,
  int font_size,
  int text_scale
);

void zero_app_delete_sprite(ZeroAppSprite *sprite);
int zero_app_read_sprite_width(ZeroAppSprite *sprite);
int zero_app_read_sprite_height(ZeroAppSprite *sprite);
void zero_app_fill_sprite(ZeroAppSprite *sprite, uint32_t color);

void zero_app_draw_pixel_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  uint32_t color
);

void zero_app_draw_line_on_sprite(
  ZeroAppSprite *sprite,
  int start_sprite_x,
  int start_sprite_y,
  int end_sprite_x,
  int end_sprite_y,
  uint32_t color
);

void zero_app_draw_rect_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  int width,
  int height,
  uint32_t color
);

void zero_app_fill_rect_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  int width,
  int height,
  uint32_t color
);

void zero_app_draw_circle_on_sprite(
  ZeroAppSprite *sprite,
  int center_sprite_x,
  int center_sprite_y,
  int radius,
  uint32_t color
);

void zero_app_fill_circle_on_sprite(
  ZeroAppSprite *sprite,
  int center_sprite_x,
  int center_sprite_y,
  int radius,
  uint32_t color
);

void zero_app_draw_text_on_sprite(
  ZeroAppSprite *sprite,
  int sprite_x,
  int sprite_y,
  const char *text,
  uint32_t color
);

void zero_app_push_sprite_to_display(
  ZeroAppSprite *sprite,
  int screen_x,
  int screen_y
);

// Pixels of transparent_color are left out, so the display keeps its own
// pixels there.
void zero_app_push_sprite_to_display_without_color(
  ZeroAppSprite *sprite,
  int screen_x,
  int screen_y,
  uint32_t transparent_color
);

#ifdef __cplusplus
}
#endif
