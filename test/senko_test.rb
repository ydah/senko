# frozen_string_literal: true

require_relative 'test_helper'

class SenkoApiTest < Minitest::Test
  def setup
    Senko.clear_cache!
    Senko.clear_registry!
  end

  def test_one_shot_validation
    schema = { 'type' => 'string', 'minLength' => 2 }

    assert Senko.valid?(schema, 'ok')
    refute Senko.valid?(schema, 'x')
  end

  def test_compile_accepts_schema_keywords_and_options
    schema = Senko.compile('format' => 'email', format: :assertion)

    assert schema.valid?('a@example.com')
    refute schema.valid?('invalid')
  end

  def test_global_custom_format_and_keyword_registration
    Senko.register_format('starts-with-x') { |value| value.start_with?('x-') }
    Senko.register_keyword('even') { |data, enabled| !enabled || data.even? }

    format_schema = Senko.compile({ 'format' => 'starts-with-x' }, format: :assertion)
    keyword_schema = Senko.compile('even' => true)

    assert format_schema.valid?('x-value')
    refute format_schema.valid?('value')
    assert keyword_schema.valid?(2)
    refute keyword_schema.valid?(3)
  ensure
    Senko.clear_registry!
  end

  def test_custom_messages
    schema = Senko.compile({ 'type' => 'integer' }, messages: { type: 'bad type: %{actual}' })
    result = schema.validate('x')

    assert_equal 'bad type: string', result.errors.first.message
  end

  def test_compile_file
    Dir.mktmpdir do |dir|
      path = File.join(dir, 'schema.json')
      File.write(path, JSON.generate('type' => 'integer', 'minimum' => 0))

      schema = Senko.compile_file(path)

      assert schema.valid?(1)
      refute schema.valid?(-1)
    end
  end

  def test_json_string_validation_api
    schema = Senko.compile('type' => 'object', 'required' => ['name'])

    assert schema.valid_json?(JSON.generate('name' => 'senko'))
    refute schema.valid_json?(JSON.generate({}))
    refute schema.validate_json('{').valid?
    assert Senko.valid_json?({ 'type' => 'array' }, '[1,2,3]')
    refute Senko.validate_json({ 'type' => 'array' }, '{').valid?
  end

  def test_validate_bang
    schema = Senko.compile('type' => 'null')

    assert_nil schema.validate!(nil)
    assert_raises(Senko::ValidationError) { schema.validate!('nope') }
  end

  def test_result_basic_output
    result = Senko.validate({ 'properties' => { 'name' => { 'type' => 'string' } } }, { 'name' => 1 })

    refute result.valid?
    assert_equal(
      {
        'valid' => false,
        'errors' => [
          {
            'keywordLocation' => '/properties/name/type',
            'instanceLocation' => '/name',
            'error' => 'expected string, got integer'
          }
        ]
      },
      result.to_basic
    )
    assert_equal false, result.to_detailed['valid']
    assert_equal '/properties/name/type', result.to_verbose['errors'].first['keywordLocation']
    assert_equal 'type', result.to_verbose['errors'].first['keyword']
  end

  def test_validate_meta_schema_option
    assert_raises(Senko::CompileError) do
      Senko.compile({ 'minLength' => -1 }, validate_meta_schema: true)
    end

    assert_raises(Senko::CompileError) do
      Senko.compile({ 'required' => 'name' }, validate_meta_schema: true)
    end

    assert Senko.compile({ 'required' => ['name'] }, validate_meta_schema: true).valid?({ 'name' => true })
  end
end

class SenkoValidatorKeywordsTest < Minitest::Test
  def test_type_union_and_number_integer_mask
    schema = Senko.compile('type' => %w[number null])

    assert schema.valid?(1)
    assert schema.valid?(1.5)
    assert schema.valid?(nil)
    refute schema.valid?('1')
  end

  def test_enum_and_const
    enum_schema = Senko.compile('enum' => [{ 'a' => [1] }, 2])
    const_schema = Senko.compile('const' => { 'a' => 1.0 })

    assert enum_schema.valid?({ 'a' => [1.0] })
    refute enum_schema.valid?(3)
    assert const_schema.valid?({ 'a' => 1 })
    refute const_schema.valid?({ 'a' => 2 })
  end

  def test_numeric_keywords
    schema = Senko.compile(
      'type' => 'number',
      'multipleOf' => 0.25,
      'minimum' => 1,
      'exclusiveMaximum' => 2
    )

    assert schema.valid?(1.25)
    refute schema.valid?(1.2)
    refute schema.valid?(2)
  end

  def test_string_keywords_and_format
    schema = Senko.compile(
      {
        'type' => 'string',
        'minLength' => 2,
        'maxLength' => 4,
        'pattern' => '^[a-z]+$',
        'format' => 'email'
      },
      format: :annotation
    )

    assert schema.valid?('abc')
    refute schema.valid?('A')

    result = schema.validate('abc')
    assert result.valid?
    assert_equal 'email', result.annotations.first['annotation']

    assertion_schema = Senko.compile({ 'format' => 'email' }, format: :assertion)
    assert assertion_schema.valid?('a@example.com')
    refute assertion_schema.valid?('not email')
  end

  def test_stricter_standard_formats
    date_time = Senko.compile({ 'format' => 'date-time' }, format: :assertion)
    time = Senko.compile({ 'format' => 'time' }, format: :assertion)
    ipv4 = Senko.compile({ 'format' => 'ipv4' }, format: :assertion)
    uri_template = Senko.compile({ 'format' => 'uri-template' }, format: :assertion)

    assert date_time.valid?('2026-06-18T12:34:56Z')
    refute date_time.valid?('2026-06-18T12:34:56')
    assert time.valid?('12:34:56+09:00')
    refute time.valid?('12:34:56')
    assert ipv4.valid?('192.168.0.1')
    refute ipv4.valid?('999.168.0.1')
    assert uri_template.valid?('/users/{id}')
    refute uri_template.valid?('/users/{id')
  end

  def test_array_keywords
    schema = Senko.compile(
      'type' => 'array',
      'minItems' => 2,
      'maxItems' => 4,
      'uniqueItems' => true,
      'prefixItems' => [
        { 'type' => 'string' },
        { 'type' => 'integer' }
      ],
      'items' => { 'type' => 'boolean' },
      'contains' => { 'const' => true },
      'minContains' => 1,
      'maxContains' => 2
    )

    assert schema.valid?(['a', 1, true, false])
    refute schema.valid?(['a', 'b', true])
    refute schema.valid?(['a', 1, false])
    refute schema.valid?(['a', 1, true, true, true])
  end

  def test_object_keywords
    schema = Senko.compile(
      'type' => 'object',
      'required' => ['name'],
      'minProperties' => 1,
      'maxProperties' => 4,
      'properties' => {
        'name' => { 'type' => 'string' }
      },
      'patternProperties' => {
        '^x-' => { 'type' => 'integer' }
      },
      'additionalProperties' => false,
      'propertyNames' => { 'pattern' => '^(name|x-[a-z]+)$' },
      'dependentRequired' => {
        'x-age' => ['name']
      }
    )

    assert schema.valid?({ 'name' => 'senko', 'x-age' => 1 })
    refute schema.valid?({ 'x-age' => 1 })
    refute schema.valid?({ 'name' => 'senko', 'extra' => true })
    refute schema.valid?({ 'name' => 'senko', 'x-age' => 'old' })
  end

  def test_dependent_schemas
    schema = Senko.compile(
      'dependentSchemas' => {
        'credit_card' => {
          'required' => ['billing_address']
        }
      }
    )

    assert schema.valid?({ 'credit_card' => '1234', 'billing_address' => 'Tokyo' })
    refute schema.valid?({ 'credit_card' => '1234' })
  end

  def test_applicators
    all_of = Senko.compile('allOf' => [{ 'type' => 'string' }, { 'minLength' => 2 }])
    any_of = Senko.compile('anyOf' => [{ 'type' => 'integer' }, { 'const' => 'auto' }])
    one_of = Senko.compile('oneOf' => [{ 'type' => 'integer' }, { 'minimum' => 0 }])
    not_schema = Senko.compile('not' => { 'type' => 'null' })
    conditional = Senko.compile(
      'if' => { 'properties' => { 'kind' => { 'const' => 'named' } } },
      'then' => { 'required' => ['name'] },
      'else' => { 'required' => ['id'] }
    )

    assert all_of.valid?('ok')
    refute all_of.valid?('x')
    assert any_of.valid?('auto')
    refute any_of.valid?(true)
    assert one_of.valid?(-1)
    refute one_of.valid?(1)
    assert not_schema.valid?('x')
    refute not_schema.valid?(nil)
    assert conditional.valid?({ 'kind' => 'named', 'name' => 'senko' })
    assert conditional.valid?({ 'kind' => 'other', 'id' => 1 })
    refute conditional.valid?({ 'kind' => 'named' })
  end

  def test_discriminator_optimized_one_of
    schema = Senko.compile(
      'oneOf' => [
        {
          'type' => 'object',
          'required' => %w[kind bark],
          'properties' => {
            'kind' => { 'const' => 'dog' },
            'bark' => { 'type' => 'string' }
          }
        },
        {
          'type' => 'object',
          'required' => %w[kind meow],
          'properties' => {
            'kind' => { 'const' => 'cat' },
            'meow' => { 'type' => 'string' }
          }
        }
      ]
    )

    assert_equal :discriminator, schema.instructions.first.op
    assert schema.valid?({ 'kind' => 'dog', 'bark' => 'loud' })
    refute schema.valid?({ 'kind' => 'dog', 'meow' => 'quiet' })
    refute schema.valid?({ 'kind' => 'bird', 'chirp' => true })
  end

  def test_openapi_discriminator_mapping
    schema = Senko.compile(
      '$defs' => {
        'dog' => {
          'type' => 'object',
          'required' => %w[kind bark],
          'properties' => {
            'kind' => { 'type' => 'string' },
            'bark' => { 'type' => 'string' }
          }
        },
        'cat' => {
          'type' => 'object',
          'required' => %w[kind meow],
          'properties' => {
            'kind' => { 'type' => 'string' },
            'meow' => { 'type' => 'string' }
          }
        }
      },
      'discriminator' => {
        'propertyName' => 'kind',
        'mapping' => {
          'dog' => '#/$defs/dog',
          'cat' => '#/$defs/cat'
        }
      },
      'oneOf' => [
        { '$ref' => '#/$defs/dog' },
        { '$ref' => '#/$defs/cat' }
      ]
    )

    assert_equal :discriminator, schema.instructions.first.op
    assert schema.valid?({ 'kind' => 'dog', 'bark' => 'loud' })
    refute schema.valid?({ 'kind' => 'dog', 'meow' => 'quiet' })
  end

  def test_codegen_fast_valid_path
    schema = Senko.compile(
      {
        'type' => 'object',
        'required' => ['name'],
        'properties' => {
          'name' => { 'type' => 'string', 'minLength' => 2 }
        },
        'additionalProperties' => false
      },
      codegen: true
    )

    assert schema.valid?({ 'name' => 'ok' })
    refute schema.valid?({ 'name' => 'x' })
    refute schema.valid?({ 'name' => 'ok', 'extra' => true })
    refute schema.validate({ 'name' => 'x' }).valid?
  end

  def test_codegen_array_and_pattern_object_keywords
    array_schema = Senko.compile(
      {
        'type' => 'array',
        'prefixItems' => [{ 'type' => 'string' }],
        'items' => { 'type' => 'integer' },
        'contains' => { 'const' => 2 },
        'minContains' => 1
      },
      codegen: true
    )
    object_schema = Senko.compile(
      {
        'patternProperties' => {
          '^x-' => { 'type' => 'integer' }
        },
        'additionalProperties' => false,
        'dependentRequired' => {
          'x-age' => ['x-name']
        }
      },
      codegen: true
    )

    assert array_schema.valid?(['head', 1, 2])
    refute array_schema.valid?(['head', 1])
    refute array_schema.valid?([1, 2])
    assert object_schema.valid?({ 'x-age' => 1, 'x-name' => 2 })
    refute object_schema.valid?({ 'x-age' => 1 })
    refute object_schema.valid?({ 'y' => 1 })
  end

  def test_openapi_nullable
    schema = Senko.compile('type' => 'string', 'nullable' => true)

    assert schema.valid?('x')
    assert schema.valid?(nil)
    refute schema.valid?(1)
  end

  def test_refs
    schema = Senko.compile(
      '$defs' => {
        'name' => { 'type' => 'string', 'minLength' => 1 },
        'anchored' => { '$anchor' => 'positive', 'type' => 'integer', 'minimum' => 1 }
      },
      'type' => 'object',
      'properties' => {
        'name' => { '$ref' => '#/$defs/name' },
        'count' => { '$ref' => '#positive' }
      }
    )

    assert schema.valid?({ 'name' => 'senko', 'count' => 1 })
    refute schema.valid?({ 'name' => '', 'count' => 0 })
  end

  def test_id_based_relative_ref
    schema = Senko.compile(
      '$id' => 'https://example.com/schemas/root.json',
      '$defs' => {
        'name' => {
          '$id' => 'name.json',
          'type' => 'string',
          'minLength' => 2
        }
      },
      'properties' => {
        'name' => { '$ref' => 'name.json' }
      }
    )

    assert schema.valid?({ 'name' => 'ok' })
    refute schema.valid?({ 'name' => 'x' })
  end

  def test_fragment_ref_uses_current_id_resource
    schema = Senko.compile(
      '$id' => 'https://example.com/root.json',
      'properties' => {
        'thing' => {
          '$id' => 'thing.json',
          '$defs' => {
            'name' => { 'type' => 'string', 'minLength' => 2 }
          },
          'properties' => {
            'name' => { '$ref' => '#/$defs/name' }
          }
        }
      }
    )

    assert schema.valid?({ 'thing' => { 'name' => 'ok' } })
    refute schema.valid?({ 'thing' => { 'name' => 'x' } })
  end

  def test_dynamic_ref_and_recursive_ref
    dynamic_schema = Senko.compile(
      '$defs' => {
        'node' => {
          '$dynamicAnchor' => 'node',
          'type' => 'object',
          'properties' => {
            'child' => { '$dynamicRef' => '#node' }
          }
        }
      },
      '$ref' => '#/$defs/node'
    )
    recursive_schema = Senko.compile(
      '$recursiveAnchor' => true,
      'type' => 'object',
      'properties' => {
        'child' => { '$recursiveRef' => '#' }
      }
    )

    assert dynamic_schema.valid?({ 'child' => { 'child' => {} } })
    refute dynamic_schema.valid?({ 'child' => 1 })
    assert recursive_schema.valid?({ 'child' => { 'child' => {} } })
    refute recursive_schema.valid?({ 'child' => 1 })
  end

  def test_recursive_local_ref
    schema = Senko.compile(
      'type' => 'object',
      'properties' => {
        'child' => { '$ref' => '#' }
      }
    )

    assert schema.valid?({ 'child' => { 'child' => {} } })
    refute schema.valid?({ 'child' => 1 })
  end

  def test_registered_remote_refs
    schema = Senko.compile(
      { '$ref' => 'https://example.com/name.json' },
      schemas: {
        'https://example.com/name.json' => { 'type' => 'string' }
      }
    )

    assert schema.valid?('senko')
    refute schema.valid?(1)
  end

  def test_unevaluated_keywords
    object_schema = Senko.compile(
      'properties' => { 'name' => { 'type' => 'string' } },
      'unevaluatedProperties' => false
    )
    array_schema = Senko.compile(
      'prefixItems' => [{ 'type' => 'string' }],
      'unevaluatedItems' => false
    )

    assert object_schema.valid?({ 'name' => 'senko' })
    refute object_schema.valid?({ 'name' => 'senko', 'extra' => 1 })
    assert array_schema.valid?(['senko'])
    refute array_schema.valid?(['senko', 1])
  end

  def test_unevaluated_merges_all_successful_any_of_annotations
    schema = Senko.compile(
      'anyOf' => [
        { 'properties' => { 'a' => { 'type' => 'integer' } } },
        { 'properties' => { 'b' => { 'type' => 'integer' } } }
      ],
      'unevaluatedProperties' => false
    )

    assert schema.valid?({ 'a' => 1, 'b' => 2 })
    refute schema.valid?({ 'a' => 1, 'c' => 3 })
  end

  def test_draft7_keyword_normalization
    tuple_schema = Senko.compile(
      {
        '$schema' => 'http://json-schema.org/draft-07/schema#',
        'items' => [{ 'type' => 'string' }],
        'additionalItems' => false
      }
    )
    dependency_schema = Senko.compile(
      {
        '$schema' => 'http://json-schema.org/draft-07/schema#',
        'definitions' => {
          'non_empty' => { 'type' => 'string', 'minLength' => 1 }
        },
        'dependencies' => {
          'a' => ['b'],
          'c' => { 'properties' => { 'c' => { '$ref' => '#/$defs/non_empty' } } }
        }
      }
    )

    assert tuple_schema.valid?(['x'])
    refute tuple_schema.valid?(['x', 1])
    assert dependency_schema.valid?({ 'a' => 1, 'b' => 2, 'c' => 'ok' })
    refute dependency_schema.valid?({ 'a' => 1 })
    refute dependency_schema.valid?({ 'c' => '' })
  end

  def test_draft4_boolean_exclusive_bounds_and_id
    schema = Senko.compile(
      {
        '$schema' => 'http://json-schema.org/draft-04/schema#',
        'id' => 'https://example.com/root.json',
        'definitions' => {
          'positive' => {
            'type' => 'number',
            'minimum' => 0,
            'exclusiveMinimum' => true
          }
        },
        '$ref' => '#/$defs/positive'
      }
    )

    assert schema.valid?(1)
    refute schema.valid?(0)
  end
end

class SenkoNativeTest < Minitest::Test
  def test_native_hot_path_when_extension_is_available
    skip 'native extension is not built' unless defined?(Senko::Native) && Senko::Native.respond_to?(:type_mask)

    assert_equal Senko::Instructions::TYPE_STRING, Senko::Native.type_mask('x')
    assert_equal 3, Senko::Native.string_length('abc')
    assert Senko::Native.numeric_lte?(1, 1)
    assert Senko::Native.unique_array?([{ 'a' => 1 }, { 'a' => 2 }])
    refute Senko::Native.unique_array?([{ 'a' => 1 }, { 'a' => 1.0 }])
  end
end
