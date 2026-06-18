# frozen_string_literal: true

module Senko
  class Compiler
    class Optimizer
      def optimize(instructions, seen = {})
        return instructions if seen[instructions.object_id]

        seen[instructions.object_id] = true
        begin
          instructions.flat_map do |instruction|
            optimized = optimize_instruction(instruction, seen)
            next [] if removable?(optimized)

            inlineable?(optimized) ? optimized.payload[:schemas].first : [optimized]
          end
        ensure
          seen.delete(instructions.object_id)
        end
      end

      private

      def optimize_instruction(instruction, seen)
        payload = optimize_payload(instruction.payload, seen)
        instruction.class.new(
          op: instruction.op,
          payload: payload,
          keyword_location: instruction.keyword_location,
          schema: instruction.schema
        )
      end

      def optimize_payload(payload, seen)
        return payload unless payload.is_a?(Hash)

        payload.transform_values do |value|
          case value
          when Array
            optimize_array_value(value, seen)
          when Hash
            optimize_hash_value(value, seen)
          else
            value
          end
        end
      end

      def optimize_array_value(value, seen)
        if value.all?(Instruction)
          optimize(value, seen)
        elsif value.all? { |item| instruction_array?(item) }
          value.map { |item| optimize(item, seen) }
        else
          value
        end
      end

      def optimize_hash_value(value, seen)
        value.transform_values do |child|
          instruction_array?(child) ? optimize(child, seen) : child
        end
      end

      def instruction_array?(value)
        value.is_a?(Array) && value.all?(Instruction)
      end

      def removable?(instruction)
        (instruction.op == :min_length && instruction.payload[:limit].zero?) ||
          (instruction.op == :min_items && instruction.payload[:limit].zero?) ||
          (instruction.op == :min_properties && instruction.payload[:limit].zero?)
      end

      def inlineable?(_instruction)
        false
      end
    end
  end
end
