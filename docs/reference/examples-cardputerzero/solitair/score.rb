class SolitairGame
  def format_minutes_and_seconds(seconds)
    "#{seconds / SECONDS_PER_MINUTE}:#{(seconds % SECONDS_PER_MINUTE).to_s.rjust(2, "0")}"
  end

  def load_high_score
    @high_score = 0
    @high_score_elapsed_seconds = 0
    @high_score_move_count = 0
    high_score_text = Area512Data.load(HIGH_SCORE_DATA_NAME)
    return unless high_score_text

    high_score_fields = high_score_text.strip.split(" ")
    @high_score = high_score_fields[0].to_i
    @high_score_elapsed_seconds = high_score_fields[1].to_i
    @high_score_move_count = high_score_fields[2].to_i
  end

  def save_high_score
    Area512Data.save(HIGH_SCORE_DATA_NAME, "#{@high_score} #{@high_score_elapsed_seconds} #{@high_score_move_count}\n")
  end

  def is_high_score_beaten?
    return true if @high_score <= 0
    return @score > @high_score if @score != @high_score
    return @elapsed_seconds < @high_score_elapsed_seconds if @elapsed_seconds != @high_score_elapsed_seconds

    @move_count < @high_score_move_count
  end

  def record_score_of_win
    @elapsed_seconds = (Machine.uptime_us - @start_microseconds) / MICROSECONDS_PER_SECOND
    @elapsed_seconds = 1 if @elapsed_seconds < 1
    @score = SCORE_FOR_ONE_SECOND / @elapsed_seconds
    if is_high_score_beaten?
      @high_score = @score
      @high_score_elapsed_seconds = @elapsed_seconds
      @high_score_move_count = @move_count
      save_high_score
    end
    @is_win_recorded = true
  end
end
