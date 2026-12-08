# frozen_string_literal: true
module ActiveEncode
  module Extractors
    class BaseExtractor
      class << self
        def extract(_infile, _outfile, _opts = {})
          raise NoMethodError, "#{name} must implement .extract"
        end
      end
    end
  end
end
