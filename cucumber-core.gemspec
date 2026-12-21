# frozen_string_literal: true

require_relative 'lib/cucumber/core/version'

Gem::Specification.new do |s|
  s.name        = 'cucumber-core'
  s.version     = Cucumber::Core::VERSION
  s.authors     = ['Aslak Hellesøy', 'Matt Wynne', 'Steve Tooke', 'Oleg Sukhodolsky', 'Tom Brand']
  s.description = 'Core library for the Cucumber BDD app'
  s.summary     = "cucumber-core-#{s.version}"
  s.email       = 'cukes@googlegroups.com'
  s.homepage    = 'https://cucumber.io'
  s.platform    = Gem::Platform::RUBY
  s.license     = 'MIT'
  s.required_ruby_version = '>= 3.3'
  s.required_rubygems_version = '> 3.2.7'

  s.metadata = {
    'bug_tracker_uri' => 'https://github.com/cucumber/cucumber-ruby-core/issues',
    'changelog_uri' => 'https://github.com/cucumber/cucumber-ruby-core/blob/master/CHANGELOG.md',
    'documentation_uri' => 'https://www.rubydoc.info/github/cucumber/cucumber-ruby-core',
    'mailing_list_uri' => 'https://groups.google.com/forum/#!forum/cukes',
    'source_code_uri' => 'https://github.com/cucumber/cucumber-ruby-core',
    'funding_uri' => 'https://opencollective.com/cucumber'
  }

  s.add_dependency 'cucumber-gherkin', '> 36', '< 50'
  s.add_dependency 'cucumber-messages', '> 31', '< 40'
  s.add_dependency 'cucumber-tag-expressions', '> 6', '< 12'

  s.add_development_dependency 'rake', '> 13.2', '< 14'
  s.add_development_dependency 'rspec', '> 3.12', '< 4'
  s.add_development_dependency 'rubocop', '> 1.92', '< 2'
  s.add_development_dependency 'rubocop-packaging', '> 0.5', '< 1'
  s.add_development_dependency 'rubocop-rake', '> 0.6', '< 1'
  s.add_development_dependency 'rubocop-rspec', '> 3.10', '< 4'

  s.files            = Dir['CHANGELOG.md', 'README.md', 'LICENSE', 'lib/**/*']
  s.rdoc_options     = ['--charset=UTF-8']
  s.require_path     = 'lib'
end
