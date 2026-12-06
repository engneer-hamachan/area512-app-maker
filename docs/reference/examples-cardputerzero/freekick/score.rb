# Points, misses, stages and the high score.
class FreeKickGame
  # 100 + 10 per metre, + 150 near a post or the bar, + 80 knuckle,
  # + 15 per metre of curve, times the league's multiplier.
  def count_points_of(shot)
    cross_x = shot[:goal_line_cross_x]
    cross_y = shot[:goal_line_cross_y]
    points = 100.0 + 10.0 * shot[:distance] + 15.0 * shot[:curve].abs + (shot[:is_knuckle_ball] ? 80.0 : 0.0)
    if cross_x && cross_y && (cross_x.abs > GOAL_HALF_WIDTH - 0.6 || cross_y > CROSSBAR_HEIGHT - 0.6)
      points += 150.0
    end
    (points * [1, 2, 3, 5][league_index_of(@stage)] + 0.5).to_i
  end

  def apply_result_of(shot)
    @last_points = 0
    return if @is_practice
    if shot[:result] == :goal
      @last_points = count_points_of(shot)
      @score += @last_points
      @stage += 1
      @is_record_beaten = true if @score > @high_score
      @high_score = @score if @score > @high_score
    else
      @miss_count += 1
    end
  end

  def is_game_over?
    @miss_count >= 3
  end

  def load_high_score
    @high_score = 0
    high_score_text = Area512Data.load(HIGH_SCORE_DATA_NAME)
    return unless high_score_text
    high_score = high_score_text.strip.to_i
    @high_score = high_score if high_score > 0
  end

  def save_high_score
    return unless @is_record_beaten && !@is_practice
    Area512Data.save(HIGH_SCORE_DATA_NAME, "#{@high_score}\n")
  end

  def find_result_word(result)
    {
      goal: "GOAL!!", saved: "SAVED", wall: "BLOCKED", post_out: "POST", wide: "WIDE", over: "OVER"
    }[result] || "SHORT"
  end
end
