# frozen_string_literal: true

require 'bundler/gem_tasks'
require 'rbconfig'
require 'rake/testtask'

Rake::TestTask.new(:test) do |task|
  task.libs << 'test'
  task.test_files = FileList['test/**/*_test.rb']
  task.warning = false
end

task default: :test

namespace :suite do
  desc 'Install JSON-Schema-Test-Suite into test/suite'
  task :install do
    suite_dir = File.expand_path('test/suite', __dir__)
    if Dir.exist?(suite_dir)
      puts 'test/suite already exists'
    else
      sh 'git', 'clone', 'https://github.com/json-schema-org/JSON-Schema-Test-Suite.git', suite_dir
    end
  end

  desc 'Run the JSON-Schema-Test-Suite including optional tests'
  task :optional do
    sh({ 'SENKO_OPTIONAL_SUITE' => '1' }, RbConfig.ruby, '-Itest', '-Ilib', 'test/suite_runner_test.rb')
  end
end

namespace :native do
  desc 'Build the native extension in ext/senko'
  task :compile do
    Dir.chdir(File.expand_path('ext/senko', __dir__)) do
      sh RbConfig.ruby, 'extconf.rb'
      sh 'make', 'clean'
      sh 'make'
    end
  end
end

namespace :benchmark do
  desc 'Compare Senko validation speed against json_schemer'
  task :compare do
    sh RbConfig.ruby, 'test/benchmark/bench_compare.rb'
  end

  desc 'Fail if Senko misses the configured json_schemer performance target'
  task :check do
    sh RbConfig.ruby, 'test/benchmark/performance_check.rb'
  end
end

desc 'Run the local CI checks'
task ci: ['suite:install', 'native:compile', :test, 'suite:optional', 'benchmark:check', :build]
