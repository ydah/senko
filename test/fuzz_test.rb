# frozen_string_literal: true

require_relative 'test_helper'

class SenkoFuzzTest < Minitest::Test
  TYPES = %w[null boolean integer number string array object].freeze

  def test_random_small_schemas_do_not_crash
    random = Random.new(20_261_218)

    100.times do
      schema_hash = random_schema(random)
      data = random_data(random)
      schema = Senko.compile(schema_hash)
      result = schema.validate(data)

      assert_includes [true, false], result.valid?
    end
  end

  private

  def random_schema(random)
    case random.rand(8)
    when 0 then { 'type' => TYPES.sample(random: random) }
    when 1 then { 'enum' => [random_data(random), random_data(random)] }
    when 2 then { 'const' => random_data(random) }
    when 3 then { 'type' => 'string', 'minLength' => random.rand(3), 'maxLength' => random.rand(3..6) }
    when 4 then { 'type' => 'integer', 'minimum' => random.rand(-3..0), 'maximum' => random.rand(1..5) }
    when 5 then { 'type' => 'array', 'items' => { 'type' => TYPES.sample(random: random) } }
    when 6 then { 'type' => 'object', 'properties' => { 'x' => { 'type' => TYPES.sample(random: random) } } }
    else { 'anyOf' => [{ 'type' => 'string' }, { 'type' => 'integer' }] }
    end
  end

  def random_data(random)
    case random.rand(7)
    when 0 then nil
    when 1 then random.rand(2).zero?
    when 2 then random.rand(-5..5)
    when 3 then random.rand * 10
    when 4 then ('a'..'z').to_a.sample(random.rand(0..5), random: random).join
    when 5 then Array.new(random.rand(0..4)) { random.rand(4) }
    else { 'x' => random.rand(4) }
    end
  end
end
