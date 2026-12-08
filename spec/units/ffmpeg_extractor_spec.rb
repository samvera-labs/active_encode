# frozen_string_literal: true
require 'spec_helper'

describe ActiveEncode::Extractors::FfmpegExtractor do
  describe ".extract_ffmpeg_options" do
    it "raises an error" do
      expect { described_class.extract_ffmpeg_options("test.mp4", "test.vtt") }.to raise_error(NoMethodError, "#{described_class} must implement .extract_ffmpeg_options")
    end
  end

  describe ".extract" do
    it "raises an error" do
      expect { described_class.extract("test.mp4", "test.vtt") }.to raise_error(NoMethodError, "#{described_class} must implement .extract")
    end
  end
end
