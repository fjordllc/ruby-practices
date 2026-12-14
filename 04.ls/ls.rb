# frozen_string_literal: true

COLUMN_COUNT = 3
COLUMN_SPACING = 2

def print_files(files)
  row_count = (files.length + COLUMN_COUNT - 1) / COLUMN_COUNT
  max_length = files.map(&:length).max

  row_count.times do |row|
    COLUMN_COUNT.times do |column|
      index = column * row_count + row
      next unless files[index]

      file_name = files[index]
      file_name = file_name.ljust(max_length + COLUMN_SPACING) if files[index + row_count]
      print file_name
    end
    puts
  end
end

oflag = ARGV.include?('-a') ? File::FNM_DOTMATCH : 0
files = Dir.glob('*', oflag)

print_files(files)
