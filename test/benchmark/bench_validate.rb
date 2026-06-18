# frozen_string_literal: true

require_relative 'bench_helper'

schema = Senko.compile(
  'type' => 'object',
  'required' => %w[name age],
  'properties' => {
    'name' => { 'type' => 'string', 'minLength' => 1 },
    'age' => { 'type' => 'integer', 'minimum' => 0 }
  },
  'additionalProperties' => false
)
codegen_schema = Senko.compile(
  {
    'type' => 'object',
    'required' => %w[name age],
    'properties' => {
      'name' => { 'type' => 'string', 'minLength' => 1 },
      'age' => { 'type' => 'integer', 'minimum' => 0 }
    },
    'additionalProperties' => false
  },
  codegen: true
)

valid_data = { 'name' => 'senko', 'age' => 1 }
invalid_data = { 'name' => '', 'age' => -1, 'extra' => true }

Benchmark.ips do |x|
  x.report('validate small valid') { schema.valid?(valid_data) }
  x.report('validate small invalid') { schema.valid?(invalid_data) }
  x.report('validate small valid codegen') { codegen_schema.valid?(valid_data) }
  x.compare!
end
