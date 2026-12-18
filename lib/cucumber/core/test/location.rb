# frozen_string_literal: true

require 'pathname'
require 'set'

module Cucumber
  module Core
    module Test
      class IncompatibleLocations < StandardError; end

      module Location
        # A path with an empty, `.` or `..` segment: the only kind of path `Pathname#cleanpath` changes
        UNNORMALIZED_PATH = /[\/\\]{2}|[\/\\]\z|(?:\A|[\/\\])\.\.?(?:[\/\\]|\z)/
        private_constant :UNNORMALIZED_PATH

        def self.of_caller(additional_depth = 0)
          from_file_colon_line(*caller[1 + additional_depth])
        end

        def self.from_file_colon_line(file_colon_line)
          file, raw_line = file_colon_line.match(/(.*):(\d+)/)[1..2]
          from_source_location(file, raw_line.to_i)
        end

        def self.from_source_location(file, line, *_args)
          file = File.expand_path(file)
          pwd = File.expand_path(Dir.pwd)
          pwd.force_encoding(file.encoding)
          if file.index(pwd)
            file = file[(pwd.length + 1)..]
          elsif file.match?(/gems\/(.+\.rb)$/)
            file = file.split('gems/').last
          end
          new(file, line)
        end

        def self.new(file, raw_lines = nil)
          file = normalize_path(file)
          if raw_lines
            Precise.new(file, Lines.new(raw_lines))
          else
            Wildcard.new(file)
          end
        end

        # Locations are compared by their file as a string (see `match?` and `LocationsFilter`),
        # so paths that point at the same file have to be stored in the same form:
        # `./features/x.feature` and `features/x.feature` both become `features/x.feature`.
        # The cleanup is purely lexical: relative paths stay relative and symlinks are not resolved.
        def self.normalize_path(file)
          return file unless file.is_a?(String) && UNNORMALIZED_PATH.match?(file)

          Pathname.new(file).cleanpath.to_s
        end
        private_class_method :normalize_path

        Wildcard = Struct.new(:file) do
          def to_s
            file
          end

          def match?(other)
            other.file == file
          end

          def include?(_lines)
            true
          end
        end

        Precise = Struct.new(:file, :lines) do
          def include?(other_lines)
            lines.include?(other_lines)
          end

          def line
            lines.first
          end

          def match?(other)
            return false unless other.file == file

            other.include?(lines)
          end

          def to_s
            [file, lines.to_s].join(':')
          end

          def hash
            [self.class, to_s].hash
          end

          def to_str
            to_s
          end

          def merge(multiline_arg)
            new_lines = (0..multiline_arg.lines_count).map do |offset|
              lines.min + offset
            end
            Location.new(file, new_lines)
          end

          def on_line(new_line)
            Location.new(file, new_line)
          end

          def inspect
            "<#{self.class}: #{self}>"
          end
        end

        Lines = Struct.new(:data) do
          protected :data

          def initialize(raw_data)
            super(Array(raw_data).to_set)
          end

          def first
            data.first
          end

          def min
            data.min
          end

          def max
            data.max
          end

          def include?(other)
            other.data.subset?(data) || data.subset?(other.data)
          end

          def +(other)
            new_data = data + other.data
            self.class.new(new_data)
          end

          def to_s
            return first.to_s if data.length == 1
            return "#{data.min}..#{data.max}" if range?

            data.to_a.join(':')
          end

          def inspect
            "<#{self.class}: #{self}>"
          end

          protected

          def range?
            data.size == (data.max - data.min + 1)
          end
        end
      end

      module HasLocation
        def file_colon_line
          location.to_s
        end

        def file
          location.file
        end

        def line
          location.line
        end

        def location
          raise('Please set @location in the constructor') unless defined?(@location)

          @location
        end

        def attributes
          [tags, comments, multiline_arg].flatten
        end

        def tags
          # will be overridden by nodes that actually have tags
          []
        end

        def comments
          # will be overridden by nodes that actually have comments
          []
        end

        def multiline_arg
          # will be overridden by nodes that actually have a multiline_argument
          Test::EmptyMultilineArgument.new
        end
      end
    end
  end
end
