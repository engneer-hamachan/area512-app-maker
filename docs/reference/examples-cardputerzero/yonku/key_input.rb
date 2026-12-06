# The keys, as :up, :down, :left, :right, :enter, :view (TAB) and :back, or the key itself.
class YonkuKeyInput
  WAIT_MILLISECONDS = 10

  # The key pressed since the last call, or nil.
  def read_key
    key = STDIN.read_nonblock(1)
    return nil if key.nil? || key.empty?

    if key == "\e"
      escape_sequence = STDIN.read_nonblock(2)
      return :back if escape_sequence.nil? || escape_sequence.empty?

      case escape_sequence[1]
      when "A" then return :up
      when "B" then return :down
      when "C" then return :right
      when "D" then return :left
      end

      return escape_sequence[1]
    end

    case key
    when "k", "w", ";" then :up
    when "j", "s", "." then :down
    when "h", "a", "," then :left
    when "l", "d", "/" then :right
    when "\r", "\n", " " then :enter
    when "\t" then :view
    when "q", "\b", "\x7f" then :back
    else key
    end
  end

  def wait_for_key
    loop do
      key = read_key
      return key if key

      sleep_ms(WAIT_MILLISECONDS)
    end
  end
end
