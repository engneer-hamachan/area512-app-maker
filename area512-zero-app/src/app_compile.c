#include "app_compile.h"

#include "app_payload.h"
#include "area512_hal.h"

#include <mrc_codegen.h>
#include <mrc_compile.h>
#include <mrc_dump.h>

#include <errno.h>
#include <libgen.h>
#include <limits.h>
#include <stdbool.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#define MANIFEST_FILE_NAME "main.manifest"
#define BYTECODE_EXTENSION ".mrb"
#define SOURCE_EXTENSION ".rb"

static bool
join_path(
  const char *directory_path,
  const char *file_name,
  char *joined_path,
  size_t joined_path_size
) {

  int joined_path_length =
    snprintf(joined_path, joined_path_size, "%s/%s", directory_path, file_name);

  return (size_t)joined_path_length < joined_path_size;
}

static char *
read_whole_text(FILE *file) {
  long text_byte_size = -1;

  if (fseek(file, 0, SEEK_END) == 0)
    text_byte_size = ftell(file);

  if (text_byte_size < 0 || fseek(file, 0, SEEK_SET) != 0)
    return NULL;

  char *text = malloc((size_t)text_byte_size + 1);

  if (!text)
    return NULL;

  if (fread(text, 1, (size_t)text_byte_size, file) != (size_t)text_byte_size) {
    free(text);
    return NULL;
  }

  text[text_byte_size] = '\0';

  return text;
}

static bool
has_bytecode_extension(const char *entry_name) {
  size_t entry_name_length = strlen(entry_name);
  size_t extension_length = strlen(BYTECODE_EXTENSION);

  return entry_name_length > extension_length &&
    strcmp(
      entry_name + entry_name_length - extension_length,
      BYTECODE_EXTENSION
    ) == 0;
}

// The source of the entry "x.mrb" is x.rb next to main.manifest.
static bool
build_source_path_of_entry(
  const char *app_directory_path,
  const char *entry_name,
  char *source_path,
  size_t source_path_size
) {

  int entry_stem_length =
    (int)(strlen(entry_name) - strlen(BYTECODE_EXTENSION));
  int source_path_length = snprintf(
    source_path,
    source_path_size,
    "%s/%.*s%s",
    app_directory_path,
    entry_stem_length,
    entry_name,
    SOURCE_EXTENSION
  );

  return (size_t)source_path_length < source_path_size;
}

static void
free_source_paths(char **source_paths) {
  for (char **source_path = source_paths; *source_path; source_path++)
    free(*source_path);

  free(source_paths);
}

// A null-terminated list of the sources, in the order of the manifest.
static char **
collect_source_paths(const char *app_directory_path, char *manifest_text) {
  size_t source_path_count = 0;
  char **source_paths = calloc(1, sizeof(char *));
  char *manifest_cursor = manifest_text;
  char *entry_name;

  if (!source_paths) {
    fprintf(stderr, "out of memory\n");
    return NULL;
  }

  while (
    (entry_name = area512_read_next_manifest_entry(&manifest_cursor)) != NULL
  ) {

    if (!has_bytecode_extension(entry_name)) {
      fprintf(stderr, "%s: not a %s entry\n", entry_name, BYTECODE_EXTENSION);
      free_source_paths(source_paths);
      return NULL;
    }

    char **grown_source_paths =
      realloc(source_paths, sizeof(char *) * (source_path_count + 2));

    if (!grown_source_paths) {
      fprintf(stderr, "out of memory\n");
      free_source_paths(source_paths);
      return NULL;
    }

    source_paths = grown_source_paths;
    source_paths[source_path_count] = NULL;
    source_paths[source_path_count + 1] = NULL;

    char source_path[PATH_MAX];

    if (!build_source_path_of_entry(
          app_directory_path,
          entry_name,
          source_path,
          sizeof source_path
        )) {

      fprintf(stderr, "%s: path too long\n", entry_name);
      free_source_paths(source_paths);
      return NULL;
    }

    source_paths[source_path_count] = strdup(source_path);

    if (!source_paths[source_path_count]) {
      fprintf(stderr, "out of memory\n");
      free_source_paths(source_paths);
      return NULL;
    }

    source_path_count++;
  }

  return source_paths;
}

static void
print_compile_errors(const mrc_ccontext *context) {
  for (const mrc_diagnostic_list *diagnostic = context->diagnostic_list;
       diagnostic;
       diagnostic = diagnostic->next) {

    if (diagnostic->code != MRC_PARSER_ERROR &&
        diagnostic->code != MRC_GENERATOR_ERROR)
      continue;

    fprintf(
      stderr,
      "%s:%u:%u: %s\n",
      diagnostic->filename,
      (unsigned)diagnostic->line,
      (unsigned)diagnostic->column,
      diagnostic->message
    );
  }
}

// All the sources become one program, as picorbc makes of several files.
static bool
compile_sources(char **source_paths, ZeroAppBytecode *bytecode) {
  mrc_ccontext *context = mrc_ccontext_new(NULL);

  if (!context) {
    fprintf(stderr, "out of memory\n");
    return false;
  }

  context->no_exec = TRUE;

  uint8_t *source = NULL;
  mrc_irep *irep =
    mrc_load_file_cxt(context, (const char **)source_paths, &source);

  print_compile_errors(context);

  const char *error_message = NULL;

  if (!irep) {
    error_message = "compile failed";
  } else {
    mrc_irep_remove_lv(context, irep);

    if (mrc_dump_irep(
          context,
          irep,
          0,
          &bytecode->bytes,
          &bytecode->byte_size
        ) != MRC_DUMP_OK)
      error_message = "dump failed";

    mrc_irep_free(context, irep);
  }

  if (error_message)
    fprintf(stderr, "%s\n", error_message);

  mrc_free(context, source);
  mrc_ccontext_free(context);

  return error_message == NULL;
}

int
zero_app_compile_directory_into_executable(
  const char *app_directory_path,
  FILE *runtime_file
) {

  char resolved_app_directory_path[PATH_MAX];

  if (!realpath(app_directory_path, resolved_app_directory_path)) {
    perror(app_directory_path);
    return EXIT_FAILURE;
  }

  char manifest_path[PATH_MAX];

  if (!join_path(
        resolved_app_directory_path,
        MANIFEST_FILE_NAME,
        manifest_path,
        sizeof manifest_path
      )) {

    fprintf(stderr, "%s: path too long\n", resolved_app_directory_path);
    return EXIT_FAILURE;
  }

  FILE *manifest_file = fopen(manifest_path, "rb");

  if (!manifest_file && errno != ENOENT) {
    perror(manifest_path);
    return EXIT_FAILURE;
  }

  // An app without a main.manifest is main.rb alone, as on the Cardputer.
  char main_entry_manifest_text[] = "main" BYTECODE_EXTENSION;
  char *manifest_text_in_file = NULL;

  if (manifest_file) {
    manifest_text_in_file = read_whole_text(manifest_file);
    fclose(manifest_file);

    if (!manifest_text_in_file) {
      fprintf(stderr, "%s: read failed\n", manifest_path);
      return EXIT_FAILURE;
    }
  }

  char **source_paths = collect_source_paths(
    resolved_app_directory_path,
    manifest_text_in_file ? manifest_text_in_file : main_entry_manifest_text
  );

  free(manifest_text_in_file);

  if (!source_paths)
    return EXIT_FAILURE;

  ZeroAppBytecode bytecode = {NULL, 0};
  bool is_compiled = compile_sources(source_paths, &bytecode);

  free_source_paths(source_paths);

  if (!is_compiled)
    return EXIT_FAILURE;

  char base_name_source_path[PATH_MAX];
  char executable_path[PATH_MAX];

  // basename may change the path it is given.
  strcpy(base_name_source_path, resolved_app_directory_path);

  if (!join_path(
        resolved_app_directory_path,
        basename(base_name_source_path),
        executable_path,
        sizeof executable_path
      )) {

    free(bytecode.bytes);
    fprintf(stderr, "%s: path too long\n", resolved_app_directory_path);
    return EXIT_FAILURE;
  }

  bool is_written = zero_app_write_executable_with_appended_bytecode(
    runtime_file,
    &bytecode,
    executable_path
  );

  free(bytecode.bytes);

  if (!is_written) {
    perror(executable_path);
    return EXIT_FAILURE;
  }

  printf("%s\n", executable_path);

  return EXIT_SUCCESS;
}
