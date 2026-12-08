# The gems and defines of area512-zero-app's build_config/area512_zero_app.rb,
# the CardputerZero's build, compiled with Emscripten.
#
# PICORB_PLATFORM_POSIX compiles each gem's ports/posix, as on the
# CardputerZero. emulator/cardputerzero/port/hal_port.c replaces the one of
# them that Emscripten leaves without a tick.
area512_source_path = ENV.fetch('AREA512_SOURCE_PATH')
area512_zero_app_path = ENV.fetch('AREA512_ZERO_APP_PATH')
picoruby_gems_path =
  "#{area512_source_path}/R2P2-ESP32/components/picoruby-esp32/picoruby/mrbgems"

# The build name matches PICORUBY_BUILD_PATH in emulator/cardputerzero/Makefile.
MRuby::CrossBuild.new('wasm-area512-zero-app') do |conf|
  conf.toolchain('clang')

  conf.cc.command = 'emcc'
  conf.linker.command = 'emcc'
  conf.archiver.command = 'emar'

  conf.cc.host_command = 'gcc'
  conf.cc.flags << '-O2'
  conf.cc.flags << '-pthread'

  conf.cc.defines << 'PICORB_PLATFORM_POSIX'
  conf.cc.defines << 'PICORB_INT64'
  conf.cc.defines << 'MRBC_TICK_UNIT=4'
  conf.cc.defines << 'MRBC_TIMESLICE_TICK_COUNT=3'
  conf.cc.defines << 'NDEBUG'
  conf.cc.defines << 'MRBC_SUPPORT_OP_EXT'
  conf.femtoruby(alloc_libc: true)

  conf.gem gemdir: "#{picoruby_gems_path}/mruby-compiler2"

  conf.gem gemdir: "#{picoruby_gems_path}/picoruby-mrubyc"
  conf.gem gemdir: "#{picoruby_gems_path}/picoruby-machine"
  conf.gem gemdir: "#{picoruby_gems_path}/picoruby-io-console"
  conf.gem gemdir: "#{picoruby_gems_path}/picoruby-require"
  conf.gem gemdir: "#{picoruby_gems_path}/picoruby-rng"

  conf.gem gemdir: "#{area512_zero_app_path}/mrbgems/picoruby-area512-zero-sprite"
  conf.gem gemdir: "#{area512_zero_app_path}/mrbgems/picoruby-area512-zero-data"
  conf.gem gemdir: "#{area512_zero_app_path}/mrbgems/picoruby-area512-zero-keyboard"
end
