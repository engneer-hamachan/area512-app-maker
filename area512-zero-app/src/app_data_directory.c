#include "app_data_directory.h"

#include <errno.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>

#define DATA_DIRECTORY_MODE 0755

static char s_app_data_directory_path[PATH_MAX];

static bool
path_length_fits_size_or_sets_errno(int path_length, size_t path_size) {
  if ((size_t)path_length < path_size)
    return true;

  errno = ENAMETOOLONG;
  return false;
}

// The XDG base directory specification's place for user data.
bool
zero_app_store_app_data_directory_path(const char *app_name) {
  const char *data_home_path = getenv("XDG_DATA_HOME");
  int path_length = data_home_path && *data_home_path
    ? snprintf(
        s_app_data_directory_path,
        sizeof s_app_data_directory_path,
        "%s/%s",
        data_home_path,
        app_name
      )
    : snprintf(
        s_app_data_directory_path,
        sizeof s_app_data_directory_path,
        "%s/.local/share/%s",
        getenv("HOME"),
        app_name
      );

  return path_length_fits_size_or_sets_errno(
    path_length,
    sizeof s_app_data_directory_path
  );
}

bool
zero_app_build_app_data_file_path(
  const char *data_name,
  char *app_data_file_path,
  size_t app_data_file_path_size
) {

  int path_length = snprintf(
    app_data_file_path,
    app_data_file_path_size,
    "%s/%s",
    s_app_data_directory_path,
    data_name
  );

  return path_length_fits_size_or_sets_errno(path_length, app_data_file_path_size);
}

// Every missing directory of the path, as mkdir -p makes them.
bool
zero_app_make_app_data_directory(void) {
  char directory_path[PATH_MAX];

  strcpy(directory_path, s_app_data_directory_path);

  for (char *character = directory_path + 1; *character; character++) {
    if (*character != '/')
      continue;

    *character = '\0';
    int result = mkdir(directory_path, DATA_DIRECTORY_MODE);
    *character = '/';

    if (result != 0 && errno != EEXIST)
      return false;
  }

  return mkdir(directory_path, DATA_DIRECTORY_MODE) == 0 || errno == EEXIST;
}
