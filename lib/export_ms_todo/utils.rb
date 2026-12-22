# frozen_string_literal: true

# lib/export_ms_todo/utils.rb
module ExportMsTodo
  module Utils
    def self.sanitize_filename(name, extension)
      sanitized = name.gsub(/[^\p{L}\p{M}\p{N}_\s-]/, '-')
      sanitized = sanitized.gsub(/\s+/, '-')
      sanitized = sanitized.gsub(/-+/, '-')
      sanitized = 'list' unless sanitized.match?(/[\p{L}\p{N}]/)
      "#{sanitized}.#{extension}"
    end

    # Takes the files of each list and returns them all with distinct names.
    # When a name is taken, every file of that list gets the same number:
    # "Work (2)-1.csv", "Work (2)-2.csv". Case is ignored, as on Windows and macOS.
    def self.with_unique_filenames(files_by_list)
      used = Set.new

      files_by_list.flat_map do |files|
        number = 1
        renamed = files
        while renamed.any? { |file| used.include?(file[:filename].downcase) }
          number += 1
          renamed = files.map { |file| file.merge(filename: numbered(file[:filename], number, file[:part])) }
        end
        used.merge(renamed.map { |file| file[:filename].downcase })
        renamed
      end
    end

    def self.numbered(filename, number, part)
      ending = "#{"-#{part}" if part}#{File.extname(filename)}"
      "#{filename.delete_suffix(ending)} (#{number})#{ending}"
    end
    private_class_method :numbered
  end
end
