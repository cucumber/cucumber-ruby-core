# frozen_string_literal: true

require 'cucumber/core/test/step'
require_relative 'test_step_types'

RSpec.shared_context 'with different types of test cases' do
  include_context 'with different types of test steps'

  let(:passing_test_case) { Cucumber::Core::Test::Case.new(id: 1, name: 'Passing Test', test_steps: [passing_step], location: double, parent_locations: double, tags: [], language: 'en', around_hooks: []) }
  let(:failing_test_case) { Cucumber::Core::Test::Case.new(id: 2, name: 'Failing Test', test_steps: [failing_step], location: double, parent_locations: double, tags: [], language: 'en', around_hooks: []) }
  let(:pending_test_case) { Cucumber::Core::Test::Case.new(id: 3, name: 'Pending Test', test_steps: [pending_step], location: double, parent_locations: double, tags: [], language: 'en', around_hooks: []) }
end
