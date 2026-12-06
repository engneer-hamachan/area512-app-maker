#include "app_compile.h"
#include "app_data_directory.h"
#include "app_payload.h"
#include "app_run.h"
#include "compositor_theme.h"
#include "display_port.h"
#include "key_input.h"

#include <libgen.h>
#include <pthread.h>
#include <signal.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>

#define EXECUTABLE_PATH "/proc/self/exe"

typedef struct {
  const ZeroAppBytecode *bytecode;
  const char *app_name;
  int exit_status;
  atomic_bool is_finished;
} AppThreadArgumentAndResult;

static void
build_tick_signal_set(sigset_t *tick_signal_set) {
  sigemptyset(tick_signal_set);
  sigaddset(tick_signal_set, SIGALRM);
}

static void *
run_app_on_app_thread(void *argument) {
  AppThreadArgumentAndResult *app_thread_argument_and_result = argument;
  sigset_t tick_signal_set;

  build_tick_signal_set(&tick_signal_set);
  pthread_sigmask(SIG_UNBLOCK, &tick_signal_set, NULL);

  app_thread_argument_and_result->exit_status =
    zero_app_run_bytecode(
      app_thread_argument_and_result->bytecode,
      app_thread_argument_and_result->app_name
    );

  atomic_store(&app_thread_argument_and_result->is_finished, true);

  return NULL;
}

// Panel_sdl draws the window and takes its events on this thread while the app
// runs, so the app gets a thread of its own.
static int
run_app_in_display_window(
  const ZeroAppBytecode *bytecode,
  const char *app_name
) {

  // PicoRuby's POSIX port advances mruby/c's tick on SIGALRM and holds it off
  // with sigprocmask, which covers only the thread that calls it. Blocked here
  // before SDL starts its threads, SIGALRM reaches the app thread alone.
  sigset_t tick_signal_set;

  build_tick_signal_set(&tick_signal_set);
  pthread_sigmask(SIG_BLOCK, &tick_signal_set, NULL);

  if (!zero_app_store_app_data_directory_path(app_name)) {
    perror(app_name);
    return EXIT_FAILURE;
  }

  zero_app_load_compositor_theme();
  zero_app_open_display_window(app_name);

  if (!zero_app_start_key_input()) {
    perror("openpty");
    return EXIT_FAILURE;
  }

  AppThreadArgumentAndResult app_thread_argument_and_result = {
    .bytecode = bytecode,
    .app_name = app_name,
    .exit_status = EXIT_SUCCESS,
    .is_finished = false,
  };

  pthread_t app_thread;

  pthread_create(
    &app_thread,
    NULL,
    run_app_on_app_thread,
    &app_thread_argument_and_result
  );

  while (!atomic_load(&app_thread_argument_and_result.is_finished)) {
    // Closing the window ends the process, and with it the app thread.
    if (!zero_app_update_display_window())
      return EXIT_SUCCESS;
  }

  pthread_join(app_thread, NULL);
  zero_app_close_display_window();

  return app_thread_argument_and_result.exit_status;
}

int
main(int argument_count, char **arguments) {
  FILE *executable_file = fopen(EXECUTABLE_PATH, "rb");

  if (!executable_file) {
    perror(EXECUTABLE_PATH);
    return EXIT_FAILURE;
  }

  ZeroAppBytecode appended_bytecode;
  int exit_status = EXIT_FAILURE;

  switch (
    zero_app_read_appended_bytecode(executable_file, &appended_bytecode)
  ) {
  case ZERO_APP_BYTECODE_APPENDED:
    exit_status = run_app_in_display_window(
      &appended_bytecode,
      basename(arguments[0])
    );
    break;

  case ZERO_APP_BYTECODE_ABSENT:
    if (argument_count == 2)
      exit_status = zero_app_compile_directory_into_executable(
        arguments[1],
        executable_file
      );
    else
      fprintf(stderr, "usage: %s APP_DIRECTORY\n", basename(arguments[0]));
    break;

  case ZERO_APP_BYTECODE_UNREADABLE:
    perror(EXECUTABLE_PATH);
    break;
  }

  fclose(executable_file);

  return exit_status;
}
