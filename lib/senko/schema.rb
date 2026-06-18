# frozen_string_literal: true

require 'json'

require_relative 'errors'
require_relative 'validator'

module Senko
  class Schema
    attr_reader :source, :instructions, :options

    def initialize(source:, instructions:, options:, generated_validator: nil)
      @source = source
      @instructions = instructions
      @options = options
      @generated_validator = generated_validator
      @validator = Validator.new(options)
      @track_evaluation = Validator.requires_evaluation_tracking?(instructions)
    end

    def valid?(data)
      return @generated_validator.call(data) if @generated_validator

      @validator.valid?(@instructions, data, track_evaluation: @track_evaluation)
    end

    def validate(data, fail_fast: @options[:fail_fast])
      @validator.validate(@instructions, data, fail_fast: fail_fast)
    end

    def valid_json?(json)
      validate_json(json, fail_fast: true).valid?
    end

    def validate_json(json, fail_fast: @options[:fail_fast])
      validate(JSON.parse(json), fail_fast: fail_fast)
    rescue JSON::ParserError => e
      result = Result.new(fail_fast: fail_fast)
      result.add_error(
        Error.new(
          message: "invalid JSON: #{e.message}",
          instance_location: '',
          keyword_location: '',
          keyword: 'parse',
          data: json
        )
      )
      result
    end

    def validate!(data)
      result = validate(data, fail_fast: true)
      raise ValidationError, result unless result.valid?

      data
    end
  end
end
