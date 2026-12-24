# frozen_string_literal: true

require 'cucumber/messages'
require 'cucumber/messages/helpers/time_conversion'

module Cucumber
  module Core
    module Test
      module Result
        # NB: This doesn't inherit from Raisable because it is not raised in a step definition, but rather is the result
        # of a step definition raising an exception. As such it needs to be handled VERY differently!
        class Failed
          include BooleanMethods

          attr_reader :duration, :exception

          def self.ok?
            false
          end

          def initialize(duration, exception)
            @duration = duration
            @exception = exception
          end

          def describe_to(visitor, *)
            visitor.failed(*)
            visitor.duration(duration, *)
            visitor.exception(exception, *)
            self
          end

          def to_message
            Cucumber::Messages::TestStepResult.new(
              status: status,
              duration: duration.to_message_duration,
              message: exception.message,
              exception: exception_sub_message
            )
          end

          def status
            Cucumber::Messages::TestStepResultStatus::FAILED
          end

          def to_s
            '✗'
          end

          def to_sym
            :failed
          end

          def with_duration(new_duration)
            self.class.new(new_duration, exception)
          end

          def with_appended_backtrace(step)
            exception.backtrace << step.backtrace_line if step.respond_to?(:backtrace_line)
            self
          end

          def with_filtered_backtrace(filter)
            self.class.new(duration, filter.new(exception.dup).exception)
          end

          private

          def exception_sub_message
            Cucumber::Messages::Exception.new(
              type: exception.class.to_s,
              message: exception.message,
              stack_trace: exception_backtrace
            )
          end

          def exception_backtrace
            "#{exception.class}: #{exception.message}\n#{exception.backtrace&.join("\n")}"
          end
        end
      end
    end
  end
end
