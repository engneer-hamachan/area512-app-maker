#pragma once

#include <stdbool.h>

#ifdef __cplusplus
extern "C" {
#endif

// False when the terminal for fd 0 cannot be made.
bool zero_app_start_key_input(void);

bool zero_app_read_is_key_pressed(const char *key_name, bool *is_key_pressed);

#ifdef __cplusplus
}
#endif
