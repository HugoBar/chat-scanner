require 'csv'

args = ARGV
file_path = args[0]

unless File.exist?(file_path)
  abort("Error: File does not exist #{file_path}")
end

OMMIT_WORDS = ["‎", "⁨", "⁩", "image omitted", "video omitted", "sticker omitted", "GIF omitted"].freeze
MESSAGE_START = /^\[\d{2}\/\d{2}\/\d{2}, \d{2}:\d{2}:\d{2}\]/ # Timestamps

data = []

messages = []
current = ""

File.foreach(file_path) do |row|
  row = row.gsub(Regexp.union(OMMIT_WORDS), '') # Remove invisible chars and media

  # Skip empty line
  next if row[0].nil?

  # Handle multiline messages
  if row.match?(MESSAGE_START)
    messages << current unless current.empty?
    current = row
  else
    current << " " + row #unless row.empty?
  end
end

# Add last message
messages << current unless current.empty?

messages.each do |msg|
  msg = msg.split

  # --- DATE ---
  date = msg[0].delete_prefix('[').delete_suffix(',')

  # --- User ---
  user = []
  user_index = nil

  msg[2..].each_with_index do |a, i|
    user << a
    if a.include?(':')
      user_index = i
      break
    end
  end

  user = user.join(' ').delete(':')

  # --- WORDS ---
  msg[user_index + 3..].each do |word|
    word = word.downcase.gsub(/\p{P}/, '')
    data << {date:, user:, word:}
  end
end

# --- SAVE DATA ---
CSV.open("data.csv", "wb") do |csv|
  headers = %i[date user word]
  csv << headers
  data.each { |row| csv << row.values_at(*headers) }
end

# --- WORD COUNTS ---
word_counts = data.each_with_object({}) do |item, counts|
  counts[item[:word]] ||= { count: 0, first_occurrence: item[:date] }
  counts[item[:word]][:count] += 1
end

word_counts = word_counts.sort_by { |word, data| -data[:count] }.to_h

# --- SAVE WORD COUNTS ---
CSV.open("most_used.csv", "wb") do |csv|
  headers = %i[word count first_occurrence]
  csv << headers

  word_counts.each do |word, stats|
    csv << [word, stats[:count], stats[:first_occurrence]]
  end
end

# --- WORD COUNTS BY USER ---
word_counts_by_user = data.each_with_object({}) do |item, counts|
  user = item[:user]
  word = item[:word]

  counts[user] ||= {}

  counts[user][word] ||={ count: 0, first_occurrence: item[:date] }
  counts[user][word][:count] += 1
end

# --- SAVE WORD COUNTS BY USER ---
CSV.open("most_used_by_user.csv", "wb") do |csv|
  headers = %i[user word count first_occurrence]
  csv << headers

  word_counts_by_user.each do |user, words|
    words.sort_by { |word, stats| -stats[:count] }.each do |word, stats|
      csv << [user, word, stats[:count], stats[:first_occurrence]]
    end
  end
end