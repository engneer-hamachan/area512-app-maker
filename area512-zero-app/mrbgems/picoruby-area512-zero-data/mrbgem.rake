MRuby::Gem::Specification.new('picoruby-area512-zero-data') do |spec|
  spec.license = 'MIT'
  spec.author  = 'hamachan'
  spec.summary = "Area512Data, the files an app keeps on the CardputerZero"

  spec.cc.include_paths << "#{spec.dir}/../../src"
end
