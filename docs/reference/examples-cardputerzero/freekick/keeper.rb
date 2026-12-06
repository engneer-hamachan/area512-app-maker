# The keeper reads the flight as a person would: late, blind behind the wall,
# from the path so far without the spin, and limited by his legs. His body
# is the line from his feet (@keeper_foot_x, @keeper_jump_height) to his
# hands (@keeper_hand_x, @keeper_hand_y).
class FreeKickGame
  def is_ball_hidden_behind_wall?
    keeper_z = @goal_line_z - KEEPER_DISTANCE_FROM_GOAL_LINE
    return false if @ball_z >= @wall_z - 0.2
    fraction_to_wall = (@wall_z - keeper_z) / (@ball_z - keeper_z)
    (@keeper_x + fraction_to_wall * (@ball_x - @keeper_x) - @setup[:wall_x]).abs <
      @wall_player_count * WALL_PLAYER_WIDTH * 0.5 * @wall_line_direction_z &&
      1.7 + fraction_to_wall * (@ball_y - 1.7) < WALL_HEIGHT + measure_wall_jump_height(@flight_time)
  end

  def step_keeper
    time = @flight_time
    unless @result
      if !@has_keeper_seen_ball && !is_ball_hidden_behind_wall? && time >= @setup[:keeper_reaction]
        @has_keeper_seen_ball = true
      end
      if @has_keeper_seen_ball && time >= @keeper_next_read_time && @keeper_dive_time < 0.0 &&
          @ball_velocity_z > 0.5
        read_ball_path(time)
        @keeper_next_read_time = time + 0.1
      end
      run_keeper(time) if @has_keeper_seen_ball && @keeper_dive_time < 0.0
    end
    step_keeper_dive
    stop_ball_at_keeper_line unless @result || @has_reached_keeper_line
  end

  # Where the ball crosses his line, from its place and speed now.
  def read_ball_path(time)
    time_to_line = (@goal_line_z - KEEPER_DISTANCE_FROM_GOAL_LINE - @ball_z) / @ball_velocity_z
    return unless time_to_line > 0.0
    time_to_line *= 1.0 + 0.05 * time_to_line
    # On a long kick he has time to read the bend of the path since his
    # last look: a curve he follows, a knuckle ball's wobble fools him.
    sideways_acceleration = @keeper_last_read_time > 0.0 ?
      clamp((@ball_velocity_x - @keeper_last_read_ball_velocity_x) / (time - @keeper_last_read_time), -12.0, 12.0) *
        clamp((@goal_line_z - 20.0) / 10.0, 0.0, 1.0) :
      0.0
    @keeper_last_read_ball_velocity_x = @ball_velocity_x
    @keeper_target_x = @ball_x + @ball_velocity_x * time_to_line +
      0.5 * sideways_acceleration * time_to_line * time_to_line
    # He misjudges a ball far from him (a knuckle ball most), not one coming
    # at him.
    unless @has_bounced
      @keeper_target_x += @keeper_misread_distance *
        clamp(((@keeper_target_x - @keeper_x).abs - 1.2) / 2.4, 0.0, 1.0)
    end
    target_y = @ball_y + @ball_velocity_y * time_to_line - 4.905 * time_to_line * time_to_line
    @keeper_target_y = target_y < BALL_RADIUS ? BALL_RADIUS : target_y
    @keeper_time_to_target = time_to_line
    @keeper_last_read_time = time
  end

  # He shuffles across only a few steps, then dives: farther for a quicker
  # keeper and a longer kick, and less toward the side his wall covers.
  def run_keeper(time)
    start_x = @setup[:keeper_x]
    speed = @setup[:keeper_speed]
    time_left = @keeper_time_to_target - time + @keeper_last_read_time
    # A slow ball gives him time to walk across the whole goal.
    reach = speed * ((@keeper_target_x - start_x) * @setup[:side] < 0.0 ? 0.4 : 0.22) *
      (1.0 + 0.8 * clamp((@goal_line_z - 18.0) / 12.0, 0.0, 1.0)) +
      0.4 * speed * clamp(time_left - 0.8, 0.0, 4.0)
    step_x = clamp(
      clamp(@keeper_target_x, start_x - reach, start_x + reach),
      0.3 - GOAL_HALF_WIDTH,
      GOAL_HALF_WIDTH - 0.3
    ) - @keeper_x
    wanted_speed = Math.sqrt(16.0 * step_x.abs)
    wanted_speed = speed if wanted_speed > speed
    @keeper_velocity_x += clamp((step_x < 0.0 ? -wanted_speed : wanted_speed) - @keeper_velocity_x, -0.03, 0.03)
    needed_x = @keeper_target_x - @keeper_x
    return unless time_left < 0.45 && time_left > 0.0 && (needed_x.abs > 0.45 || @keeper_target_y > 1.9)
    dive_reach = @setup[:keeper_reach]
    @keeper_dive_offset_x = clamp(needed_x - @keeper_velocity_x * time_left * 0.5, -dive_reach, dive_reach)
    @keeper_dive_height = clamp(@keeper_target_y, 0.15, 2.7)
    @keeper_dive_time = 0.0
    @keeper_takeoff_x = @keeper_x
  end

  # The dive: he stretches toward the ball for 0.35 s, then falls on the
  # grass. His body travels with it, from where he took off.
  def step_keeper_dive
    if @keeper_dive_time >= 0.0
      @keeper_dive_time += STEP_SECONDS
      @keeper_velocity_x *= 0.99
      stretch = clamp(@keeper_dive_time / 0.35, 0.0, 1.0)
      stretch *= 2.0 - stretch
      landing = clamp((@keeper_dive_time - 0.5) / 0.3, 0.0, 1.0)
      @keeper_takeoff_x += @keeper_velocity_x * STEP_SECONDS
      @keeper_hand_x = @keeper_takeoff_x + stretch * @keeper_dive_offset_x
      @keeper_foot_x = @keeper_takeoff_x + stretch * @keeper_dive_offset_x * 0.35
      @keeper_x = @keeper_takeoff_x + stretch * @keeper_dive_offset_x * 0.6
      # His feet and body stay between the posts; only a hand may reach past.
      inner_half_width = GOAL_HALF_WIDTH - 0.35
      @keeper_hand_x = clamp(@keeper_hand_x, -inner_half_width - 0.5, inner_half_width + 0.5)
      @keeper_foot_x = clamp(@keeper_foot_x, -inner_half_width, inner_half_width)
      @keeper_x = clamp(@keeper_x, -inner_half_width, inner_half_width)
      @keeper_jump_height = (@keeper_dive_height > 1.7 ? 0.35 * stretch : 0.0) * (1.0 - landing)
      @keeper_hand_y = (2.15 + stretch * (@keeper_dive_height - 2.15)) * (1.0 - landing) + 0.25 * landing
    else
      @keeper_hand_x = @keeper_foot_x = @keeper_x
      @keeper_x += @keeper_velocity_x * STEP_SECONDS
    end
    return unless @is_ball_held
    @ball_x = @keeper_hand_x
    @ball_y = @keeper_hand_y < BALL_RADIUS ? BALL_RADIUS : @keeper_hand_y
  end

  def stop_ball_at_keeper_line
    keeper_z = @goal_line_z - KEEPER_DISTANCE_FROM_GOAL_LINE
    return if @previous_ball_z >= keeper_z || @ball_z < keeper_z || @ball_velocity_z <= 0.0
    @has_reached_keeper_line = true
    fraction = (keeper_z - @previous_ball_z) / (@ball_z - @previous_ball_z)
    ball_from_feet_x = @previous_ball_x + fraction * (@ball_x - @previous_ball_x) - @keeper_foot_x
    ball_from_feet_y = @previous_ball_y + fraction * (@ball_y - @previous_ball_y) - @keeper_jump_height
    body_x = @keeper_hand_x - @keeper_foot_x
    body_y = @keeper_hand_y - @keeper_jump_height
    along_body = clamp(
      (ball_from_feet_x * body_x + ball_from_feet_y * body_y) / (body_x * body_x + body_y * body_y + 0.0001),
      0.0,
      1.0
    )
    ball_from_feet_x -= along_body * body_x
    ball_from_feet_y -= along_body * body_y
    # Standing, his legs and arms close the space beside him too.
    # A ball that has bounced comes slower and low, into his gathering arms.
    # One who never picked the ball up stops only a ball at his body.
    reach_squared = (@keeper_dive_time < 0.0 ? (@has_keeper_seen_ball ? 0.45 : 0.09) : 0.16) *
      (@has_bounced && @ball_y < 0.6 ? 2.0 : 1.0)
    return if ball_from_feet_x * ball_from_feet_x + ball_from_feet_y * ball_from_feet_y > reach_squared
    speed = Math.sqrt(
      @ball_velocity_x * @ball_velocity_x + @ball_velocity_y * @ball_velocity_y +
        @ball_velocity_z * @ball_velocity_z
    )
    if speed < 22.0 && (along_body > 0.3 || speed < 12.0)
      @is_ball_held = @is_ball_frozen = true
    else
      @ball_velocity_z *= -0.25
      @ball_velocity_x = 0.4 * @ball_velocity_x + (@ball_x > @keeper_x ? 3.0 : -3.0)
      @ball_velocity_y = @ball_velocity_y.abs * 0.3 + 2.5
    end
    finish_flight(:saved)
  end
end
