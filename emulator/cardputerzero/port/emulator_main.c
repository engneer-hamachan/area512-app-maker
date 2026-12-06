// Takes the place of area512-zero-app's main.c. On the CardputerZero,
// area512-compile-app writes the app's program: the runtime with the app's
// bytecode appended. Here the same compile appends the bytecode to an empty
// file, and the app runs from the bytecode read back from that file.
//
// The page passes the app's name as the only argument. Its folder is
// /project_apps/<name>, where the page copied the project's apps/.
#include "app_compile.h"
#include "app_data_directory.h"
#include "app_payload.h"
#include "app_run.h"
#include "compositor_theme.h"
#include "display_port.h"

#include <emscripten/emscripten.h>
#include <limits.h>
#include <stdatomic.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

#define PROJECT_APPS_PATH "/project_apps"
#define IDLE_SLEEP_SECONDS 3600

// What the page shows under the screen; the values are read by
// web/cardputerzero/keyboard_input.js.
typedef enum {
  ZERO_EMULATOR_APP_COMPILING = 0,
  ZERO_EMULATOR_APP_RUNNING = 1,
  ZERO_EMULATOR_APP_ENDED = 2,
  ZERO_EMULATOR_APP_FAILED = 3,
} ZeroEmulatorAppState;

static atomic_int s_app_state = ZERO_EMULATOR_APP_COMPILING;

EMSCRIPTEN_KEEPALIVE int
area512_zero_emulator_read_app_state(void) {
  return atomic_load(&s_app_state);
}

// False after printing why.
static bool
read_bytecode_of_executable(
  const char *executable_path,
  ZeroAppBytecode *appended_bytecode
) {

  FILE *executable_file = fopen(executable_path, "rb");

  if (!executable_file) {
    perror(executable_path);
    return false;
  }

  ZeroAppBytecodeReadResult bytecode_read_result =
    zero_app_read_appended_bytecode(executable_file, appended_bytecode);

  fclose(executable_file);

  if (bytecode_read_result != ZERO_APP_BYTECODE_APPENDED) {
    fprintf(stderr, "%s: no bytecode appended\n", executable_path);
    return false;
  }

  return true;
}

// What area512-compile-app does with the folder, then what the program it
// writes does when it starts.
static int
compile_and_run_app(const char *app_name) {
  char app_directory_path[PATH_MAX];
  char executable_path[PATH_MAX];

  snprintf(
    app_directory_path,
    sizeof app_directory_path,
    "%s/%s",
    PROJECT_APPS_PATH,
    app_name
  );
  snprintf(
    executable_path,
    sizeof executable_path,
    "%s/%s",
    app_directory_path,
    app_name
  );

  FILE *empty_runtime_file = tmpfile();

  if (!empty_runtime_file) {
    perror("tmpfile");
    return EXIT_FAILURE;
  }

  int compile_exit_status = zero_app_compile_directory_into_executable(
    app_directory_path,
    empty_runtime_file
  );

  fclose(empty_runtime_file);

  if (compile_exit_status != EXIT_SUCCESS)
    return compile_exit_status;

  ZeroAppBytecode appended_bytecode;

  if (!read_bytecode_of_executable(executable_path, &appended_bytecode))
    return EXIT_FAILURE;

  if (!zero_app_store_app_data_directory_path(app_name)) {
    perror(app_name);
    return EXIT_FAILURE;
  }

  zero_app_load_compositor_theme();
  zero_app_open_display_window(app_name);
  atomic_store(&s_app_state, ZERO_EMULATOR_APP_RUNNING);

  return zero_app_run_bytecode(&appended_bytecode, app_name);
}

// Returning from main would call exit(), whose stdio cleanup keeps the stdio
// locks and blocks every other thread at its next fopen or puts, as
// emulator/port/src/main.c says, so this thread stays.
int
main(int argument_count, char **arguments) {
  int exit_status = EXIT_FAILURE;

  if (argument_count == 2)
    exit_status = compile_and_run_app(arguments[1]);
  else
    fprintf(stderr, "usage: %s APP_NAME\n", arguments[0]);

  atomic_store(
    &s_app_state,
    exit_status == EXIT_SUCCESS
      ? ZERO_EMULATOR_APP_ENDED
      : ZERO_EMULATOR_APP_FAILED
  );

  for (;;)
    sleep(IDLE_SLEEP_SECONDS);
}
