# frozen_string_literal: true

$LOAD_PATH.unshift File.expand_path('../../lib', __dir__)

require 'senko'
require 'json_schemer'

CODEGEN_MIN_RATIO = Float(ENV.fetch('SENKO_PERF_CODEGEN_MIN_RATIO', '5.0'))
INTERPRETER_MIN_RATIO = Float(ENV.fetch('SENKO_PERF_INTERPRETER_MIN_RATIO', '2.0'))
SEMANTIC_MIN_RATIO = Float(ENV.fetch('SENKO_PERF_SEMANTIC_MIN_RATIO', '2.0'))

Scenario = Struct.new(
  :name,
  :schema,
  :valid_data,
  :invalid_data,
  :iterations,
  :compile_options,
  :min_ratio,
  keyword_init: true
)

SCENARIOS = [
  Scenario.new(
    name: 'small object / codegen',
    schema: {
      'type' => 'object',
      'required' => %w[name age],
      'properties' => {
        'name' => { 'type' => 'string', 'minLength' => 1 },
        'age' => { 'type' => 'integer', 'minimum' => 0 }
      },
      'additionalProperties' => false
    },
    valid_data: { 'name' => 'senko', 'age' => 1 },
    invalid_data: { 'name' => '', 'age' => -1, 'extra' => true },
    iterations: 250_000,
    compile_options: {},
    min_ratio: CODEGEN_MIN_RATIO
  ),
  Scenario.new(
    name: 'array of objects / codegen',
    schema: {
      'type' => 'array',
      'minItems' => 2,
      'items' => {
        'type' => 'object',
        'required' => %w[id enabled],
        'properties' => {
          'id' => { 'type' => 'integer', 'minimum' => 1 },
          'enabled' => { 'type' => 'boolean' }
        },
        'additionalProperties' => false
      }
    },
    valid_data: [{ 'id' => 1, 'enabled' => true }, { 'id' => 2, 'enabled' => false }],
    invalid_data: [{ 'id' => 0, 'enabled' => true }, { 'id' => 2, 'enabled' => 'no' }],
    iterations: 150_000,
    compile_options: {},
    min_ratio: CODEGEN_MIN_RATIO
  ),
  Scenario.new(
    name: 'string pattern / codegen',
    schema: {
      'type' => 'object',
      'required' => ['email'],
      'properties' => {
        'email' => { 'type' => 'string', 'pattern' => '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$' }
      },
      'additionalProperties' => false
    },
    valid_data: { 'email' => 'senko@example.com' },
    invalid_data: { 'email' => 'not-an-email' },
    iterations: 200_000,
    compile_options: {},
    min_ratio: CODEGEN_MIN_RATIO
  ),
  Scenario.new(
    name: 'small object / interpreter',
    schema: {
      'type' => 'object',
      'required' => %w[name age],
      'properties' => {
        'name' => { 'type' => 'string', 'minLength' => 1 },
        'age' => { 'type' => 'integer', 'minimum' => 0 }
      },
      'additionalProperties' => false
    },
    valid_data: { 'name' => 'senko', 'age' => 1 },
    invalid_data: { 'name' => '', 'age' => -1, 'extra' => true },
    iterations: 120_000,
    compile_options: { codegen: false },
    min_ratio: INTERPRETER_MIN_RATIO
  ),
  Scenario.new(
    name: 'ref object / interpreter',
    schema: {
      '$defs' => {
        'positiveInt' => { 'type' => 'integer', 'minimum' => 1 }
      },
      'type' => 'object',
      'required' => %w[id items],
      'properties' => {
        'id' => { '$ref' => '#/$defs/positiveInt' },
        'items' => {
          'type' => 'array',
          'items' => { '$ref' => '#/$defs/positiveInt' }
        }
      },
      'additionalProperties' => false
    },
    valid_data: { 'id' => 1, 'items' => [1, 2, 3] },
    invalid_data: { 'id' => 0, 'items' => [1, -1] },
    iterations: 100_000,
    compile_options: { codegen: false },
    min_ratio: INTERPRETER_MIN_RATIO
  ),
  Scenario.new(
    name: 'oneOf / interpreter',
    schema: {
      'oneOf' => [
        { 'type' => 'string', 'minLength' => 3 },
        { 'type' => 'integer', 'minimum' => 10 }
      ]
    },
    valid_data: 'senko',
    invalid_data: 2,
    iterations: 150_000,
    compile_options: { codegen: false },
    min_ratio: INTERPRETER_MIN_RATIO
  ),
  Scenario.new(
    name: 'unevaluated / semantic',
    schema: {
      'allOf' => [
        {
          'properties' => { 'known' => { 'type' => 'string' } },
          'required' => ['known']
        }
      ],
      'unevaluatedProperties' => false
    },
    valid_data: { 'known' => 'ok' },
    invalid_data: { 'known' => 'ok', 'extra' => true },
    iterations: 100_000,
    compile_options: { codegen: false },
    min_ratio: SEMANTIC_MIN_RATIO
  )
].freeze

def measure(iterations, &)
  GC.start
  10_000.times(&)
  GC.start
  started = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  iterations.times(&)
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - started
  iterations / elapsed
end

def assert_same_result!(scenario, senko, json_schemer)
  [scenario.valid_data, scenario.invalid_data].each do |data|
    senko_result = senko.valid?(data)
    json_schemer_result = json_schemer.valid?(data)
    next if senko_result == json_schemer_result

    warn "#{scenario.name}: Senko=#{senko_result.inspect}, json_schemer=#{json_schemer_result.inspect}, data=#{data.inspect}"
    exit 1
  end
end

misses = []
ratios = {}

SCENARIOS.each do |scenario|
  senko = Senko.compile(scenario.schema, **scenario.compile_options)
  json_schemer = JSONSchemer.schema(scenario.schema)
  assert_same_result!(scenario, senko, json_schemer)

  senko_ips = measure(scenario.iterations) { senko.valid?(scenario.valid_data) }
  json_schemer_ips = measure(scenario.iterations) { json_schemer.valid?(scenario.valid_data) }
  ratio = senko_ips / json_schemer_ips
  ratios[scenario.name] = ratio
  misses << [scenario, ratio] if ratio < scenario.min_ratio

  puts format(
    '%<name>-28s senko=%<senko>10.0f i/s json_schemer=%<json_schemer>10.0f i/s ratio=%<ratio>.2fx target=%<target>.1fx',
    name: scenario.name,
    senko: senko_ips,
    json_schemer: json_schemer_ips,
    ratio: ratio,
    target: scenario.min_ratio
  )
end

unless misses.empty?
  misses.each do |scenario, ratio|
    warn format(
      '%<name>s missed target: %<ratio>.2fx < %<target>.2fx',
      name: scenario.name,
      ratio: ratio,
      target: scenario.min_ratio
    )
  end
  exit 1
end

puts format(
  'performance target met: min %.2fx, max %.2fx',
  ratios.values.min,
  ratios.values.max
)
