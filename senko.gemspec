# frozen_string_literal: true

require_relative 'lib/senko/version'

Gem::Specification.new do |spec|
  spec.name = 'senko'
  spec.version = Senko::VERSION
  spec.authors = ['Yudai Takada']
  spec.email = ['t.yudai92@gmail.com']

  spec.summary = 'Fast JSON Schema validator for Ruby'
  spec.description = 'A compiled JSON Schema validator targeting Draft 2020-12 with a pure Ruby fallback.'
  spec.homepage = 'https://example.invalid/senko'
  spec.license = 'MIT'
  spec.required_ruby_version = '>= 3.1'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.chdir(__dir__) do
    files = Dir.glob('{ext,lib,sig}/**/*').select { |path| File.file?(path) }.reject do |path|
      path.include?('.dSYM/') || path.end_with?('.o', '.bundle') || File.basename(path) == 'Makefile'
    end

    files + %w[README.md LICENSE CLAUDE.md SPEC.md Gemfile Rakefile].select { |path| File.file?(path) }
  end
  spec.require_paths = ['lib']
  spec.extensions = ['ext/senko/extconf.rb']

  spec.add_dependency 'addressable'
  spec.add_dependency 'bigdecimal'
  spec.add_dependency 'date'
  spec.add_dependency 'ipaddr'
  spec.add_dependency 'json'
  spec.add_dependency 'simpleidn'
  spec.add_dependency 'uri'
end
