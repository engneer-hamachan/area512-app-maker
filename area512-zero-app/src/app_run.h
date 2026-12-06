#pragma once

#include "app_payload.h"

#ifdef __cplusplus
extern "C" {
#endif

int zero_app_run_bytecode(
  const ZeroAppBytecode *bytecode,
  const char *app_name
);

#ifdef __cplusplus
}
#endif
