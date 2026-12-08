# frozen_string_literal: true
module ActiveEncode
  module Extractors
    class FfmpegExtractor < BaseExtractor
      class << self
        def extract_ffmpeg_options(_infile, _outfile, _opts = {})
          raise NoMethodError, "#{name} must implement .extract_ffmpeg_options"
        end
      end
    end
  end
end
