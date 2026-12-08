MRuby::Gem::Specification.new('picoruby-area512-zero-keyboard') do |spec|
  spec.license = 'MIT'
  spec.author  = 'hamachan'
  spec.summary = "Keyboard, the keys held down on the CardputerZero"

  spec.cc.include_paths << "#{spec.dir}/../../src"
end
