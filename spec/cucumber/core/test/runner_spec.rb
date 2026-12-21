# frozen_string_literal: true

require 'cucumber/core/test/around_hook'
require 'cucumber/core/test/hook_step'
require 'cucumber/core/test/case'
require 'cucumber/core/test/step'
require 'cucumber/core/event_bus'

require 'support/duration_matcher'

describe Cucumber::Core::Test::Runner do
  include_context 'with different types of test steps'

  let(:test_case)        { Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: test_steps, location: double, parent_locations: double, tags: double, language: double) }
  let(:runner)           { described_class.new(event_bus) }
  let(:event_bus)        { double.as_null_object }

  before { allow(event_bus).to receive(:test_case_started) }

  context 'when reporting the duration of a test case' do
    before do
      allow(Cucumber::Core::Test::Timer::MonotonicTime).to receive(:time_in_nanoseconds).and_return(525_702_744_080_000, 525_702_744_080_001)
    end

    context 'with a passing test case' do
      let(:test_steps) { [passing_step] }

      it 'records the nanoseconds duration of the execution on the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.duration).to be_duration(1)
        end
        test_case.describe_to(runner)
      end
    end

    context 'with a failing test case' do
      let(:test_steps) { [failing_step] }

      it 'records the nanoseconds duration of the execution on the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.duration).to be_duration(1)
        end
        test_case.describe_to(runner)
      end
    end
  end

  context 'when reporting the exception that failed a test case' do
    let(:test_steps) { [failing_step] }

    it 'sets the exception on the `Cucumber::Core::Test::Result::Failed` instance' do
      allow(event_bus).to receive(:before_test_case)
      allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
        expect(result.exception).to be_a StandardError
      end
      test_case.describe_to(runner)
    end
  end

  context 'without steps' do
    let(:test_steps) { [] }

    it 'emits a `test_case_started` event before running the test case' do
      expect(event_bus).to receive(:test_case_started).with(test_case)

      test_case.describe_to(runner)
    end

    it 'emits the `test_case_finished` event after running the the test case' do
      expect(event_bus).to receive(:test_case_finished)

      test_case.describe_to(runner)
    end

    it 'reports the `test_case` inside the `test_case_finished` event' do
      allow(event_bus).to receive(:test_case_finished) do |reported_test_case, _result|
        expect(reported_test_case).to eq(test_case)
      end
      test_case.describe_to(runner)
    end

    it 'reports that the test result was undefined inside the `test_case_finished` event' do
      allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
        expect(result).to be_undefined
      end
      test_case.describe_to(runner)
    end
  end

  context 'with steps' do
    context 'with steps that all pass' do
      let(:test_steps) { [passing_step, passing_step] }

      it 'emits the `test_case_finished` event' do
        expect(event_bus).to receive(:test_case_finished)

        test_case.describe_to(runner)
      end

      it 'reports that the test result was passed inside the `test_case_finished` event' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_passed
        end
        test_case.describe_to(runner)
      end
    end

    context 'with an undefined step' do
      let(:test_steps) { [undefined_step] }

      it 'emits the `test_case_finished` event' do
        expect(event_bus).to receive(:test_case_finished)

        test_case.describe_to(runner)
      end

      it 'reports that the test result was undefined inside the `test_case_finished` event' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_undefined
        end

        test_case.describe_to(runner)
      end

      it 'sets the message on the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.message).to eq('Undefined step: "step name"')
        end
        allow(undefined_step).to receive(:text).and_return('step name')

        test_case.describe_to(runner)
      end

      it 'appends the backtrace of the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.backtrace).to eq(['step line'])
        end
        allow(undefined_step).to receive(:backtrace_line).and_return('step line')

        test_case.describe_to(runner)
      end
    end

    context 'with a pending step' do
      let(:test_steps) { [pending_step] }

      it 'emits the `test_case_finished` event' do
        expect(event_bus).to receive(:test_case_finished)

        test_case.describe_to(runner)
      end

      it 'reports that the test result was pending inside the `test_case_finished` event' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_pending
        end
        test_case.describe_to(runner)
      end

      it 'appends the backtrace of the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.backtrace.last).to eq('step line')
        end
        allow(pending_step).to receive(:backtrace_line).and_return('step line')

        test_case.describe_to(runner)
      end
    end

    context 'with a skipping step' do
      let(:test_steps) { [skipping_step] }

      it 'emits the `test_case_finished` event' do
        expect(event_bus).to receive(:test_case_finished)

        test_case.describe_to(runner)
      end

      it 'reports that the test result was skipped inside the `test_case_finished` event' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_skipped
        end
        test_case.describe_to(runner)
      end

      it 'appends the backtrace of the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.backtrace.last).to eq('step line')
        end
        allow(skipping_step).to receive(:backtrace_line).and_return('step line')

        test_case.describe_to(runner)
      end
    end

    context 'with failing steps' do
      let(:test_steps) { [failing_step] }

      it 'emits the `test_case_finished` event' do
        expect(event_bus).to receive(:test_case_finished)

        test_case.describe_to(runner)
      end

      it 'reports that the test result was failed inside the `test_case_finished` event' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_failed
        end
        test_case.describe_to(runner)
      end

      it 'appends the backtrace of the exception of the result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.exception.backtrace.last).to eq('step line')
        end
        allow(failing_step).to receive(:backtrace_line).and_return('step line')

        test_case.describe_to(runner)
      end
    end

    context 'with an initial failing step' do
      let(:test_steps) { [failing_step, passing_step] }

      it 'emits the test_step_finished event with a failed result' do
        expect(event_bus).to receive(:test_step_finished).with(failing_step, anything) do |_reported_test_step, result|
          expect(result).to be_failed
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with a skipped result' do
        expect(event_bus).to receive(:test_step_finished).with(passing_step, anything) do |_reported_test_step, result|
          expect(result).to be_skipped
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with a failed result' do
        allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_failed
          expect(result.exception).to be_a StandardError
        end
        test_case.describe_to(runner)
      end

      it 'skips, rather than executing the second step' do
        expect(passing_step).not_to receive(:execute)

        allow(passing_step).to receive(:skip).and_return(Cucumber::Core::Test::Result::Skipped.new)
        test_case.describe_to(runner)
      end
    end

    context 'with an initial undefined step' do
      let(:test_steps) { [undefined_step, passing_step] }

      it 'emits a test_step_finished event when executing an undefined step' do
        expect(event_bus).to receive(:test_step_finished).with(undefined_step, anything) do |reported_test_step, _result|
          expect(reported_test_step).to be_a(Cucumber::Core::Test::Step)
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with an undefined result' do
        expect(event_bus).to receive(:test_step_finished).with(undefined_step, anything) do |_reported_test_step, result|
          expect(result).to be_undefined
        end
        test_case.describe_to(runner)
      end

      it 'skips, rather than executing the second step' do
        expect(passing_step).not_to receive(:execute)

        allow(passing_step).to receive(:skip).and_return(Cucumber::Core::Test::Result::Skipped.new)
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event when executing a skipped step' do
        expect(event_bus).to receive(:test_step_finished).with(passing_step, anything) do |reported_test_step, _result|
          expect(reported_test_step).to be_a(Cucumber::Core::Test::Step)
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with a skipped result' do
        expect(event_bus).to receive(:test_step_finished).with(passing_step, anything) do |_reported_test_step, result|
          expect(result).to be_skipped
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with an undefined result' do
        expect(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_undefined
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with an exception object' do
        expect(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.exception).to be_a StandardError
        end
        test_case.describe_to(runner)
      end
    end

    context 'with an undefined step and a subsequent ambiguous step' do
      let(:test_steps) { [undefined_step, ambiguous_step] }

      it 'emits a test_step_finished event when executing an undefined step' do
        expect(event_bus).to receive(:test_step_finished).with(undefined_step, anything) do |reported_test_step, _result|
          expect(reported_test_step).to be_a(Cucumber::Core::Test::Step)
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with an undefined result' do
        expect(event_bus).to receive(:test_step_finished).with(undefined_step, anything) do |_reported_test_step, result|
          expect(result).to be_undefined
        end
        test_case.describe_to(runner)
      end

      it 'skips, rather than executing the second step' do
        expect(passing_step).not_to receive(:execute)

        allow(passing_step).to receive(:skip).and_return(Cucumber::Core::Test::Result::Skipped.new)
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event when executing a skipped step' do
        expect(event_bus).to receive(:test_step_finished).with(ambiguous_step, anything) do |reported_test_step, _result|
          expect(reported_test_step).to be_a(Cucumber::Core::Test::Step)
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with an ambiguous result' do
        expect(event_bus).to receive(:test_step_finished).with(ambiguous_step, anything) do |_reported_test_step, result|
          expect(result).to be_ambiguous
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with an ambiguous result' do
        expect(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_ambiguous
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with an exception object' do
        expect(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.exception).to be_a StandardError
        end
        test_case.describe_to(runner)
      end
    end

    context 'with a failing after hook' do
      let(:test_steps) { [undefined_step, failing_hook] }

      it 'emits a test_step_finished event when executing an undefined step' do
        expect(event_bus).to receive(:test_step_finished).with(undefined_step, anything) do |reported_test_step, _result|
          expect(reported_test_step).to be_a(Cucumber::Core::Test::Step)
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with an undefined result' do
        expect(event_bus).to receive(:test_step_finished).with(undefined_step, anything) do |_reported_test_step, result|
          expect(result).to be_undefined
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_step_finished event with a failing result' do
        expect(event_bus).to receive(:test_step_finished).with(failing_hook, anything) do |_reported_test_step, result|
          expect(result).to be_failed
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with a failing result' do
        expect(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result).to be_failed
        end
        test_case.describe_to(runner)
      end

      it 'emits a test_case_finished event with an exception object' do
        expect(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
          expect(result.exception).to be_a StandardError
        end
        test_case.describe_to(runner)
      end

      it 'calls skip, rather than execute on test step of the hook' do
        expect(failing_hook).not_to receive(:execute)

        allow(failing_hook).to receive(:skip).and_return(
          Cucumber::Core::Test::Result::Failed.new(
            Cucumber::Core::Test::Result::UnknownDuration.new, instance_double(StandardError, backtrace: [], message: nil)
          )
        )
        test_case.describe_to(runner)
      end
    end
  end

  context 'with multiple test cases' do
    let(:first_test_case) { Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [failing_step], location: double, parent_locations: double, tags: double, language: double) }
    let(:last_test_case)  { Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [passing_step], location: double, parent_locations: double, tags: double, language: double) }
    let(:test_cases)      { [first_test_case, last_test_case] }

    it 'reports the results correctly for test cases after a failing test case' do
      allow(event_bus).to receive(:test_case_finished) do |reported_test_case, result|
        expect(result).to be_failed if reported_test_case == first_test_case
        expect(result).to be_passed if reported_test_case == last_test_case
      end.twice

      test_cases.each { |test_case| test_case.describe_to(runner) }
    end
  end

  context 'when passing the latest result to a mapping' do
    let(:hook_mapping) { Cucumber::Core::Test::Action::Unskippable.new { :no_op } }
    let(:after_hook) { Cucumber::Core::Test::HookStep.new(double, 'After Hook Step', double, hook_mapping) }
    let(:test_steps) { [failing_step, after_hook] }

    it 'passes a failed result when the scenario is failing' do
      allow(event_bus).to receive(:test_case_finished) do |_reported_test_case, result|
        expect(result).to be_failed
      end

      test_case.describe_to(runner)
    end
  end

  context 'with around hooks' do
    let(:passing_around_hook) do
      Cucumber::Core::Test::AroundHook.new(&:call)
    end
    let(:failing_around_hook) do
      Cucumber::Core::Test::AroundHook.new do |block|
        block.call
        raise StandardError
      end
    end

    it "passes normally when around hooks don't fail" do
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [passing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [passing_around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result).to be_passed
      end
      test_case.describe_to(runner)
    end

    it 'gets a failed result if the Around hook fails before the test case is run' do
      around_hook = Cucumber::Core::Test::AroundHook.new { |_block| raise StandardError }
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [passing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result).to be_failed
      end
      test_case.describe_to(runner)
    end

    it 'returns the exception object if the Around hook fails before the test case is run' do
      around_hook = Cucumber::Core::Test::AroundHook.new { |_block| raise StandardError }
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [passing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result.exception).to be_a StandardError
      end
      test_case.describe_to(runner)
    end

    it 'gets a failed result if the Around hook fails after the test case is run' do
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [passing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [failing_around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result).to be_failed
      end
      test_case.describe_to(runner)
    end

    it 'returns the exception object if the Around hook fails after the test case is run' do
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [passing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [failing_around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result.exception).to be_a(StandardError)
      end
      test_case.describe_to(runner)
    end

    it 'gets a failed result when a step fails if the around hook works' do
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [failing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [passing_around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result).to be_failed
      end
      test_case.describe_to(runner)
    end

    it 'returns an exception object when a step fails if the around hook works' do
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [failing_step], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [passing_around_hook])
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result.exception).to be_a(StandardError)
      end
      test_case.describe_to(runner)
    end

    it 'sends after_test_step for a step interrupted by (a timeout in) the around hook' do
      test_case = Cucumber::Core::Test::Case.new(id: double, name: double, test_steps: [], location: double, parent_locations: double, tags: double, language: double,
                                                 around_hooks: [failing_around_hook])
      allow(runner).to receive(:running_test_step).and_return(passing_step)
      allow(event_bus).to receive(:test_step_finished).with(passing_step, anything) do |_reported_test_case, result|
        expect(result).to be_failed
        expect(result.exception).to be_a StandardError
      end
      allow(event_bus).to receive(:test_case_finished).with(test_case, anything) do |_reported_test_case, result|
        expect(result).to be_failed
        expect(result.exception).to be_a StandardError
      end
      test_case.describe_to(runner)
    end
  end

  context 'when emitting envelopes' do
    let(:event_bus) { Cucumber::Core::EventBus.new }
    let(:test_steps) { [failing_step] }
    let(:envelopes) { [] }

    before { event_bus.on(:envelope) { |event| envelopes << event.envelope } }

    context 'when the test case is run again from the `test_case_finished` event' do
      before do
        retried = false
        event_bus.on(:test_case_finished) do
          next if retried

          retried = true
          test_case.describe_to(runner)
        end
      end

      it 'references the `test_case_started` id of the same attempt in each `test_case_finished` envelope' do
        test_case.describe_to(runner)

        expect(envelopes.filter_map(&:test_case_finished).map(&:test_case_started_id)).to eq(envelopes.filter_map(&:test_case_started).map(&:id))
      end
    end

    context 'when no retry policy is given' do
      it 'reports a failed test case will not be retried' do
        test_case.describe_to(runner)

        expect(envelopes.filter_map(&:test_case_finished).map(&:will_be_retried)).to eq([false])
      end

      it 'asks a `NoRetries` instance whether the test case will be retried' do
        no_retries = Cucumber::Core::Test::NoRetries.new
        allow(Cucumber::Core::Test::NoRetries).to receive(:new).and_return(no_retries)
        expect(no_retries).to receive(:will_be_retried?).with(test_case, an_instance_of(Cucumber::Core::Test::Result::Failed)).and_call_original

        test_case.describe_to(runner)
      end
    end

    context 'when a failed test case is not run again although attempts remain' do
      let(:retry_policy) { double }
      let(:runner) { described_class.new(event_bus, retry_policy: retry_policy) }

      before { allow(retry_policy).to receive(:will_be_retried?).with(test_case, an_instance_of(Cucumber::Core::Test::Result::Failed)).and_return(false) }

      it 'reports the test case will not be retried' do
        test_case.describe_to(runner)

        expect(envelopes.filter_map(&:test_case_finished).map(&:will_be_retried)).to eq([false])
      end
    end

    context 'when the retry policy reports the failed test case will be retried' do
      let(:retry_policy) { double }
      let(:runner) { described_class.new(event_bus, retry_policy: retry_policy) }

      before { allow(retry_policy).to receive(:will_be_retried?).with(test_case, an_instance_of(Cucumber::Core::Test::Result::Failed)).and_return(true) }

      it 'reports the test case will be retried' do
        test_case.describe_to(runner)

        expect(envelopes.filter_map(&:test_case_finished).map(&:will_be_retried)).to eq([true])
      end
    end
  end
end
