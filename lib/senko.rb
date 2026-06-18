# frozen_string_literal: true

require 'json'

require_relative 'senko/cache'
require_relative 'senko/code_generator'
require_relative 'senko/compiler'
require_relative 'senko/dialect'
require_relative 'senko/errors'
require_relative 'senko/format'
require_relative 'senko/native'
require_relative 'senko/result'
require_relative 'senko/schema'
require_relative 'senko/validator'
require_relative 'senko/version'
require_relative 'senko/vocabulary'

module Senko
  GLOBAL_CACHE = Cache.new
  GLOBAL_FORMATS = {}
  GLOBAL_KEYWORDS = {}
  UNSET = Object.new
  @registry_version = 0

  module_function

  def compile(schema = UNSET, **options)
    schema, options = split_schema_keywords(options) if schema.equal?(UNSET)

    merged_options = merged_options(options)
    if cacheable?(schema, merged_options)
      GLOBAL_CACHE.fetch(cache_key(schema, merged_options)) { build_schema(schema, merged_options) }
    else
      build_schema(schema, merged_options)
    end
  end

  def compile_file(path, **options)
    compile(JSON.parse(File.read(path)), **options)
  end

  def valid?(schema, data, **options)
    compile(schema, **options).valid?(data)
  end

  def validate(schema, data, **options)
    compile(schema, **options).validate(data)
  end

  def valid_json?(schema, json, **options)
    compile(schema, **options).valid_json?(json)
  end

  def validate_json(schema, json, **options)
    compile(schema, **options).validate_json(json)
  end

  def clear_cache!
    GLOBAL_CACHE.clear
    nil
  end

  def register_format(name, callable = nil, &block)
    validator = callable || block
    raise ArgumentError, 'format validator must respond to call' unless validator.respond_to?(:call)

    GLOBAL_FORMATS[name.to_s] = validator
    touch_registry!
  end

  def register_keyword(name, callable = nil, &block)
    validator = callable || block
    raise ArgumentError, 'keyword validator must respond to call' unless validator.respond_to?(:call)

    GLOBAL_KEYWORDS[name.to_s] = validator
    touch_registry!
  end

  def clear_registry!
    GLOBAL_FORMATS.clear
    GLOBAL_KEYWORDS.clear
    touch_registry!
  end

  def registry_version
    @registry_version
  end

  def split_schema_keywords(keywords)
    schema = {}
    options = {}

    keywords.each do |key, value|
      if key.is_a?(Symbol) && Compiler::DEFAULT_OPTIONS.key?(key)
        options[key] = value
      else
        schema[key] = value
      end
    end

    return [keywords, {}] if schema.empty?

    [schema, options]
  end
  private_class_method :split_schema_keywords

  def merged_options(options)
    merged = Compiler::DEFAULT_OPTIONS.merge(options)
    merged[:custom_formats] = GLOBAL_FORMATS.merge(merged[:custom_formats] || {})
    merged[:custom_keywords] = GLOBAL_KEYWORDS.merge(merged[:custom_keywords] || {})
    merged[:registry_version] = registry_version
    merged
  end
  private_class_method :merged_options

  def touch_registry!
    @registry_version += 1
    clear_cache!
    nil
  end
  private_class_method :touch_registry!

  def build_schema(schema, options)
    instructions = Compiler.new(options).compile(schema)
    generated_validator = CodeGenerator.generate(schema) unless options[:codegen] == false
    Schema.new(
      source: schema,
      instructions: instructions,
      options: options,
      generated_validator: generated_validator
    )
  end
  private_class_method :build_schema

  def cacheable?(schema, options)
    !contains_callable?(schema) && !contains_callable?(options)
  end
  private_class_method :cacheable?

  def contains_callable?(value)
    if value.respond_to?(:call)
      true
    elsif value.is_a?(Hash)
      value.any? { |key, child| contains_callable?(key) || contains_callable?(child) }
    elsif value.is_a?(Array)
      value.any? { |child| contains_callable?(child) }
    else
      false
    end
  end
  private_class_method :contains_callable?

  def cache_key(schema, options)
    JSON.generate(canonical([schema, options]))
  end
  private_class_method :cache_key

  def canonical(value)
    case value
    when Hash
      value.keys.sort_by(&:to_s).map { |key| [key.to_s, canonical(value[key])] }
    when Array
      value.map { |child| canonical(child) }
    when Symbol
      value.to_s
    else
      value
    end
  end
  private_class_method :canonical
end
