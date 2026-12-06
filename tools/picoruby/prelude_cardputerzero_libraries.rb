# Loaded before prelude.rb with --cardputerzero, while require still loads.
# The CardputerZero's runtime loads machine before the app (require_machine in
# area512-zero-app's app_run.c), and its apps require io/console.
# The picoruby command has already loaded the Ruby part of machine without
# marking it required, so this loads it again, and PicoRuby prints "warning:
# already initialized constant." for each of its constants. The values are the
# same.
require 'machine'
require 'io/console'
