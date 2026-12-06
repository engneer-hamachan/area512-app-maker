# The setup of a kick and the kick itself. Keys: j/k choose a row, h/l
# change it; enter on SPOT moves the contact spot with h/j/k/l until enter
# or q; space kicks, q goes back to the title.
class FreeKickGame
  KICK_CLOCK_SECONDS = 30.0

  def prepare_setup_screen
    @is_ball_flying = @is_celebrating = @is_result_shown = @is_skip_requested = @is_moving_spot = false
    @is_kicker_hidden = false
    @panel_offset_x = 0
    @kick_clock_seconds = KICK_CLOCK_SECONDS
    @shown_stage = @stage
    reset_flight
    reset_camera
    plan_run_up
    @screen = :setup
  end

  def press_key_in_game(key)
    if key == "q" && @is_moving_spot
      @is_moving_spot = false
    elsif key == "q"
      save_high_score
      show_title(@is_practice ? 1 : 0, @is_practice ? league_index_of(@stage) : 0)
    elsif @screen == :kick
      @is_skip_requested = true if key == " "
    else
      press_key_in_setup(key)
    end
  end

  def press_key_in_setup(key)
    if @is_moving_spot
      move_contact_spot(key == "h" ? -1 : (key == "l" ? 1 : 0), key == "k" ? 1 : (key == "j" ? -1 : 0))
      @is_moving_spot = false if key == "e"
    else
      @selected_row_index = (@selected_row_index + (key == "k" ? 6 : 1)) % 7 if key == "j" || key == "k"
      change_setting(@selected_row_index, key == "h" ? -1 : 1) if key == "h" || key == "l"
      @is_moving_spot = true if key == "e" && @selected_row_index == 1
    end
    start_kick if key == " "
  end

  def move_contact_spot(step_x, step_y)
    @settings[:spot_x] = clamp(@settings[:spot_x] + step_x, -4, 4)
    @settings[:spot_y] = clamp(@settings[:spot_y] + step_y, -4, 4)
  end

  # One step of a row's value; numbers stop at their ends, FOOT and BOOT go
  # round.
  def change_setting(row_index, step)
    settings = @settings
    case row_index
    when 0 then settings[:foot] = (settings[:foot] + step + 3) % 3
    when 1 then move_contact_spot(step, 0)
    when 2 then settings[:aim] = clamp(settings[:aim] + 0.5 * step, -15.0, 15.0)
    when 3 then settings[:lift] = clamp(settings[:lift] + 0.5 * step, 2.0, 40.0)
    when 4 then settings[:power] = clamp(settings[:power] + 2 * step, 10, 100)
    when 5 then settings[:run] = clamp(settings[:run] + step, 1, 7)
    else settings[:boot] = (settings[:boot] + step + 3) % 3
    end
    reset_camera
    plan_run_up
  end

  def update_game(elapsed_seconds)
    if @shown_score < @score
      @shown_score += (@score - @shown_score) / 6 + 7
      @shown_score = @score if @shown_score > @score
    end
    if @screen == :setup
      @shown_score = @score
      @kick_clock_seconds -= elapsed_seconds
      start_kick if @kick_clock_seconds <= 0.0
    else
      advance_kick
    end
    pose_kicker(nil) if @screen == :setup
  end

  # The words of the result of a kick.
  def draw_result
    is_goal = @result == :goal
    # Above and below the goal mouth, so the ball in the net stays in view.
    draw_big_text(is_goal ? "ゴール!!" : find_result_word(@result), 13, 3, is_goal ? @selected_color : @text_color)
    result_text = is_goal ? "GOAL!!  +#{@last_points}" : "のこり #{3 - @miss_count}"
    # At the right, clear of the kicker, who stands left of the ball.
    draw_label(
      @is_practice ? (is_goal ? "GOAL!!" : "練習") : result_text,
      @screen_height - 33,
      is_goal ? @selected_color : @text_color,
      @screen_width - 21
    )
    return unless is_goal && !@is_practice && @result_shown_time > 0.8
    league_index = league_index_of(@stage)
    draw_label(
      (league_index != league_index_of(@stage - 1) ? "#{LEAGUE_NAMES[league_index]}へ! " : "NEXT ") +
        "STAGE #{@stage}",
      @screen_height - 14,
      @emphasis_color,
      nil
    )
  end

  def draw_game
    draw_scene
    draw_wind unless @is_ball_flying
    draw_settings_panel
    draw_setup_keys if @screen == :setup
    draw_caption
    draw_result if @is_result_shown
    draw_top_row
  end
end
