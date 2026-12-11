# frozen_string_literal: true

require 'cucumber/messages'
require 'cucumber/messages/helpers/time_conversion'

module Cucumber
  module Core
    module Test
      module Result
        class Undefined < Raisable
          def self.ok?
            false
          end

          def describe_to(visitor, *)
            visitor.undefined(*)
            visitor.duration(duration, *)
            self
          end

          def status
            Cucumber::Messages::TestStepResultStatus::UNDEFINED
          end

          def to_s
            '?'
          end

          def to_sym
            :undefined
          end
        end
      end
    end
  end
end
