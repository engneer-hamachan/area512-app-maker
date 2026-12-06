#pragma once

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef enum {
  COMPOSITOR_BACKGROUND_COLOR,
  COMPOSITOR_OUTSIDE_COLOR,
  COMPOSITOR_BORDER_COLOR,
  COMPOSITOR_TEXT_COLOR,
  COMPOSITOR_TITLE_COLOR,
  COMPOSITOR_DIM_COLOR,
  COMPOSITOR_SELECT_COLOR,
  COMPOSITOR_WARNING_COLOR,
  COMPOSITOR_INK_COLOR,
  COMPOSITOR_LIT_LINE_COLOR,
  COMPOSITOR_LIT_LINE_CENTER_COLOR,
  COMPOSITOR_GLOW_COLOR,
  COMPOSITOR_COLOR_COUNT,
} CompositorColor;

void zero_app_load_compositor_theme(void);

uint32_t zero_app_read_compositor_color(CompositorColor compositor_color);

#ifdef __cplusplus
}
#endif
