require 'csv'

args = ARGV
file_path = args[0]

unless File.exist?(file_path)
  abort("Error: File does not exist #{file_path}")
end

OMMIT_WORDS = ["‎", "⁨", "⁩", "image omitted", "video omitted", "sticker omitted", "GIF omitted"].freeze
data = []

File.foreach(file_path) do |row|
  row = row.gsub(Regexp.union(OMMIT_WORDS), '') # Remove invisible chars and media
  row = row.split

  # Skip empty line
  if row[0].nil?
    next
  end

  # --- DATE ---
  date = row[0].delete_prefix('[').delete_suffix(',')

  # --- AUTHOR ---
  author = []
  author_index = nil

  row[2..].each_with_index do |a, i|
    author << a
    if a.include?(':')
      author_index = i
      break
    end
  end

  author = author.join(' ').delete(':')

  # --- WORDS ---
  row[author_index + 3..].each do |word|
    word = word.downcase
    data << {date:, author:, word:}
  end
end

# --- WORD COUNTS ---
word_counts = data.each_with_object({}) do |item, counts|
  counts[item[:word]] ||= { count: 0, first_occurrence: item[:date] }
  counts[item[:word]][:count] += 1
end

word_counts = word_counts.sort_by { |word, data| -data[:count] }.to_h


# --- SAVE DATA ---
CSV.open("data.csv", "wb") do |csv|
  headers = %i[date author word]
  csv << headers
  data.each { |row| csv << row.values_at(*headers) }
end

# --- SAVE WORD COUNTS ---
CSV.open("most_used.csv", "wb") do |csv|
  headers = %i[word count first_occurrence]
  csv << headers

  word_counts.each do |word, stats|
    csv << [word, stats[:count], stats[:first_occurrence]]
  end
end
