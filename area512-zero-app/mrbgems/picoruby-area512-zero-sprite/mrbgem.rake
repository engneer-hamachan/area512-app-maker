MRuby::Gem::Specification.new('picoruby-area512-zero-sprite') do |spec|
  spec.license = 'MIT'
  spec.author  = 'hamachan'
  spec.summary =
    "Sprite, Display and the compositor's Theme for apps on the CardputerZero"

  spec.cc.include_paths << "#{spec.dir}/../../src"
end
