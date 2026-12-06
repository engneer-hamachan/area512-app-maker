# Games, stages and the random setup of each kick.
class FreeKickGame
  def default_settings
    { foot: 1, spot_x: 0, spot_y: 0, aim: 0.0, lift: 14.0, power: 70, run: 4, boot: 1 }
  end

  def start_game(seed)
    start_practice(0, seed)
    @is_practice = false
    @is_record_beaten = false
  end

  def start_practice(league_index, seed)
    seed_random(seed)
    @is_practice = true
    @stage = FIRST_STAGE_OF_LEAGUES[league_index]
    @score = 0
    @miss_count = 0
    @last_points = 0
    start_setup
  end

  def league_index_of(stage)
    stage > 9 ? 3 : (stage - 1) / 3
  end

  def difficulty_of(stage)
    stage_offset = stage - 1
    league_index = league_index_of(stage)
    {
      keeper_reaction: clamp(0.36 - 0.02 * stage_offset, 0.14, 1.0),
      keeper_speed: clamp(2.2 + 0.34 * stage_offset, 0.0, 6.0),
      keeper_reach: clamp(1.1 + 0.07 * stage_offset + 0.03 * clamp(stage_offset - 6, 0, 9), 0.0, 2.0),
      minimum_wall_count: [2, 3, 3, 4][league_index],
      maximum_wall_count: [3, 4, 5, 6][league_index],
      minimum_distance: clamp(17.0 + 0.5 * stage_offset, 17.0, 24.0),
      maximum_distance: clamp(25.0 + stage_offset, 25.0, 35.0),
      maximum_wind_speed: clamp(2.0 + 0.6 * stage_offset, 0.0, 9.0)
    }
  end

  def stadium_of(stage)
    league_index = league_index_of(stage)
    capped_stage = stage > 10 ? 10 : stage
    {
      crowd_count: 40 + 30 * capped_stage + [0, 0, 110, 230][league_index],
      tier_count: [1, 2, 3, 3][league_index],
      has_floodlights: league_index > 0,
      has_flags: league_index > 1,
      has_stars: league_index == 3
    }
  end

  def start_setup
    difficulty = difficulty_of(@stage)
    distance = difficulty[:minimum_distance] +
      next_random_fraction * (difficulty[:maximum_distance] - difficulty[:minimum_distance])
    ball_x = (next_random_fraction * 2.0 - 1.0) * measure_room_beside_box(distance)
    side = ball_x > 0.05 ? 1.0 : (ball_x < -0.05 || next_random_fraction < 0.5 ? -1.0 : 1.0)
    wall_count = difficulty[:minimum_wall_count] +
      (next_random_fraction * (difficulty[:maximum_wall_count] - difficulty[:minimum_wall_count] + 1)).to_i
    @setup = {
      distance: distance,
      ball_x: ball_x,
      wall_count: wall_count,
      wall_shift: (next_random_fraction * 2.0 - 1.0) *
        clamp(wall_count * WALL_PLAYER_WIDTH * 0.5 - 0.15, 0.0, 0.9),
      wall_distance: 9.15,
      side: side,
      wind_speed: next_random_fraction * difficulty[:maximum_wind_speed],
      wind_direction: next_random_fraction * 360.0,
      keeper_reaction: difficulty[:keeper_reaction],
      keeper_speed: difficulty[:keeper_speed],
      keeper_reach: difficulty[:keeper_reach],
      keeper_x: -side * (0.3 + next_random_fraction * 0.9)
    }
    place_on_pitch
  end

  # How far aside the ball may lie so that it stays outside the box.
  def measure_room_beside_box(distance)
    room_squared = distance * distance - 282.24
    room = room_squared > 0.0 ? Math.sqrt(room_squared) : 0.0
    room > 16.0 ? 16.0 : room
  end

  # World: goal centre at x 0 on the goal line z = @goal_line_z; the ball
  # starts at (ball_x, radius, 0); y is up. The wall stands on the line from
  # the ball to the near post, @wall_offset_across metres across it.
  def place_on_pitch
    setup = @setup
    @ball_start_x = setup[:ball_x].to_f
    goal_line_z_squared = setup[:distance] ** 2 - @ball_start_x * @ball_start_x
    @goal_line_z = goal_line_z_squared > 1.0 ? Math.sqrt(goal_line_z_squared) : 1.0
    @goal_yaw = Math.atan2(-@ball_start_x, @goal_line_z)
    near_post_x = setup[:side] * GOAL_HALF_WIDTH - @ball_start_x
    near_post_distance = Math.sqrt(near_post_x * near_post_x + @goal_line_z * @goal_line_z)
    @wall_line_direction_x = near_post_x / near_post_distance
    @wall_line_direction_z = @goal_line_z / near_post_distance
    wall_distance = setup[:wall_distance]
    setup[:wall_x] = @ball_start_x + @wall_line_direction_x * wall_distance +
      @wall_line_direction_z * setup[:wall_shift]
    @wall_offset_across =
      (setup[:wall_x] - @ball_start_x - @wall_line_direction_x * wall_distance) / @wall_line_direction_z
    @wall_player_count = setup[:wall_count]
    @wall_z = @wall_line_direction_z * wall_distance - @wall_line_direction_x * @wall_offset_across
    wind_angle = setup[:wind_direction] * RADIANS_PER_DEGREE
    @wind_velocity_x = Math.sin(wind_angle) * setup[:wind_speed]
    @wind_velocity_z = Math.cos(wind_angle) * setup[:wind_speed]
    setup[:keeper_x] = clamp(setup[:keeper_x], 0.3 - GOAL_HALF_WIDTH, GOAL_HALF_WIDTH - 0.3)
    reset_flight
  end

  # The ball on its spot and the keeper in his place, before a flight.
  def reset_flight
    @is_ball_flying = @is_ball_frozen = @is_ball_in_goal = @is_ball_held = false
    @has_crossed_goal_line = @has_reached_keeper_line = @has_hit_wall = false
    @has_hit_post = @has_bounced = false
    @result = nil
    @flight_time = @time_after_result = 0.0
    @ball_velocity_x = @ball_velocity_y = @ball_velocity_z = 0.0
    @ball_z = @keeper_velocity_x = @keeper_jump_height = @net_bulge_depth = @largest_curve = 0.0
    @ball_x = @ball_start_x
    @ball_y = BALL_RADIUS
    @trail_points = []
    @keeper_x = @keeper_hand_x = @keeper_foot_x = @setup[:keeper_x]
    @keeper_dive_time = -1.0
    @keeper_hand_y = 2.15
    @keeper_dive_offset_x = 0.0
    @keeper_dive_height = 1.0
    @net_bulge_x = 0.0
    @net_bulge_y = 1.0
    @wall_jump_height = 0.0
  end
end
