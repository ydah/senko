# frozen_string_literal: true

module Senko
  module Dialect
    DEFAULT = :'2020-12'

    DIALECT_MAP = {
      'https://json-schema.org/draft/2020-12/schema' => :'2020-12',
      'https://json-schema.org/draft/2020-12/schema#' => :'2020-12',
      'https://json-schema.org/draft/2019-09/schema' => :'2019-09',
      'https://json-schema.org/draft/2019-09/schema#' => :'2019-09',
      'http://json-schema.org/draft-07/schema#' => :'draft-07',
      'http://json-schema.org/draft-07/schema' => :'draft-07',
      'http://json-schema.org/draft-06/schema#' => :'draft-06',
      'http://json-schema.org/draft-06/schema' => :'draft-06',
      'http://json-schema.org/draft-04/schema#' => :'draft-04',
      'http://json-schema.org/draft-04/schema' => :'draft-04'
    }.freeze

    SUPPORTED = %i[2020-12 2019-09 draft-07 draft-06 draft-04].freeze

    module_function

    def detect(schema, explicit_draft = nil)
      draft = explicit_draft || schema_draft(schema) || DEFAULT
      normalized = normalize_name(draft)
      unless SUPPORTED.include?(normalized)
        raise UnsupportedDialectError,
              "unsupported JSON Schema dialect: #{draft.inspect}"
      end

      normalized
    end

    def schema_draft(schema)
      return nil unless schema.is_a?(Hash)

      value = schema['$schema'] || schema[:$schema]
      DIALECT_MAP[value]
    end

    def normalize_name(name)
      case name
      when :'2020-12', :draft202012, '2020-12', 'draft202012'
        :'2020-12'
      when :'2019-09', :draft201909, '2019-09', 'draft201909'
        :'2019-09'
      when :'draft-07', :draft07, 'draft-07', 'draft07'
        :'draft-07'
      when :'draft-06', :draft06, 'draft-06', 'draft06'
        :'draft-06'
      when :'draft-04', :draft04, 'draft-04', 'draft04'
        :'draft-04'
      else
        name
      end
    end
  end
end
