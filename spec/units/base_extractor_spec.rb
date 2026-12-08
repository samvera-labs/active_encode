# frozen_string_literal: true
require 'spec_helper'

describe ActiveEncode::Extractors::BaseExtractor do
  describe ".extract" do
    it "raises an error" do
      expect { described_class.extract("test.mp4", "test.vtt") }.to raise_error(NoMethodError, "#{described_class} must implement .extract")
    end
  end
end
