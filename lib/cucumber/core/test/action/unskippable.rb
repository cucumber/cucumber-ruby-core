# frozen_string_literal: true

require_relative '../result'
require_relative 'defined'

module Cucumber
  module Core
    module Test
      module Action
        class Unskippable < Defined
          def skip(*)
            execute(*)
          end
        end
      end
    end
  end
end
