# A kick, computed as it plays at KICK_FRAMES_PER_SECOND: the run-up and
# kick poses, the ball, the keeper, the wall's jump, the camera and the
# result.
class FreeKickGame
  def start_kick
    @is_moving_spot = false
    reset_camera
    plan_run_up
    @contact_frame_index = (@contact_time * KICK_FRAMES_PER_SECOND).to_i
    @kick_time_offset = @contact_time - @contact_frame_index / KICK_FRAMES_PER_SECOND
    @computed_kick_frame_index = -1
    @result_frame_index = nil
    @kick_start_millis = Machine.board_millis
    @screen = :kick
  end

  def compute_kick_frame(frame_index)
    kick_time = @kick_time_offset + frame_index / KICK_FRAMES_PER_SECOND
    @panel_offset_x = (clamp(kick_time / 0.3, 0.0, 1.0) * 80.0 + 0.5).to_i
    if !@is_ball_flying
      if frame_index >= @contact_frame_index
        start_flight(@settings)
        @unsimulated_flight_seconds = 0.0
        @caption = build_kick_caption(@launch)
      end
    else
      @unsimulated_flight_seconds += 1.0 / KICK_FRAMES_PER_SECOND
      while @unsimulated_flight_seconds >= STEP_SECONDS && !is_flight_done?
        step_flight
        @unsimulated_flight_seconds -= STEP_SECONDS
      end
      zoom_camera_to_goal
    end
    pose_kicker(kick_time)
    @wall_jump_height = @is_ball_flying ? measure_wall_jump_height(@flight_time + @time_after_result) : 0.0
  end

  # The frames due by now, so a slow drawing skips frames and never slows
  # the kick. A second after the result nothing moves but the crowd.
  def advance_kick
    seconds_since_kick = (Machine.board_millis - @kick_start_millis) / 1000.0
    due_frame_index = (seconds_since_kick * KICK_FRAMES_PER_SECOND).to_i
    while @computed_kick_frame_index < due_frame_index &&
        (@result_frame_index.nil? || @computed_kick_frame_index < @result_frame_index + KICK_FRAMES_PER_SECOND)
      @computed_kick_frame_index += 1
      compute_kick_frame(@computed_kick_frame_index)
      show_result if @result && @result_frame_index.nil?
    end
    return unless @is_result_shown
    @result_shown_time = seconds_since_kick - @result_frame_index / KICK_FRAMES_PER_SECOND
    @is_celebrating = false if @result_shown_time > 3.0
    return unless @result_shown_time >= (@result == :goal ? 3.4 : 2.5) ||
      (@is_skip_requested && @result_shown_time >= 1.6)
    if is_game_over? && !@is_practice
      save_high_score
      show_game_over
    else
      start_setup
      prepare_setup_screen
    end
  end

  def show_result
    @result_frame_index = @computed_kick_frame_index
    @is_result_shown = true
    apply_result_of(report_shot)
    @is_celebrating = @result == :goal
    save_high_score if @is_celebrating
  end
end
