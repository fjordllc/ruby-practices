# frozen_string_literal: true

require 'optparse'
require 'etc'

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

def permission_string(stat)
  file_type = case stat.ftype
              when 'file' then '-'
              when 'directory' then 'd'
              end

  permissions = stat.mode & 0o777

  permission_strings = permissions.to_s(8).rjust(3, '0').chars.map do |digit|
    permission = digit.to_i

    [
      (permission & 4).zero? ? '-' : 'r',
      (permission & 2).zero? ? '-' : 'w',
      (permission & 1).zero? ? '-' : 'x'
    ].join
  end.join

  "#{file_type}#{permission_strings}"
end

def format_mtime(mtime, six_months_ago, current_time)
  time_format = if mtime < six_months_ago || mtime > current_time
                  '%b %e  %Y'
                else
                  '%b %e %H:%M'
                end

  mtime.strftime(time_format)
end

def print_long_file(name, stat, max_size_width, six_months_ago, current_time)
  link_count = stat.nlink
  owner = Etc.getpwuid(stat.uid).name
  group = Etc.getgrgid(stat.gid).name
  size = stat.size
  formatted_size = size.to_s.rjust(max_size_width)
  mtime = stat.mtime

  formatted_mtime = format_mtime(mtime, six_months_ago, current_time)

  puts [
    permission_string(stat),
    link_count,
    owner,
    group,
    formatted_size,
    formatted_mtime,
    name
  ].join(' ')
end

def print_long_files(files)
  file_stats = files.map do |name|
    [name, File.stat(name)]
  end

  current_time = Time.now
  six_months_ago = current_time - (180 * 24 * 60 * 60)
  total_blocks = file_stats.sum { |_name, stat| stat.blocks } / 2
  puts "total #{total_blocks}"
  max_size_width = file_stats.map { |_name, stat| stat.size.to_s.length }.max || 1

  file_stats.each do |name, stat|
    print_long_file(name, stat, max_size_width, six_months_ago, current_time)
  end
end

# ファイル一覧の取得・表示
options = {}
OptionParser.new do |opts|
  opts.on('-a') { options[:all] = true }
  opts.on('-r') { options[:reverse] = true }
  opts.on('-l') { options[:long] = true }
end.parse!
oflag = options[:all] ? File::FNM_DOTMATCH : 0
files = Dir.glob('*', oflag)
files.reverse! if options[:reverse]
if options[:long]
  print_long_files(files)
else
  print_files(files)
end
