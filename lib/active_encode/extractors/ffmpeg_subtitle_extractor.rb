# frozen_string_literal: true
module ActiveEncode
  module Extractors
    class FfmpegSubtitleExtractor < FfmpegExtractor
      require 'open3'
      require 'json'
      require 'file_locator'

      WORK_DIR = ENV["ENCODE_WORK_DIR"] || "encodes"
      FFMPEG_PATH = ActiveEncode.ffmpeg_path
      FFPROBE_PATH = ActiveEncode.ffprobe_path

      class << self
        # Extracts subtitle tracks from a media file
        #
        # +infile+: absolute path to the media file
        # +outfile+: relative path where output file(s) should be saved.
        #            do not include file extension.
        # options:
        #   +id+: id for the media file. Required if +encode+ not passed in
        #   +encode+: ActiveEncode::EncodeRecord. Required if +id+ not passed in
        #   +subtitle_count+: Number of subtitle tracks to extract. Default behavior
        #                     scans the infile and dynamically determines count.
        #                     Provide a count if extracting a subset of subtitle tracks.
        #                     Extraction goes from first to last, there is no current
        #                     ability to extract a specific track.
        #   +output_metadata+: Boolean. Returns metadata hash with each extracted file.
        #
        # example use:
        #   ActiveEncode::Extractors::FfmpegSubtitleExtract.extract('/path/to/file.mp4', 'output/file-subtitle', id: 'test', subtitle_count: 2) #=> [FileLocator, FileLocator]
        #
        # Returns [FileLocator] by default.
        # Returns [{ subtitle_0: [FileLocator, { metadata }] }] with +output_metadata+: true
        def extract(infile, outfile, options = {})
          raise "ID value or Encode record missing" unless options[:id].present? || options[:encode].present?
          id = options[:encode]&.id || options[:id]

          FileUtils.mkdir_p working_path("", id)

          path = sanitize_filepath(infile)
          ffprobe_metadata = ffprobe_result(infile)
          count = options[:subtitle_count].presence || subtitle_track_count(path, ffprobe_metadata)
          return if count.zero?

          command = extract_ffmpeg_options(path, outfile, count, id, full_command: true)

          _stdout, stderr, status = Open3.capture3(*command)
          raise "Extraction failed: #{stderr}" unless status.success?

          output = []
          (0..count - 1).each_with_index do |_s, i|
            out_path = working_path("#{outfile}#{i}.vtt", id)
            locator = FileLocator.new(out_path)
            if options[:output_metadata]
              output_hash = {}
              output_hash["subtitle_#{i}".to_sym] = [locator, tech_metadata(out_path, ffprobe_metadata, i, options[:encode])]
              output += [output_hash]
            else
              output += [locator]
            end
          end

          output
        end

        # Returns array of subtitle extraction options
        #
        # See .extract for infile, outfile, subtitle_count, id
        #
        # options:
        #   +full_command+: Boolean. Returns the full ffmpeg command
        def extract_ffmpeg_options(infile, outfile, subtitle_count, id, options = {})
          count = subtitle_count || subtitle_track_count(sanitize_filepath(infile))
          return unless count.present? && !count.zero?

          opts = if options[:full_command]
                   [
                     FFMPEG_PATH, '-y',
                     '-loglevel', 'level+error',
                     '-i', infile,
                     "-max_muxing_queue_size", "1024"
                   ]
                 else
                   []
                 end

          (0..count - 1).each do |i|
            subtitle_filename = "#{outfile}#{i}.vtt"
            opts += [
              "-map", "0:s:#{i}",
              "-c:s", "webvtt",
              working_path(subtitle_filename, id)
            ]
          end

          opts
        end

        private

        def ffprobe_command(path)
          [
            FFPROBE_PATH,
            '-v', 'error',
            '-select_streams', 's',
            '-show_entries', 'stream=index:stream_tags=language,title,handler_name',
            '-of', 'json',
            path
          ]
        end

        def ffprobe_result(path)
          stdout, stderr, status = Open3.capture3(*ffprobe_command(path))
          raise "ffprobe failed: #{stderr}" unless status.success?

          JSON.parse(stdout).deep_symbolize_keys
        end

        def sanitize_filepath(input_url)
          case input_url
          when /^file\:\/\/\//
            input_url = Addressable::URI.unencode(input_url)
            ActiveEncode.sanitize_input(input_url)
          when /^s3\:\/\//
            s3_object = FileLocator::S3File.new(input_url).object
            URI.parse(s3_object.presigned_url(:get))
          when /^https?\:\/\//
            URI.parse(input_url)
          end
        end

        def subtitle_track_count(infile, metadata = nil)
          metadata = ffprobe_result(infile) if metadata.blank?
          metadata[:streams]&.size || 0
        end

        def tech_metadata(extracted_path, probe_result, index, encode = nil)
          tags = probe_result[:streams][index][:tags]
          {
            url: "file://#{extracted_path}",
            id: encode.present? ? "#{encode.input.id}-#{File.basename(extracted_path)}" : File.basename(extracted_path),
            created_at: encode.present? ? encode.created_at : File.mtime(extracted_path),
            updated_at: File.mtime(extracted_path),
            label: tags[:title] || tags[:handler_name],
            language: tags[:language],
            format: 'vtt'
          }
        end

        def working_path(path, id)
          File.join(WORK_DIR, id, path)
        end
      end
    end
  end
end
