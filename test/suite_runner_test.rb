# frozen_string_literal: true

require_relative 'test_helper'

class SuiteRunnerTest < Minitest::Test
  SUITE_DIR = File.expand_path('suite/tests/draft2020-12', __dir__)
  REMOTES_DIR = File.expand_path('suite/remotes', __dir__)
  RUN_OPTIONAL = ENV['SENKO_OPTIONAL_SUITE'] == '1'

  def self.remote_schemas
    return {} unless Dir.exist?(REMOTES_DIR)

    schemas = {
      'https://json-schema.org/draft/2020-12/schema' => true,
      'https://json-schema.org/draft/2019-09/schema' => true,
      'http://json-schema.org/draft-07/schema#' => true,
      'http://json-schema.org/draft-06/schema#' => true,
      'http://json-schema.org/draft-04/schema#' => true
    }

    Dir.glob("#{REMOTES_DIR}/**/*.json").each do |file|
      relative = file.delete_prefix("#{REMOTES_DIR}/")
      schemas["http://localhost:1234/#{relative}"] = JSON.parse(File.read(file))
    end
    schemas
  end

  REMOTE_SCHEMAS = remote_schemas.freeze

  if Dir.exist?(SUITE_DIR)
    Dir.glob("#{SUITE_DIR}/**/*.json").each do |file|
      next if file.include?('/optional/') && !RUN_OPTIONAL

      suite_name = file.delete_prefix("#{SUITE_DIR}/").delete_suffix('.json').tr('/ -', '___')
      test_cases = JSON.parse(File.read(file))

      test_cases.each_with_index do |group, group_index|
        group['tests'].each_with_index do |test_case, test_index|
          define_method("test_#{suite_name}_#{group_index}_#{test_index}") do
            options = { schemas: REMOTE_SCHEMAS }
            options[:format] = :assertion if file.include?('/optional/format/')
            schema = Senko.compile(group['schema'], **options)
            assert_equal(
              test_case['valid'],
              schema.valid?(test_case['data']),
              "#{group['description']}: #{test_case['description']}"
            )
          end
        end
      end
    end
  else
    def test_suite_submodule_is_optional_for_local_runs
      skip 'JSON-Schema-Test-Suite submodule is not present'
    end
  end
end
