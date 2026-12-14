# frozen_string_literal: true

require_relative '../location'
require_relative '../result'
require_relative '../timer'

module Cucumber
  module Core
    module Test
      module Action
        class Defined
          attr_reader :location

          def initialize(location = nil, &block)
            raise ArgumentError, 'Passing a block to execute the action is mandatory.' unless block

            @location = location || Test::Location.new(*block.source_location[0..1])
            @block = block
            @timer = Timer.new
          end

          def execute(*)
            @timer.start
            @block.call(*)
            passed
          rescue Result::Raisable => e
            e.with_duration(@timer.duration)
          rescue Exception => e
            # We rescue Exception here because we want to catch all exceptions, irrespective of type
            # This ensures that the running process doesn't get killed by an exception that occurs in a step definition,
            # and that the test suite can continue to run.
            #
            # Naturally we will want to present a failure (For whatever reason - such as a spec failure), which is what
            # this rescue block does. It wraps the exception in a Result::Failed, which is then returned to the caller.
            failed(e)
          end

          def inspect
            "#<#{self.class}: #{location}>"
          end

          def skip(*)
            skipped
          end

          private

          def passed
            Result::Passed.new(@timer.duration)
          end

          def failed(exception)
            Result::Failed.new(@timer.duration, exception)
          end

          def skipped
            Result::Skipped.new
          end
        end
      end
    end
  end
end
