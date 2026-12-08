#include "key_input.h"

#include <mrubyc.h>

#include <stdbool.h>

static void
c_keyboard_pressed(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  if (argument_count != 1) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      "wrong number of arguments"
    );
    return;
  }

  if (v[1].tt != MRBC_TT_SYMBOL) {
    mrbc_raise(virtual_machine, MRBC_CLASS(TypeError), "expected Symbol");
    return;
  }

  const char *key_name = mrbc_symbol_cstr(&v[1]);
  bool is_key_pressed;

  if (!zero_app_read_is_key_pressed(key_name, &is_key_pressed)) {
    mrbc_raisef(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      "%s: no such key",
      key_name
    );
    return;
  }

  SET_BOOL_RETURN(is_key_pressed);
}

void
mrbc_area512_zero_keyboard_init(mrbc_vm *virtual_machine) {
  mrbc_class *class_Keyboard =
    mrbc_define_class(virtual_machine, "Keyboard", mrbc_class_object);

  mrbc_define_method(
    virtual_machine,
    class_Keyboard,
    "pressed?",
    c_keyboard_pressed
  );
}
