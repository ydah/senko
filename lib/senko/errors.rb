# frozen_string_literal: true

module Senko
  class Error
    attr_reader :message, :instance_location, :keyword_location, :keyword, :schema, :data

    def initialize(message:, instance_location:, keyword_location:, keyword:, schema: nil, data: nil)
      @message = message
      @instance_location = instance_location
      @keyword_location = keyword_location
      @keyword = keyword
      @schema = schema
      @data = data
    end

    alias path instance_location
    alias schema_path keyword_location

    def to_h
      {
        'keywordLocation' => keyword_location,
        'instanceLocation' => instance_location,
        'error' => message
      }
    end
  end

  class CompileError < StandardError; end
  class CircularReferenceError < CompileError; end
  class UnresolvableRefError < CompileError; end
  class UnsupportedDialectError < CompileError; end

  class ValidationError < StandardError
    attr_reader :result

    def initialize(result)
      @result = result
      super('validation failed')
    end
  end
end
