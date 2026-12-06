#pragma once

#include <stdbool.h>
#include <stddef.h>

// Keeps $XDG_DATA_HOME/<app_name>, or ~/.local/share/<app_name>, as the app's
// data directory. False when the path is too long; errno tells why.
bool zero_app_store_app_data_directory_path(const char *app_name);

// False when the path is too long; errno tells why.
bool zero_app_build_app_data_file_path(
  const char *data_name,
  char *app_data_file_path,
  size_t app_data_file_path_size
);

// False when a directory cannot be made; errno tells why.
bool zero_app_make_app_data_directory(void);
