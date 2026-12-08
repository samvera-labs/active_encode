# frozen_string_literal: true
require 'spec_helper'

describe ActiveEncode::Extractors::FfmpegSubtitleExtractor do
  let(:captioned_video) { "file://" + Rails.root.join('..', 'spec', 'fixtures', 'file_with_embedded_captions.mp4').to_s }
  let(:video) { "file://" + Rails.root.join('..', 'spec', 'fixtures', 'fireworks.mp4').to_s }

  describe ".extract_ffmpeg_options" do
    subject { described_class.extract_ffmpeg_options("test.mp4", "supplemental_files/test.mp4-caption", 1, "test1234") }
    let(:result) { ['-map', '0:s:0', '-c:s', 'webvtt', 'encodes/test1234/supplemental_files/test.mp4-caption0.vtt'] }

    it 'returns an array of options' do
      expect(subject).to be_an(Array)
      expect(subject).to match_array(result)
    end

    context 'with full_command option' do
      subject { described_class.extract_ffmpeg_options("test.mp4", "supplemental_files/test.mp4-caption", 1, "test1234", full_command: true) }

      it 'returns an array containing the ffmpeg command' do
        expect(subject).to be_an(Array)
        expect(subject).to include(ActiveEncode.ffmpeg_path)
      end
    end

    context 'with missing count' do
      context 'file with subtitles' do
        subject { described_class.extract_ffmpeg_options(captioned_video, 'test.vtt', nil, 'test1234') }

        it 'returns an array of options' do
          expect(subject).to be_an(Array)
          expect(subject).to include('0:s:0', '0:s:1')
        end
      end

      context 'file without subtitles' do
        subject { described_class.extract_ffmpeg_options(video, 'test.vtt', nil, 'test1234') }

        it 'returns nil' do
          expect(subject).to be_nil
        end
      end
    end
  end

  describe ".extract" do
    around do |example|
      Dir.mktmpdir do |dir|
        @dir = dir
        example.run
        Dir.foreach(dir) do |e|
          next if e == "." || e == ".."
          FileUtils.rm_rf(File.join(dir, e))
        end
      end
    end

    before { stub_const("ActiveEncode::Extractors::FfmpegSubtitleExtractor::WORK_DIR", @dir) }

    subject { described_class.extract(captioned_video, "file_with_embedded_captions-caption", id: 'test') }

    it 'returns an array of FileLocators' do
      expect(subject).to be_an(Array)
      expect(subject.count).to eq 2
      expect(subject).to all(be_a(FileLocator))
    end

    it 'extracts the subtitle files' do
      file1 = File.join(@dir, 'test', 'file_with_embedded_captions-caption0.vtt')
      file2 = File.join(@dir, 'test', 'file_with_embedded_captions-caption1.vtt')
      expect { subject }.to change { File.exist?(file1) }.from(false).to(true)
                        .and change { File.exist?(file2) }.from(false).to(true)
    end

    it 'raises an error if id and encode are not provided' do
      expect { described_class.extract(captioned_video, "test-caption") }.to raise_error
    end

    context 'output metadata' do
      subject { described_class.extract(captioned_video, "file_with_embedded_captions-caption", id: 'test', output_metadata: true) }

      it 'returns an array of hashes containing output metadata' do
        expect(subject).to be_an(Array)
        expect(subject.count).to eq 2
        expect(subject).to all(be_a(Hash))
        expect(subject[0][:subtitle_0][0]).to be_a(FileLocator)
        expect(subject[0][:subtitle_0][1]).to be_a(Hash)
        expect(subject[0][:subtitle_0][1]).to include(:url, :id, :updated_at, :label, :language, :format)
        expect(subject[0][:subtitle_0][1][:format]).to eq "vtt"
        expect(subject[0][:subtitle_0][1][:label]).to eq "Test"
        expect(subject[0][:subtitle_0][1][:language]).to eq "eng"
      end
    end

    context 'defined subtitle count' do
      subject { described_class.extract(captioned_video, "file_with_embedded_captions-caption", subtitle_count: 1, id: 'test') }

      it 'returns metadata for the requested amount of subtitles' do
        expect(subject).to be_an(Array)
        expect(subject.count).to eq 1
        expect(subject).to all(be_a(FileLocator))
      end

      it 'extracts the requested amount of tracks' do
        file1 = File.join(@dir, 'test', 'file_with_embedded_captions-caption0.vtt')
        file2 = File.join(@dir, 'test', 'file_with_embedded_captions-caption1.vtt')
        expect { subject }.to change { File.exist?(file1) }.from(false).to(true)
        expect(File.exist?(file2)).to be_falsey
      end

      context 'output metadata' do
        subject { described_class.extract(captioned_video, "file_with_embedded_captions-caption", id: 'test', subtitle_count: 1, output_metadata: true) }

        it 'returns an array of hashes containing output metadata' do
          expect(subject).to be_an(Array)
          expect(subject.count).to eq 1
          expect(subject).to all(be_a(Hash))
          expect(subject[0][:subtitle_0][0]).to be_a(FileLocator)
          expect(subject[0][:subtitle_0][1]).to be_a(Hash)
          expect(subject[0][:subtitle_0][1]).to include(:url, :id, :updated_at, :label, :language, :format)
          expect(subject[0][:subtitle_0][1][:format]).to eq "vtt"
          expect(subject[0][:subtitle_0][1][:label]).to eq "Test"
          expect(subject[0][:subtitle_0][1][:language]).to eq "eng"
        end
      end
    end
  end
end
