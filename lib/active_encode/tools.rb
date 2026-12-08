# frozen_string_literal: true
module ActiveEncode
  module Tools
    def ffmpeg_path
      ENV["FFMPEG_PATH"] || "ffmpeg"
    end

    def ffprobe_path
      ENV["FFPROBE_PATH"] || "ffprobe"
    end

    def mediainfo_path
      ENV["MEDIAINFO_PATH"] || "mediainfo"
    end
  end
end
