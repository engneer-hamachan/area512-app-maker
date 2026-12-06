#include "compositor_theme.h"

#include <ctype.h>
#include <limits.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define CONFIG_LINE_SIZE 512
#define RGB_HEX_DIGIT_COUNT 6

typedef struct {
  const char *ini_key;
  uint32_t default_rgb;
} CompositorColorSetting;

// The keys and defaults of Area512Config in src/area512/features/config.rs.
static const CompositorColorSetting
  COMPOSITOR_COLOR_SETTINGS[COMPOSITOR_COLOR_COUNT] = {
    [COMPOSITOR_BACKGROUND_COLOR] = {"background_color", 0x20261f},
    [COMPOSITOR_OUTSIDE_COLOR] = {"outside_color", 0x1f231b},
    [COMPOSITOR_BORDER_COLOR] = {"border_color", 0xffb781},
    [COMPOSITOR_TEXT_COLOR] = {"text_color", 0xffcea6},
    [COMPOSITOR_TITLE_COLOR] = {"title_color", 0xffe9c8},
    [COMPOSITOR_DIM_COLOR] = {"dim_color", 0x695f4a},
    [COMPOSITOR_SELECT_COLOR] = {"select_color", 0xe6aa81},
    [COMPOSITOR_WARNING_COLOR] = {"warning_color", 0xd7927c},
    [COMPOSITOR_INK_COLOR] = {"ink_color", 0x100a04},
    [COMPOSITOR_LIT_LINE_COLOR] = {"lit_line_color", 0xfff6e6},
    [COMPOSITOR_LIT_LINE_CENTER_COLOR] = {"lit_line_center_color", 0x736f68},
    [COMPOSITOR_GLOW_COLOR] = {"glow_color", 0xde0000},
};

static uint32_t s_compositor_rgbs[COMPOSITOR_COLOR_COUNT];

// default_config_path in src/area512/os/linux.rs.
static void
build_compositor_config_path(char *config_path, size_t config_path_size) {
  const char *config_home_path = getenv("XDG_CONFIG_HOME");

  if (config_home_path)
    snprintf(
      config_path,
      config_path_size,
      "%s/area512-hyperland/config.ini",
      config_home_path
    );
  else
    snprintf(
      config_path,
      config_path_size,
      "%s/.config/area512-hyperland/config.ini",
      getenv("HOME")
    );
}

static char *
trim_spaces(char *text) {
  while (isspace((unsigned char)*text))
    text++;

  char *text_end = text + strlen(text);

  while (text_end > text && isspace((unsigned char)text_end[-1]))
    text_end--;

  *text_end = '\0';

  return text;
}

// rgb_of_text in src/hal/gfx/color.rs: 0x or 0X, then six hex digits.
static bool
parse_rgb_text(const char *rgb_text, uint32_t *rgb) {
  if (rgb_text[0] != '0' || (rgb_text[1] != 'x' && rgb_text[1] != 'X'))
    return false;

  const char *hex_digits = rgb_text + 2;

  if (strlen(hex_digits) != RGB_HEX_DIGIT_COUNT)
    return false;

  for (int i = 0; i < RGB_HEX_DIGIT_COUNT; i++) {
    if (!isxdigit((unsigned char)hex_digits[i]))
      return false;
  }

  *rgb = (uint32_t)strtoul(hex_digits, NULL, 16);

  return true;
}

static void
assign_color_of_config_line(char *config_line) {
  char *line = trim_spaces(config_line);

  if (*line == '\0' || *line == '#')
    return;

  char *equal_sign = strchr(line, '=');

  if (!equal_sign)
    return;

  *equal_sign = '\0';

  const char *ini_key = trim_spaces(line);
  const char *value = trim_spaces(equal_sign + 1);

  for (int i = 0; i < COMPOSITOR_COLOR_COUNT; i++) {
    // A value that is not 0xRRGGBB keeps the default: the compositor does not
    // start with such a config.ini.
    if (strcmp(ini_key, COMPOSITOR_COLOR_SETTINGS[i].ini_key) == 0)
      parse_rgb_text(value, &s_compositor_rgbs[i]);
  }
}

void
zero_app_load_compositor_theme(void) {
  for (int i = 0; i < COMPOSITOR_COLOR_COUNT; i++)
    s_compositor_rgbs[i] = COMPOSITOR_COLOR_SETTINGS[i].default_rgb;

  char config_path[PATH_MAX];

  build_compositor_config_path(config_path, sizeof config_path);

  FILE *config_file = fopen(config_path, "r");

  if (!config_file)
    return;

  char config_line[CONFIG_LINE_SIZE];

  while (fgets(config_line, sizeof config_line, config_file))
    assign_color_of_config_line(config_line);

  fclose(config_file);
}

uint32_t
zero_app_read_compositor_color(CompositorColor compositor_color) {
  return s_compositor_rgbs[compositor_color];
}
