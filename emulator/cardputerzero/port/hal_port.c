// Takes the place of picoruby-machine's ports/posix/hal.c. On the
// CardputerZero, SIGALRM advances mruby/c's tick every MRBC_TICK_UNIT ms,
// cuts short the sleep(1) of mrbc_hal_idle_cpu, and is blocked while the VM
// changes its task queues. Under Emscripten hal.c leaves all three out, so a
// thread advances the tick here and a mutex stands in for blocking SIGALRM.
//
// This file defines every function of hal.o, so the linker never takes hal.o
// out of libmruby.a.
#include "hal.h"

#include <pthread.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define MICROSECONDS_PER_MILLISECOND 1000

static pthread_once_t s_tick_mutex_once = PTHREAD_ONCE_INIT;
static pthread_mutex_t s_tick_mutex;

// Recursive, as blocking a blocked signal does nothing.
static void
initialize_tick_mutex(void) {
  pthread_mutexattr_t tick_mutex_attributes;

  pthread_mutexattr_init(&tick_mutex_attributes);
  pthread_mutexattr_settype(&tick_mutex_attributes, PTHREAD_MUTEX_RECURSIVE);
  pthread_mutex_init(&s_tick_mutex, &tick_mutex_attributes);
  pthread_mutexattr_destroy(&tick_mutex_attributes);
}

static void
lock_tick_mutex(void) {
  pthread_once(&s_tick_mutex_once, initialize_tick_mutex);
  pthread_mutex_lock(&s_tick_mutex);
}

static void
unlock_tick_mutex(void) {
  pthread_mutex_unlock(&s_tick_mutex);
}

static void *
advance_tick_on_tick_thread(void *argument) {
  (void)argument;

  for (;;) {
    usleep(MRBC_TICK_UNIT * MICROSECONDS_PER_MILLISECOND);
    lock_tick_mutex();
    mrbc_tick();
    unlock_tick_mutex();
  }

  return NULL;
}

void
mrbc_hal_init(void) {
  pthread_t tick_thread;

  pthread_create(&tick_thread, NULL, advance_tick_on_tick_thread, NULL);
  pthread_detach(tick_thread);
}

void
mrbc_hal_enable_irq(void) {
  unlock_tick_mutex();
}

void
mrbc_hal_disable_irq(void) {
  lock_tick_mutex();
}

void
picorb_enable_irq(void) {
  unlock_tick_mutex();
}

void
picorb_disable_irq(void) {
  lock_tick_mutex();
}

// Until the next tick, where SIGALRM would end hal.c's sleep(1).
void
mrbc_hal_idle_cpu(void) {
  usleep(MRBC_TICK_UNIT * MICROSECONDS_PER_MILLISECOND);
}

// As hal.c writes: to stdout, whatever file_descriptor is.
int
mrbc_hal_write(int file_descriptor, const void *bytes, int byte_count) {
  (void)file_descriptor;

  return (int)write(STDOUT_FILENO, bytes, byte_count);
}

void
mrbc_hal_abort(const char *abort_message) {
  if (abort_message)
    mrbc_hal_write(STDOUT_FILENO, abort_message, strlen(abort_message));

  exit(EXIT_FAILURE);
}
