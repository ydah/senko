# frozen_string_literal: true

module Senko
  class Vocabulary
    attr_reader :custom_keywords

    def initialize(custom_keywords = {})
      @custom_keywords = custom_keywords || {}
    end

    def custom?(keyword)
      @custom_keywords.key?(keyword)
    end

    def validator_for(keyword)
      @custom_keywords[keyword]
    end

    def register(keyword, validator)
      raise ArgumentError, 'keyword validator must respond to call' unless validator.respond_to?(:call)

      @custom_keywords[keyword.to_s] = validator
    end
  end
end
