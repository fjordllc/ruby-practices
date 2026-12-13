#!/usr/bin/env ruby
# frozen_string_literal: true

require 'optparse'
require 'etc'
require 'debug'

def ls(target_dir, long_format)
  files = Dir.glob('*', base: target_dir).sort
  return if files.empty?
  long_format == true ? long_format_print(files, target_dir) : default_print(files)
end

def default_print(files)
  tab_space = 8
  max_str_length = files.map { |file| str_length(file) }.max
  max_display_width = (max_str_length + 1).ceildiv(tab_space) * tab_space
  display_columns = 3
  display_rows = files.count.ceildiv(display_columns)
  print_file_names(files, display_rows, display_columns, max_display_width)
end

def long_format_print(files, target_dir)
  # ループでfilesのそれぞれのnameとstatを複合して変数に入れていく
  file_stats = files.map do |file|
    path = File.join(target_dir,file)
    { name: file, stat: File.lstat(path)}
  end
  # ループでtotal(ブロック数)の合計を出す
  total = file_stats.sum{ |file_stat| file_stat[:stat].blocks }

  # fileの情報を取得していく
  file_details = file_stats.map do |file_stat|
    # ファイルタイプの特定
    stat_mode = file_stat[:stat].mode.to_s(8)
    file_type_num = stat_mode.slice(0..-5)
    file_type = case file_type_num
                when '10' then '-'
                when '4' then 'd'
                when '2' then 'c'
                when '6' then 'b'
                when '1' then 'p'
                when '12' then 'l'
                when '14' then 's'
                when '16' then 'w'
                else '?'
              end

    # ファイルパーミッション
    perm_nums = stat_mode.slice(-3..-1).chars
    file_permission = perm_nums.map do |perm_num|
      case perm_num
      when '0' then '---'
      when '1' then '--x'
      when '2' then '-w-'
      when '3' then '-wx'
      when '4' then 'r--'
      when '5' then 'r-x'
      when '6' then 'rw-'
      when '7' then 'rwx'
      end
    end.join

    # リンクカウント
    link_count = file_stat[:stat].nlink

    # ユーザー名
    user_name = Etc::getpwuid(file_stat[:stat].uid).name

    # グループ名
    group_name = Etc::getgrgid(file_stat[:stat].gid).name

    # size
    size = file_stat[:stat].size

    # 最終更新日
    modified_time = file_stat[:stat].mtime.strftime('%b %e %H:%M')

    # ファイル名
    file_name = file_stat[:name]

    # file_detailsのハッシュ構築
    {
      mode: file_type + file_permission,
      link_count: link_count,
      user_name: user_name,
      group_name: group_name,
      size: size,
      modified_time: modified_time,
      file_name: file_name
    }
  end
  # ループで表示していく
  puts "total #{ total }"

  # ループでそれぞれの値のmax値をハッシュにしていく
  column_widths = {
    link_count: file_details.map{ |detail| detail[:link_count].to_s.length }.max,
    user_name: file_details.map{ |detail| detail[:user_name].to_s.length }.max,
    group_name: file_details.map{ |detail| detail[:group_name].to_s.length }.max,
    size: file_details.map{ |detail| detail[:size].to_s.length }.max,
    modified_time: file_details.map{ |detail| detail[:modified_time].to_s.length }.max,
    file_name: file_details.map{ |detail| detail[:file_name].to_s.length }.max
  }
  # binding.break

  output_lines = file_details.map do |file|
    "#{file[:mode]}  #{file[:link_count].to_s.rjust(column_widths[:link_count])} #{file[:user_name].ljust(column_widths[:user_name])}  #{file[:group_name].ljust(column_widths[:group_name])}  #{file[:size].to_s.rjust(column_widths[:size])} #{file[:modified_time].ljust(column_widths[:modified_time])} #{file[:file_name]}"
  end
  puts output_lines
end

def print_file_names(files, display_rows, display_columns, display_width)
  display_rows.times do |row|
    display_columns.times do |column|
      index = row + (display_rows * column)
      file = files[index]
      next if file.nil?

      space_count = display_width - str_length(file)
      print file
      print(' ' * space_count) if column < (display_columns - 1)
    end
    puts
  end
end

def str_length(str)
  width = 0
  half_width = /\A[ -~｡-ﾟ]\z/
  str.each_char do |char|
    width += char.match?(half_width) ? 1 : 2
  end
  width
end

opt = OptionParser.new
long_format = false
opt.on('-l') { |v| long_format = v }
paths = opt.parse(ARGV)
ls(paths.empty? ? '.' : paths[0], long_format)
