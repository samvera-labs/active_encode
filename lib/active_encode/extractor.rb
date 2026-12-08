# frozen_string_literal: true
require 'active_encode/extractors'

module ActiveEncode
  module Extractor
    extend ActiveSupport::Concern

    private

    EXTRACTOR_METHODS = %i[extract].freeze

    def extractor?(object)
      EXTRACTOR_METHODS.all? { |meth| object.respond_to?(meth) }
    end
  end
end
