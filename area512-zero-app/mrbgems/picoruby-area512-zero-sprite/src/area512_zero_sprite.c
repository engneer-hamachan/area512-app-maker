#include "compositor_theme.h"
#include "display_port.h"

#include <mrubyc.h>

#include <stdbool.h>
#include <stdint.h>

#define DEFAULT_FONT_SIZE 10
#define DEFAULT_TEXT_SCALE 1
#define SUPPORTED_FONT_SIZE_MESSAGE "font size must be 10, 12, 14, 16, or 24"

static ZeroAppSprite *
read_sprite(mrbc_vm *virtual_machine, mrbc_value *values) {
  ZeroAppSprite *sprite = *(ZeroAppSprite **)values[0].instance->data;

  if (sprite == NULL)
    mrbc_raise(virtual_machine, MRBC_CLASS(RuntimeError), "deleted sprite");

  return sprite;
}

static bool
has_argument_count_or_raise(
  mrbc_vm *virtual_machine,
  int argument_count,
  int expected_argument_count
) {

  if (argument_count < expected_argument_count) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      "wrong number of arguments"
    );

    return false;
  }

  return true;
}

static int
read_integer_or_raise(
  mrbc_vm *virtual_machine,
  mrbc_value *values,
  int argument_index
) {

  if (values[argument_index].tt != MRBC_TT_INTEGER) {
    mrbc_raise(virtual_machine, MRBC_CLASS(TypeError), "expected Integer");
    return 0;
  }

  return (int)values[argument_index].i;
}

static uint32_t
read_color_or_raise(
  mrbc_vm *virtual_machine,
  mrbc_value *values,
  int argument_index
) {

  return (uint32_t)read_integer_or_raise(
    virtual_machine,
    values,
    argument_index
  );
}

static void
c_sprite_new(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  if (!has_argument_count_or_raise(virtual_machine, argument_count, 2))
    return;

  int width = read_integer_or_raise(virtual_machine, v, 1);
  int height = read_integer_or_raise(virtual_machine, v, 2);
  int font_size = argument_count >= 3
    ? read_integer_or_raise(virtual_machine, v, 3)
    : DEFAULT_FONT_SIZE;
  int text_scale = argument_count >= 4
    ? read_integer_or_raise(virtual_machine, v, 4)
    : DEFAULT_TEXT_SCALE;

  if (text_scale < 1) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      "text scale must be 1 or more"
    );

    return;
  }

  if (!zero_app_is_sprite_font_size(font_size)) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      SUPPORTED_FONT_SIZE_MESSAGE
    );

    return;
  }

  ZeroAppSprite *sprite =
    zero_app_create_sprite(width, height, font_size, text_scale);

  if (sprite == NULL) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(RuntimeError),
      "failed to allocate sprite"
    );

    return;
  }

  mrbc_value instance =
    mrbc_instance_new(virtual_machine, v->cls, sizeof(ZeroAppSprite *));

  *(ZeroAppSprite **)instance.instance->data = sprite;

  SET_RETURN(instance);
}

static void
c_sprite_delete(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite **stored_sprite = (ZeroAppSprite **)v[0].instance->data;

  if (*stored_sprite) {
    zero_app_delete_sprite(*stored_sprite);
    *stored_sprite = NULL;
  }

  SET_NIL_RETURN();
}

static void
c_sprite_width(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (sprite)
    SET_INT_RETURN(zero_app_read_sprite_width(sprite));
}

static void
c_sprite_height(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (sprite)
    SET_INT_RETURN(zero_app_read_sprite_height(sprite));
}

static void
c_sprite_fill(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 1))
    return;

  zero_app_fill_sprite(sprite, read_color_or_raise(virtual_machine, v, 1));
}

static void
c_sprite_pixel(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 3))
    return;

  zero_app_draw_pixel_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    read_color_or_raise(virtual_machine, v, 3)
  );
}

static void
c_sprite_line(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 5))
    return;

  zero_app_draw_line_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    read_integer_or_raise(virtual_machine, v, 3),
    read_integer_or_raise(virtual_machine, v, 4),
    read_color_or_raise(virtual_machine, v, 5)
  );
}

static void
c_sprite_rect(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 5))
    return;

  zero_app_draw_rect_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    read_integer_or_raise(virtual_machine, v, 3),
    read_integer_or_raise(virtual_machine, v, 4),
    read_color_or_raise(virtual_machine, v, 5)
  );
}

static void
c_sprite_fill_rect(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 5))
    return;

  zero_app_fill_rect_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    read_integer_or_raise(virtual_machine, v, 3),
    read_integer_or_raise(virtual_machine, v, 4),
    read_color_or_raise(virtual_machine, v, 5)
  );
}

static void
c_sprite_circle(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 4))
    return;

  zero_app_draw_circle_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    read_integer_or_raise(virtual_machine, v, 3),
    read_color_or_raise(virtual_machine, v, 4)
  );
}

static void
c_sprite_fill_circle(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 4))
    return;

  zero_app_fill_circle_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    read_integer_or_raise(virtual_machine, v, 3),
    read_color_or_raise(virtual_machine, v, 4)
  );
}

static void
c_sprite_text(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 4))
    return;

  if (v[3].tt != MRBC_TT_STRING) {
    mrbc_raise(virtual_machine, MRBC_CLASS(TypeError), "expected String");
    return;
  }

  zero_app_draw_text_on_sprite(
    sprite,
    read_integer_or_raise(virtual_machine, v, 1),
    read_integer_or_raise(virtual_machine, v, 2),
    (const char *)v[3].string->data,
    read_color_or_raise(virtual_machine, v, 4)
  );
}

static void
c_sprite_push(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  ZeroAppSprite *sprite = read_sprite(virtual_machine, v);

  if (!sprite ||
      !has_argument_count_or_raise(virtual_machine, argument_count, 2))
    return;

  int screen_x = read_integer_or_raise(virtual_machine, v, 1);
  int screen_y = read_integer_or_raise(virtual_machine, v, 2);

  if (argument_count >= 3)
    zero_app_push_sprite_to_display_without_color(
      sprite,
      screen_x,
      screen_y,
      read_color_or_raise(virtual_machine, v, 3)
    );
  else
    zero_app_push_sprite_to_display(sprite, screen_x, screen_y);
}

static void
c_display_width(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  SET_INT_RETURN(zero_app_read_display_width());
}

static void
c_display_height(mrbc_vm *virtual_machine, mrbc_value *v, int argument_count) {
  SET_INT_RETURN(zero_app_read_display_height());
}

static void
c_display_fill_screen(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  if (!has_argument_count_or_raise(virtual_machine, argument_count, 1))
    return;

  zero_app_fill_display(read_color_or_raise(virtual_machine, v, 1));

  SET_NIL_RETURN();
}

static void
c_theme_background_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_BACKGROUND_COLOR));
}

static void
c_theme_outside_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_OUTSIDE_COLOR));
}

static void
c_theme_border_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_BORDER_COLOR));
}

static void
c_theme_text_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_TEXT_COLOR));
}

static void
c_theme_title_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_TITLE_COLOR));
}

static void
c_theme_dim_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_DIM_COLOR));
}

static void
c_theme_select_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_SELECT_COLOR));
}

static void
c_theme_warning_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_WARNING_COLOR));
}

static void
c_theme_ink_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_INK_COLOR));
}

static void
c_theme_lit_line_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_LIT_LINE_COLOR));
}

static void
c_theme_lit_line_center_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(
    zero_app_read_compositor_color(COMPOSITOR_LIT_LINE_CENTER_COLOR)
  );
}

static void
c_theme_glow_color(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  SET_INT_RETURN(zero_app_read_compositor_color(COMPOSITOR_GLOW_COLOR));
}

void
mrbc_area512_zero_sprite_init(mrbc_vm *virtual_machine) {
  mrbc_class *class_Sprite =
    mrbc_define_class(virtual_machine, "Sprite", mrbc_class_object);

  mrbc_define_method(virtual_machine, class_Sprite, "new", c_sprite_new);
  mrbc_define_method(
    virtual_machine,
    class_Sprite,
    "delete",
    c_sprite_delete
  );
  mrbc_define_method(virtual_machine, class_Sprite, "width", c_sprite_width);
  mrbc_define_method(
    virtual_machine,
    class_Sprite,
    "height",
    c_sprite_height
  );
  mrbc_define_method(virtual_machine, class_Sprite, "fill", c_sprite_fill);
  mrbc_define_method(virtual_machine, class_Sprite, "pixel", c_sprite_pixel);
  mrbc_define_method(virtual_machine, class_Sprite, "line", c_sprite_line);
  mrbc_define_method(virtual_machine, class_Sprite, "rect", c_sprite_rect);
  mrbc_define_method(
    virtual_machine,
    class_Sprite,
    "fill_rect",
    c_sprite_fill_rect
  );
  mrbc_define_method(
    virtual_machine,
    class_Sprite,
    "circle",
    c_sprite_circle
  );
  mrbc_define_method(
    virtual_machine,
    class_Sprite,
    "fill_circle",
    c_sprite_fill_circle
  );
  mrbc_define_method(virtual_machine, class_Sprite, "text", c_sprite_text);
  mrbc_define_method(virtual_machine, class_Sprite, "push", c_sprite_push);

  mrbc_class *class_Display =
    mrbc_define_class(virtual_machine, "Display", mrbc_class_object);

  mrbc_define_method(
    virtual_machine,
    class_Display,
    "width",
    c_display_width
  );
  mrbc_define_method(
    virtual_machine,
    class_Display,
    "height",
    c_display_height
  );
  mrbc_define_method(
    virtual_machine,
    class_Display,
    "fill_screen",
    c_display_fill_screen
  );

  mrbc_class *class_Theme =
    mrbc_define_class(virtual_machine, "Theme", mrbc_class_object);

  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "background_color",
    c_theme_background_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "outside_color",
    c_theme_outside_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "border_color",
    c_theme_border_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "text_color",
    c_theme_text_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "title_color",
    c_theme_title_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "dim_color",
    c_theme_dim_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "select_color",
    c_theme_select_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "warning_color",
    c_theme_warning_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "ink_color",
    c_theme_ink_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "lit_line_color",
    c_theme_lit_line_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "lit_line_center_color",
    c_theme_lit_line_center_color
  );
  mrbc_define_method(
    virtual_machine,
    class_Theme,
    "glow_color",
    c_theme_glow_color
  );
}
