# frozen_string_literal: true

require 'cucumber/core/gherkin/writer'
require 'cucumber/core'
require 'cucumber/core/test/filters/locations_filter'
require 'timeout'
require 'cucumber/core/test/location'

describe Cucumber::Core::Test::LocationsFilter do
  include Cucumber::Core::Gherkin::Writer
  include Cucumber::Core

  let(:file) { 'features/path/to/the.feature' }
  let(:spy_receiver) do
    Class.new do
      def test_case(test_case)
        test_cases << test_case
      end

      def done; end

      def test_case_locations
        test_cases.map(&:location)
      end

      def test_cases
        @test_cases ||= []
      end
    end
  end
  let(:receiver) { spy_receiver.new }

  let(:doc) do
    Cucumber::Core::Gherkin::Document.new(file, <<-FEATURE)
      Feature:
        Background:
          Given background

        Scenario: one
          Given one a

        # comment
        @tags
        Scenario: two
          Given two a
          And two b

        Scenario: three
          Given three b

        Scenario: with docstring
          Given a docstring
            """
            this is a docstring
            """

        Scenario: with a table
          Given a table
            | a | b |
            | 1 | 2 |
            | 3 | 4 |

        Rule: A rule with a background
          Background: A background rule
            Given background

          Scenario: with a rule and background
            Given a rule with a background

          Scenario: another with a rule and background
            Given a rule with a background

        Rule: A rule without a background
          Scenario: with a rule and no background
            Given a rule without a background

          Scenario: another with a rule and no background
            Given a rule without a background
    FEATURE
  end

  def to_location(file, line = nil)
    Cucumber::Core::Test::Location.new(file, line)
  end

  def test_case_named(name)
    test_cases.detect { |tc| tc.name == name }
  end

  it 'filters by the given locations' do
    locations = [to_location(file, 5), to_location(file, 10), to_location(file, 14)]
    filter = described_class.new(locations)
    compile([doc], receiver, [filter])
    expect(receiver.test_case_locations).to eq(locations)
  end

  context 'when the same file is referred to by different paths' do
    it 'matches a filter location with a leading ./ to test cases in the file' do
      filter = described_class.new([to_location("./#{file}", 5)])
      compile([doc], receiver, [filter])
      expect(receiver.test_case_locations).to eq([to_location(file, 5)])
    end

    it 'matches a wildcard filter location with a leading ./ to all test cases in the file' do
      filter = described_class.new([to_location("./#{file}")])
      compile([doc], receiver, [filter])
      expect(receiver.test_case_locations).to eq(
        [
          to_location(file, 5), to_location(file, 10), to_location(file, 14), to_location(file, 17),
          to_location(file, 23), to_location(file, 33), to_location(file, 36), to_location(file, 40),
          to_location(file, 43)
        ]
      )
    end

    it 'matches a filter location to test cases in a document whose uri has a leading ./' do
      doc_with_relative_uri = Cucumber::Core::Gherkin::Document.new("./#{file}", doc.body)
      filter = described_class.new([to_location(file, 5)])
      compile([doc_with_relative_uri], receiver, [filter])
      expect(receiver.test_case_locations).to eq([to_location(file, 5)])
    end
  end

  it 'returns all locations in a specific file when a specific line is omitted' do
    filter = described_class.new([to_location(file)])
    compile([doc], receiver, [filter])
    expect(receiver.test_case_locations).to eq(
      [
        to_location(file, 5), to_location(file, 10), to_location(file, 14), to_location(file, 17),
        to_location(file, 23), to_location(file, 33), to_location(file, 36), to_location(file, 40),
        to_location(file, 43)
      ]
    )
  end

  describe 'matching location' do
    let(:test_cases) do
      receiver = double.as_null_object
      result = []
      allow(receiver).to receive(:test_case) { |test_case| result << test_case }
      compile([doc], receiver)
      result
    end

    context 'with a scenario' do
      it 'matches the feature keyword location to all scenarios' do
        locations = [to_location(file, 1)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq(test_cases.map(&:location))
      end

      it 'matches the feature background keyword location to all scenarios' do
        locations = [to_location(file, 2)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq(test_cases.map(&:location))
      end

      it 'matches a feature background step keyword location to all scenarios' do
        locations = [to_location(file, 3)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq(test_cases.map(&:location))
      end

      it 'matches a rule keyword location (containing a background), to all of the scenarios contained in the rule' do
        locations = [to_location(file, 29)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq(
          [
            test_case_named('with a rule and background').location,
            test_case_named('another with a rule and background').location
          ]
        )
      end

      it 'matches a rule background keyword location to all of the scenarios contained in the rule' do
        locations = [to_location(file, 30)]
        filter = described_class.new(locations)
        compile [doc], receiver, [filter]
        expect(receiver.test_case_locations).to eq(
          [
            test_case_named('with a rule and background').location,
            test_case_named('another with a rule and background').location
          ]
        )
      end

      it 'matches a rule background step keyword location to all of the scenarios contained in the rule' do
        locations = [to_location(file, 31)]
        filter = described_class.new(locations)
        compile [doc], receiver, [filter]
        expect(receiver.test_case_locations).to eq(
          [
            test_case_named('with a rule and background').location,
            test_case_named('another with a rule and background').location
          ]
        )
      end

      it 'matches a rule keyword location (without a background), to all of the scenarios contained in the rule' do
        locations = [to_location(file, 39)]
        filter = described_class.new(locations)
        compile [doc], receiver, [filter]
        expect(receiver.test_case_locations).to eq(
          [
            test_case_named('with a rule and no background').location,
            test_case_named('another with a rule and no background').location
          ]
        )
      end

      it 'matches a scenario location to the scenario' do
        location = test_case_named('two').location
        filter = described_class.new([location])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('two').location])
      end

      it 'matches multiple locations, ignoring whitespace locations' do
        locations = [to_location(file, 5), to_location(file, 10), to_location(file, 7)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq(
          [
            test_case_named('one').location,
            test_case_named('two').location
          ]
        )
      end

      it 'matches the first scenario step location to the scenario' do
        locations = [to_location(file, 11)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('two').location])
      end

      it 'matches the last scenario step location to the scenario' do
        locations = [to_location(file, 12)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('two').location])
      end

      it "matches a scenario's tag location to the scenario" do
        locations = [to_location(file, 9)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('two').location])
      end

      it 'does not match a whitespace location to any scenarios' do
        locations = [to_location(file, 13)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([])
      end
    end

    context 'with a docstring' do
      it 'matches a location at the start the docstring' do
        locations = [to_location(file, 17)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])

        expect(receiver.test_case_locations).to eq([test_case_named('with docstring').location])
      end

      it 'matches a location in the middle of the docstring' do
        locations = [to_location(file, 18)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])

        expect(receiver.test_case_locations).to eq([test_case_named('with docstring').location])
      end

      it 'matches a location at the end of the docstring' do
        locations = [to_location(file, 19)]
        filter = described_class.new(locations)
        compile([doc], receiver, [filter])

        expect(receiver.test_case_locations).to eq([test_case_named('with docstring').location])
      end
    end

    context 'with a table' do
      let(:test_case) { test_cases.detect { |tc| tc.name == 'with a table' } }

      it 'matches a location at the start of the table' do
        filter = described_class.new([to_location(file, 23)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('with a table').location])
      end

      it 'matches a location at the middle of the table' do
        filter = described_class.new([to_location(file, 24)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('with a table').location])
      end

      it 'matches a location at the end of the table' do
        filter = described_class.new([to_location(file, 25)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('with a table').location])
      end
    end

    context 'with duplicate locations in the filter' do
      it 'matches each test case only once' do
        location_tc_two = test_case_named('two').location
        location_tc_one = test_case_named('one').location
        location_last_step_tc_two = to_location(file, 12)
        filter = described_class.new([location_tc_two, location_tc_one, location_last_step_tc_two])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case_named('two').location, test_case_named('one').location])
      end
    end

    context 'with a scenario outline' do
      let(:doc) do
        Cucumber::Core::Gherkin::Document.new(file, <<-FEATURE)
        Feature:

          Scenario: one
            Given one a

          # comment on line 6
          @tag-on-line-7
          Scenario Outline: two <arg>
            Given two a
            And two <arg>
              """
              docstring
              """

            # comment on line 15
            @tag-on-line-16
            Examples: x1
              | arg |
              | b   |

            Examples: x2
              | arg |
              | c   |
              | d   |

          Scenario: three
            Given three b
        FEATURE
      end

      let(:test_case) { test_cases.detect { |tc| tc.name == 'two b' } }

      it 'matches the feature line to all scenarios' do
        filter = described_class.new([to_location(file, 1)])
        compile [doc], receiver, [filter]
        expect(receiver.test_case_locations).to eq(test_cases.map(&:location))
      end

      it 'matches row location to the test case of the row' do
        filter = described_class.new([to_location(file, 19)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([test_case.location])
      end

      it 'matches outline location with the all test cases of all the tables' do
        filter = described_class.new([to_location(file, 8)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations.map(&:line)).to eq([19, 23, 24])
      end

      it 'matches a location on a step of the scenario outline with all test cases of all the tables' do
        filter = described_class.new([to_location(file, 10)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations.map(&:line)).to eq([19, 23, 24])
      end

      it "matches a location on the scenario outline's tags with all test cases of all the tables" do
        filter = described_class.new([to_location(file, 7)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations.map(&:line)).to eq([19, 23, 24])
      end

      it 'does not match the location of the examples keyword line' do
        filter = described_class.new([to_location(file, 17)])
        compile([doc], receiver, [filter])
        expect(receiver.test_case_locations).to eq([])
      end
    end
  end

  context 'when under extreme load', :slow do
    let(:number_of_features) { 50 }
    let(:number_of_scenarios_per_feature) { 50 }
    let(:docs) do
      50.times.map do |feature_number|
        gherkin("features/test_#{feature_number}.feature") do
          feature do
            50.times.each do |scenario_number|
              scenario "scenario #{scenario_number}" do
                step 'text'
              end
            end
          end
        end
      end
    end
    let(:locations) do
      50.times.map do |feature_number|
        50.times.map do |scenario_number|
          scenario_line = 3 + (scenario_number * 3)
          Cucumber::Core::Test::Location.new("features/test_#{feature_number}.feature", scenario_line)
        end
      end.flatten
    end
    let(:max_duration_ms) { defined?(JRUBY_VERSION) ? 25_000 : 10_000 }

    it 'filters all test cases within an appropriate time' do
      filter = described_class.new(locations)
      Timeout.timeout(max_duration_ms / 1000.0) do
        compile(docs, receiver, [filter])
      end
      expect(receiver.test_cases.length).to eq(number_of_features * number_of_scenarios_per_feature)
    end
  end
end
