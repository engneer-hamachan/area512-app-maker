#include "app_payload.h"

#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

#define APP_PAYLOAD_SIGNATURE "A512APP"
#define EXECUTABLE_MODE 0755
#define COPY_BUFFER_BYTE_SIZE 65536

// Written after the bytecode at the very end of the executable, where the
// runtime finds it without knowing its own size.
typedef struct {
  uint64_t bytecode_byte_size;
  char signature[sizeof APP_PAYLOAD_SIGNATURE];
} AppPayloadTrailer;

ZeroAppBytecodeReadResult
zero_app_read_appended_bytecode(
  FILE *executable_file,
  ZeroAppBytecode *appended_bytecode
) {

  AppPayloadTrailer trailer;

  if (fseek(executable_file, -(long)sizeof trailer, SEEK_END) != 0 ||
      fread(&trailer, sizeof trailer, 1, executable_file) != 1)
    return ZERO_APP_BYTECODE_UNREADABLE;

  if (memcmp(
        trailer.signature,
        APP_PAYLOAD_SIGNATURE,
        sizeof trailer.signature
      ) != 0)
    return ZERO_APP_BYTECODE_ABSENT;

  size_t bytecode_byte_size = (size_t)trailer.bytecode_byte_size;
  uint8_t *bytecode_bytes = malloc(bytecode_byte_size);

  if (!bytecode_bytes)
    return ZERO_APP_BYTECODE_UNREADABLE;

  if (fseek(
        executable_file,
        -(long)(sizeof trailer + bytecode_byte_size),
        SEEK_END
      ) != 0 ||
      fread(bytecode_bytes, 1, bytecode_byte_size, executable_file) !=
        bytecode_byte_size) {

    free(bytecode_bytes);
    return ZERO_APP_BYTECODE_UNREADABLE;
  }

  appended_bytecode->bytes = bytecode_bytes;
  appended_bytecode->byte_size = bytecode_byte_size;

  return ZERO_APP_BYTECODE_APPENDED;
}

static bool
copy_whole_file(FILE *source_file, FILE *destination_file) {
  uint8_t copy_buffer[COPY_BUFFER_BYTE_SIZE];
  size_t read_byte_size;

  if (fseek(source_file, 0, SEEK_SET) != 0)
    return false;

  while (
    (read_byte_size =
       fread(copy_buffer, 1, sizeof copy_buffer, source_file)) > 0
  ) {

    if (
      fwrite(copy_buffer, 1, read_byte_size, destination_file) !=
      read_byte_size
    )
      return false;
  }

  return !ferror(source_file);
}

bool
zero_app_write_executable_with_appended_bytecode(
  FILE *runtime_file,
  const ZeroAppBytecode *bytecode,
  const char *executable_path
) {

  FILE *executable_file = fopen(executable_path, "wb");

  if (!executable_file)
    return false;

  AppPayloadTrailer trailer = {
    .bytecode_byte_size = bytecode->byte_size,
    .signature = APP_PAYLOAD_SIGNATURE,
  };

  bool is_written =
    copy_whole_file(runtime_file, executable_file) &&
    fwrite(bytecode->bytes, 1, bytecode->byte_size, executable_file) ==
      bytecode->byte_size &&
    fwrite(&trailer, sizeof trailer, 1, executable_file) == 1;

  if (fclose(executable_file) != 0)
    is_written = false;

  return is_written && chmod(executable_path, EXECUTABLE_MODE) == 0;
}
