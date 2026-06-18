# frozen_string_literal: true

require_relative 'errors'

module Senko
  class Result
    attr_reader :errors, :annotations

    def initialize(fail_fast: false)
      @fail_fast = fail_fast
      @errors = []
      @annotations = []
    end

    def valid?
      @errors.empty?
    end

    def fail_fast?
      @fail_fast
    end

    def add_error(error)
      @errors << error
    end

    def add_annotation(annotation)
      @annotations << annotation
    end

    def to_basic
      payload = { 'valid' => valid? }
      payload['errors'] = @errors.map(&:to_h) unless valid?
      payload
    end

    def to_detailed
      {
        'valid' => valid?,
        'keywordLocation' => '',
        'instanceLocation' => '',
        'errors' => @errors.map(&:to_h)
      }.tap do |payload|
        payload.delete('errors') if valid?
      end
    end

    def to_verbose
      payload = to_detailed
      payload['annotations'] = @annotations unless @annotations.empty?
      payload['errors'] = @errors.map { |error| verbose_error(error) } unless valid?
      payload
    end

    private

    def verbose_error(error)
      error.to_h.merge(
        'keyword' => error.keyword,
        'schema' => error.schema,
        'data' => error.data
      )
    end
  end
end
