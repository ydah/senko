# frozen_string_literal: true

require_relative 'bench_helper'

schema = {
  'type' => 'object',
  'required' => %w[name age],
  'properties' => {
    'name' => { 'type' => 'string', 'minLength' => 1 },
    'age' => { 'type' => 'integer', 'minimum' => 0 }
  }
}

Benchmark.ips do |x|
  x.report('compile small schema') { Senko.compile(schema) }
  x.compare!
end
