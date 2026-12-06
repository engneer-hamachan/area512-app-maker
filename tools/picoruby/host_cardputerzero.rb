# PicoRuby for this machine, to run the logic tests of a CardputerZero app.
# The defines and gems of area512-zero-app's build_config/area512_zero_app.rb,
# the CardputerZero's own build, without its screen and saving, which
# prelude.rb stands in for. The gemboxes give the test puts and the like.
MRuby::Build.new do |conf|
  conf.toolchain

  conf.cc.defines << 'PICORB_PLATFORM_POSIX'
  conf.cc.defines << 'PICORB_INT64'
  conf.cc.defines << 'MRBC_TICK_UNIT=4'
  conf.cc.defines << 'MRBC_TIMESLICE_TICK_COUNT=3'
  conf.cc.defines << 'NDEBUG'
  conf.cc.defines << 'MRBC_SUPPORT_OP_EXT'
  conf.femtoruby(alloc_libc: true)

  conf.gembox 'minimum'
  conf.gembox 'core'
  conf.gem core: 'picoruby-mrubyc'
  conf.gem core: 'picoruby-machine'
  conf.gem core: 'picoruby-io-console'
  conf.gem core: 'picoruby-require'
  conf.gem core: 'picoruby-rng'
end
