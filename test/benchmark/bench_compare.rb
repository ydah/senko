# frozen_string_literal: true

require_relative 'bench_helper'

begin
  require 'json_schemer'
rescue LoadError
  warn 'json_schemer is not installed; only Senko benchmark will run'
end

schema_hash = {
  'type' => 'object',
  'required' => %w[name age],
  'properties' => {
    'name' => { 'type' => 'string', 'minLength' => 1 },
    'age' => { 'type' => 'integer', 'minimum' => 0 }
  }
}
data = { 'name' => 'senko', 'age' => 1 }
senko = Senko.compile(schema_hash)
json_schemer = JSONSchemer.schema(schema_hash) if defined?(JSONSchemer)

Benchmark.ips do |x|
  x.report('senko') { senko.valid?(data) }
  x.report('json_schemer') { json_schemer.valid?(data) } if json_schemer
  x.compare!
end
