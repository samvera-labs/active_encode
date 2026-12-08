# frozen_string_literal: true
module ActiveEncode
  module Extractors
    extend ActiveSupport::Autoload

    autoload :BaseExtractor
    autoload :FfmpegExtractor
    autoload :FfmpegSubtitleExtractor
  end
end
