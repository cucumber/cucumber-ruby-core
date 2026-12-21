# frozen_string_literal: true

require 'cucumber/core/gherkin/writer'

describe Cucumber::Core::Gherkin::Writer do
  include described_class

  it 'generates a uri by default' do
    source = gherkin { feature }

    expect(source.uri).to eq('features/test.feature')
  end

  it 'allows you to specify a URI' do
    source = gherkin('features/path/to/my.feature') { feature }

    expect(source.uri).to eq('features/path/to/my.feature')
  end

  it 'generates the feature statement by default' do
    source = gherkin { feature }

    expect(source).to eq("Feature:\n")
  end

  context 'when a name is provided' do
    it 'includes the name in the feature statement' do
      source = gherkin do
        feature "A Feature\n"
      end

      expect(source).to eq("Feature: A Feature\n")
    end
  end

  context 'when a description is provided' do
    let(:expected) do
      <<~FEATURE
        Feature: A Feature
          This is the description
          which can span
          multiple lines.
      FEATURE
    end

    it 'includes the description in the feature statement' do
      source = gherkin do
        feature 'A Feature', description: <<~FEATURE
          This is the description
          which can span
          multiple lines.
        FEATURE
      end

      expect(source).to eq(expected)
    end
  end

  context 'when a keyword is provided' do
    it 'uses the supplied keyword' do
      source = gherkin do
        feature 'A Feature', keyword: 'Business Need'
      end

      expect(source).to eq("Business Need: A Feature\n")
    end
  end

  context 'when a language is supplied' do
    let(:source) do
      gherkin do
        feature language: 'ja'
      end
    end

    it 'inserts a language statement' do
      expect(source).to eq("# language: ja\nFeature:\n")
    end
  end

  context 'when a comment is supplied' do
    let(:source) do
      gherkin do
        comment 'wow'
        comment 'great'
        feature
      end
    end

    it 'inserts a comment' do
      expect(source.to_s).to eq("# wow\n# great\nFeature:\n")
    end
  end

  context 'with a scenario' do
    let(:source) do
      gherkin do
        feature 'A Feature' do
          scenario
        end
      end
    end

    it 'includes the scenario statement' do
      expect(source.to_s).to include('Scenario:')
    end

    context 'when a comment is provided' do
      let(:expected) do
        <<~FEATURE
          Feature: A feature

            # wow
            Scenario:
        FEATURE
      end
      let(:source) do
        gherkin do
          feature 'A feature' do
            comment 'wow'
            scenario
          end
        end
      end

      it 'includes the comment in the scenario statement' do
        expect(source.to_s).to eq(expected)
      end
    end

    context 'when a description is provided' do
      let(:expected) do
        <<~FEATURE
          Feature: A feature

            Scenario:
              This is the description
              which can span
              multiple lines.
        FEATURE
      end
      let(:source) do
        gherkin do
          feature 'A feature' do
            scenario description: <<~SCENARIO
              This is the description
              which can span
              multiple lines.
            SCENARIO
          end
        end
      end

      it 'includes the description in the scenario statement' do
        expect(source).to eq(expected)
      end
    end

    context 'with a step' do
      let(:source) do
        gherkin do
          feature 'A Feature' do
            scenario do
              step 'passing'
            end
          end
        end
      end

      it 'includes the step statement' do
        expect(source.to_s).to include('Given passing')
      end

      context 'when a docstring is provided' do
        let(:expected) do
          <<~FEATURE
            Feature: A feature

              Scenario:
                Given failing
                  """text/plain
                  some text
                  """
          FEATURE
        end
        let(:source) do
          gherkin do
            feature 'A feature' do
              scenario do
                step 'failing' do
                  doc_string 'some text', 'text/plain'
                end
              end
            end
          end
        end

        it 'includes the content type when provided' do
          expect(source).to eq(expected)
        end
      end
    end
  end

  context 'with a background' do
    let(:expected) do
      <<~FEATURE
        Feature: A feature

          Background:
            One line,
            and two..
      FEATURE
    end
    let(:source) do
      gherkin do
        feature 'A feature' do
          background description: "One line,\nand two.."
        end
      end
    end

    it 'can have a description' do
      expect(source).to eq(expected)
    end
  end

  context 'with a scenario outline' do
    let(:expected) do
      <<~FEATURE
        Feature: A feature

          Scenario Outline:
            Doesn't need to be multi-line.
      FEATURE
    end
    let(:source) do
      gherkin do
        feature 'A feature' do
          scenario_outline description: "Doesn't need to be multi-line."
        end
      end
    end

    it 'can have a description' do
      expect(source).to eq(expected)
    end

    context 'with an examples table' do
      let(:expected) do
        <<~FEATURE
          Feature: A feature

            Scenario Outline:

              Examples:
                Doesn't need to be multi-line.
        FEATURE
      end
      let(:source) do
        gherkin do
          feature 'A feature' do
            scenario_outline do
              examples description: "Doesn't need to be multi-line."
            end
          end
        end
      end

      it 'can have a description' do
        expect(source).to eq(expected)
      end
    end
  end

  context 'with a feature file with many options' do
    let(:expected) do
      <<~FEATURE
        # language: en
        # wow
        @always
        Feature: Fully featured

          # cool
          Background:
            Given passing

          Scenario:
            Given passing

          # here
          @first @second
          Scenario: with doc string
            # and here
            Given failing
              """
              I wish I was a little bit taller
              """

          # yay
          Scenario Outline: eating
            Given there are <start> cucumbers
            When I eat <eat> cucumbers
            Then I should have <left> cucumbers

            # hmmm
            Examples:
              | start | eat | left |
              | 12    | 5   | 7    |
              | 20    | 5   | 15   |
      FEATURE
    end
    let(:gherkin_document) do
      gherkin do
        comment 'wow'
        feature 'Fully featured', language: 'en', tags: '@always' do
          comment 'cool'
          background do
            step 'passing'
          end

          scenario do
            step 'passing'
          end

          comment 'here'
          scenario 'with doc string', tags: '@first @second' do
            comment 'and here'
            step 'failing' do
              doc_string 'I wish I was a little bit taller'
            end
          end

          comment 'yay'
          scenario_outline 'eating' do
            step 'there are <start> cucumbers'
            step 'I eat <eat> cucumbers', keyword: 'When'
            step 'I should have <left> cucumbers', keyword: 'Then'

            comment 'hmmm'
            examples do
              row 'start', 'eat', 'left'
              row '12',    '5',   '7'
              row '20',    '5',   '15'
            end
          end
        end
      end
    end

    it 'can generate a complex feature' do
      expect(gherkin_document.to_s).to eq(expected)
    end
  end
end
