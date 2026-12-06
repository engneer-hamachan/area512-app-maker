#pragma once

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <stdio.h>

typedef struct {
  uint8_t *bytes;
  size_t byte_size;
} ZeroAppBytecode;

typedef enum {
  ZERO_APP_BYTECODE_APPENDED,
  ZERO_APP_BYTECODE_ABSENT,
  ZERO_APP_BYTECODE_UNREADABLE,
} ZeroAppBytecodeReadResult;

ZeroAppBytecodeReadResult zero_app_read_appended_bytecode(
  FILE *executable_file,
  ZeroAppBytecode *appended_bytecode
);

bool zero_app_write_executable_with_appended_bytecode(
  FILE *runtime_file,
  const ZeroAppBytecode *bytecode,
  const char *executable_path
);
