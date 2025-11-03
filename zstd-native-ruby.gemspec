Gem::Specification.new do |spec|
  spec.name          = "zstd-native-ruby"
  spec.version       = "1.0.2"
  spec.authors       = ["John Greninger"]
  spec.email         = ["jgreninger@hotmail.com"]

  spec.summary       = "Native Ruby bindings for the Zstandard compression library"
  spec.description   = "A Ruby gem providing full access to the Facebook Zstandard (zstd) compression library via native C bindings. Includes all compression, decompression, streaming, and dictionary features."
  spec.homepage      = "https://github.com/facebook/zstd"
  spec.license       = "MIT"
  spec.required_ruby_version = ">= 2.6.0"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/facebook/zstd"
  spec.metadata["changelog_uri"] = "https://github.com/facebook/zstd/releases"

  spec.files = Dir[
    "lib/**/*",
    "ext/**/*",
    "LICENSE",
    "README.md"
  ]

  spec.require_paths = ["lib"]
  spec.extensions = ["ext/zstd_native/extconf.rb"]

  spec.add_development_dependency "rake", "~> 13.0"
  spec.add_development_dependency "rake-compiler", "~> 1.2"
  spec.add_development_dependency "minitest", "~> 5.0"
end
