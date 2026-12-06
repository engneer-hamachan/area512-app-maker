# Read keys, update, draw the whole frame into one sprite and push it once.
class FreeKickGame
  def initialize
    @screen_width = Display.width
    @screen_height = Display.height
    @settings = default_settings
    @selected_row_index = 0
    @frame_count = 0
    @shown_score = 0
    @is_quitting = false
    load_high_score
    load_theme_colors
    show_title(0, 0)
  end

  # Each key, with the arrow keys and their bare ; . , / turned into k j h l
  # (up, down, left, right) and enter into "e".
  def read_keys
    read_count = 0
    while read_count < 8
      key = STDIN.read_nonblock(1)
      return if key.nil? || key.empty?
      if key == "\e"
        sequence = STDIN.read_nonblock(2)
        arrow_index = sequence.nil? || sequence.length < 2 ? nil : "ABDC".index(sequence[1])
        key = arrow_index ? ";.,/"[arrow_index..arrow_index] : (sequence.nil? || sequence.length < 2 ? "q" : "x")
      end
      key_index = ";.,/\r\n".index(key)
      press_key(key_index ? "kjhlee"[key_index..key_index] : key)
      read_count += 1
    end
  end

  def press_key(key)
    case @screen
    when :title then press_key_on_title(key)
    when :game_over then press_key_on_game_over(key)
    else press_key_in_game(key)
    end
  end

  def update(elapsed_seconds)
    @frame_count += 1
    update_game(elapsed_seconds) if @screen == :setup || @screen == :kick
  end

  def draw_frame
    case @screen
    when :title then draw_title
    when :game_over then draw_game_over
    else draw_game
    end
  end

  def run
    @screen_sprite = Sprite.new(@screen_width, @screen_height, 12)
    STDIN.raw!
    last_millis = Machine.board_millis
    begin
      until @is_quitting
        now_millis = Machine.board_millis
        elapsed_seconds = (now_millis - last_millis) / 1000.0
        last_millis = now_millis
        read_keys
        update(elapsed_seconds)
        draw_frame
        @screen_sprite.push(0, 0)
      end
    ensure
      STDIN.cooked!
      @screen_sprite.delete
    end
  end
end

FreeKickGame.new.run
