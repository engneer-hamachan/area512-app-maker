#include "app_run.h"

#include "picoruby.h"

#include <mrubyc.h>

#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

// The layout of the picogems of picoruby-require's picogem_init.c.erb, which
// no header declares.
typedef struct picogems {
  const char *name;
  const uint8_t *mrb;
  void (*initializer)(mrbc_vm *vm);
  bool required;
} picogems;

extern picogems prebuilt_gems[];

// What `require "machine"` does, so that an app requiring it again loads it
// once. PicoRuby's own picoruby command loads machine's Ruby part at start
// too, for Kernel#puts and the like.
static void
require_machine(mrbc_vm *virtual_machine) {
  for (picogems *gem = prebuilt_gems; gem->name; gem++) {
    if (strcmp(gem->name, "machine") != 0)
      continue;

    gem->initializer(virtual_machine);
    picoruby_load_model_by_name(gem->name);
    gem->required = true;
  }
}

static void
print_app_exception(const char *app_name, const mrbc_vm *app_virtual_machine) {
  const mrbc_exception *exception = app_virtual_machine->exception.exception;
  const char *exception_class_name = mrbc_symid_to_str(exception->cls->sym_id);

  fprintf(
    stderr,
    "Error: %s: %s (%s)\n",
    app_name,
    exception->message
      ? (const char *)exception->message
      : exception_class_name,
    exception_class_name
  );
}

int
zero_app_run_bytecode(
  const ZeroAppBytecode *bytecode,
  const char *app_name
) {

  // With alloc_libc mruby/c takes no heap of its own.
  mrbc_init(NULL, 0);

  mrbc_tcb *app_task =
    mrbc_tcb_new(MAX_REGS_SIZE, TASKSTATE_READY, MRBC_TASK_DEFAULT_PRIORITY);

  // mruby/c ends a task that is not permanent by dropping its exception, which
  // the exit status here is decided by.
  app_task->vm.flag_permanence = 1;

  if (!mrbc_create_task(bytecode->bytes, app_task))
    return EXIT_FAILURE;

  mrbc_set_task_name(app_task, app_name);
  picoruby_init_require(&app_task->vm);
  require_machine(&app_task->vm);

  mrbc_run();

  if (mrbc_israised(&app_task->vm)) {
    print_app_exception(app_name, &app_task->vm);
    return EXIT_FAILURE;
  }

  return EXIT_SUCCESS;
}
