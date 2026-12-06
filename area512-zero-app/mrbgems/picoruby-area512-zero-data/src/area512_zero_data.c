#include "app_data_directory.h"

#include <mrubyc.h>

#include <errno.h>
#include <limits.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// A data name is a file name of the app's data directory: it cannot reach out
// of the directory.
static bool
is_data_name(const mrbc_value *data_name_value) {
  const char *data_name = mrbc_string_cstr(data_name_value);
  int data_name_size = mrbc_string_size(data_name_value);

  return data_name_size > 0 &&
    strlen(data_name) == (size_t)data_name_size &&
    strchr(data_name, '/') == NULL &&
    strcmp(data_name, ".") != 0 &&
    strcmp(data_name, "..") != 0;
}

// False after raising ArgumentError or IOError.
static bool
build_data_file_path_or_raise(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count,
  int expected_argument_count,
  char *data_file_path
) {

  if (argument_count != expected_argument_count) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      "wrong number of arguments"
    );
    return false;
  }

  if (v[1].tt != MRBC_TT_STRING || !is_data_name(&v[1])) {
    mrbc_raise(
      virtual_machine,
      MRBC_CLASS(ArgumentError),
      "data name must be a file name without /"
    );
    return false;
  }

  if (!zero_app_build_app_data_file_path(
        mrbc_string_cstr(&v[1]),
        data_file_path,
        PATH_MAX
      )) {
    mrbc_raisef(
      virtual_machine,
      MRBC_CLASS(IOError),
      "%s: %s",
      mrbc_string_cstr(&v[1]),
      strerror(errno)
    );
    return false;
  }

  return true;
}

// Area512Data.load(data_name): the text saved under the name, or nil when
// none is.
static void
c_area512_data_load(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  char data_file_path[PATH_MAX];

  if (!build_data_file_path_or_raise(
        virtual_machine,
        v,
        argument_count,
        1,
        data_file_path
      ))
    return;

  FILE *data_file = fopen(data_file_path, "rb");

  if (data_file == NULL) {
    if (errno == ENOENT)
      SET_NIL_RETURN();
    else
      mrbc_raisef(
        virtual_machine,
        MRBC_CLASS(IOError),
        "%s: %s",
        data_file_path,
        strerror(errno)
      );
    return;
  }

  fseek(data_file, 0, SEEK_END);
  long data_byte_size = ftell(data_file);
  fseek(data_file, 0, SEEK_SET);
  char *data_bytes = malloc(data_byte_size > 0 ? data_byte_size : 1);
  size_t read_byte_size =
    data_bytes ? fread(data_bytes, 1, data_byte_size, data_file) : 0;
  bool has_read_whole_file =
    data_bytes && read_byte_size == (size_t)data_byte_size;

  fclose(data_file);

  if (has_read_whole_file) {
    mrbc_value text = mrbc_string_new(
      virtual_machine,
      data_bytes,
      (int)data_byte_size
    );
    SET_RETURN(text);
  } else {
    mrbc_raisef(
      virtual_machine,
      MRBC_CLASS(IOError),
      "%s: cannot read",
      data_file_path
    );
  }

  free(data_bytes);
}

// Area512Data.save(data_name, text): keeps the text under the name, in place
// of what was saved before.
static void
c_area512_data_save(
  mrbc_vm *virtual_machine,
  mrbc_value *v,
  int argument_count
) {

  char data_file_path[PATH_MAX];

  if (!build_data_file_path_or_raise(
        virtual_machine,
        v,
        argument_count,
        2,
        data_file_path
      ))
    return;

  if (v[2].tt != MRBC_TT_STRING) {
    mrbc_raise(virtual_machine, MRBC_CLASS(TypeError), "expected String");
    return;
  }

  FILE *data_file = zero_app_make_app_data_directory()
    ? fopen(data_file_path, "wb")
    : NULL;

  if (data_file == NULL) {
    mrbc_raisef(
      virtual_machine,
      MRBC_CLASS(IOError),
      "%s: %s",
      data_file_path,
      strerror(errno)
    );
    return;
  }

  size_t text_byte_size = mrbc_string_size(&v[2]);
  bool has_written_whole_text =
    fwrite(mrbc_string_cstr(&v[2]), 1, text_byte_size, data_file) ==
      text_byte_size;

  if (fclose(data_file) != 0 || !has_written_whole_text) {
    mrbc_raisef(
      virtual_machine,
      MRBC_CLASS(IOError),
      "%s: cannot write",
      data_file_path
    );
    return;
  }

  SET_NIL_RETURN();
}

void
mrbc_area512_zero_data_init(mrbc_vm *virtual_machine) {
  mrbc_class *class_Area512Data =
    mrbc_define_class(virtual_machine, "Area512Data", mrbc_class_object);

  mrbc_define_method(
    virtual_machine,
    class_Area512Data,
    "load",
    c_area512_data_load
  );
  mrbc_define_method(
    virtual_machine,
    class_Area512Data,
    "save",
    c_area512_data_save
  );
}
