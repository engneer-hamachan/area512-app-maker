# What the ball meets: the grass, the wall, the posts and bar, the line,
# the net and the advertising boards.
class FreeKickGame
  def hit_everything
    if @ball_y < BALL_RADIUS
      @ball_y = BALL_RADIUS
      @has_bounced = true
      if @ball_velocity_y < -0.8
        @ball_velocity_y *= -0.62
        friction = 0.72
        @ball_spin_x *= 0.5
        @ball_spin_y *= 0.5
        @ball_spin_z *= 0.5
      else
        @ball_velocity_y = 0.0 if @ball_velocity_y < 0.0
        horizontal_speed = Math.sqrt(@ball_velocity_x * @ball_velocity_x + @ball_velocity_z * @ball_velocity_z)
        friction = horizontal_speed > 0.008 ? (horizontal_speed - 0.008) / horizontal_speed : 0.0
      end
      @ball_velocity_x *= friction
      @ball_velocity_z *= friction
    end
    hit_wall unless @has_hit_wall
    hit_goal_frame if (@ball_z - @goal_line_z).abs < 0.4
    # Off a post or the bar and back out into the field: it stays out.
    finish_flight(:post_out) if @has_hit_post && @ball_velocity_z < 0.0 && !@has_crossed_goal_line
    cross_goal_line
    if @is_ball_in_goal
      hit_net
    elsif @ball_z > @goal_line_z + 5.0
      if @ball_y < 1.0 && @ball_velocity_z > 0.0
        @ball_velocity_z *= -0.3
        @ball_velocity_x *= 0.5
      end
      @is_ball_frozen = true if @ball_z > @goal_line_z + 6.5
    end
    return if @ball_y > BALL_RADIUS + 0.001 ||
      @ball_velocity_x * @ball_velocity_x + @ball_velocity_z * @ball_velocity_z > 0.04
    finish_flight(@has_hit_post ? :post_out : :short)
    @is_ball_frozen = true
  end

  def measure_wall_jump_height(time)
    return 0.0 if time < 0.02 || time > 0.58
    jump_phase = (time - 0.3) / 0.28
    0.35 * (1.0 - jump_phase * jump_phase * jump_phase * jump_phase)
  end

  # In the wall's frame: along the line to the near post, and across it.
  def hit_wall
    offset_x = @ball_x - @ball_start_x
    wall_distance = @setup[:wall_distance]
    along = offset_x * @wall_line_direction_x + @ball_z * @wall_line_direction_z
    return if (along - wall_distance).abs > 0.26 ||
      @ball_y > WALL_HEIGHT + measure_wall_jump_height(@flight_time) + BALL_RADIUS
    across = offset_x * @wall_line_direction_z - @ball_z * @wall_line_direction_x
    return if (across - @wall_offset_across).abs > @wall_player_count * WALL_PLAYER_WIDTH * 0.5 + 0.085
    velocity_along = @ball_velocity_x * @wall_line_direction_x + @ball_velocity_z * @wall_line_direction_z
    return if velocity_along <= 0.0
    velocity_across = (@ball_velocity_x * @wall_line_direction_z - @ball_velocity_z * @wall_line_direction_x) * 0.4
    velocity_along *= -0.3
    @ball_velocity_x = velocity_along * @wall_line_direction_x + velocity_across * @wall_line_direction_z
    @ball_velocity_z = velocity_along * @wall_line_direction_z - velocity_across * @wall_line_direction_x
    @ball_velocity_y *= 0.4
    wall_distance -= 0.27
    @ball_x = @ball_start_x + wall_distance * @wall_line_direction_x + across * @wall_line_direction_z
    @ball_z = wall_distance * @wall_line_direction_z - across * @wall_line_direction_x
    @ball_spin_x = @ball_spin_y = @ball_spin_z = 0.0
    @has_hit_wall = true
    # Only a ball struck too softly to reach the goal anyway is SHORT.
    finish_flight(@launch[:speed] < 13.5 ? :short : :wall)
  end

  def hit_goal_frame
    offset_z = @ball_z - @goal_line_z
    if @ball_y < CROSSBAR_HEIGHT + POST_RADIUS
      bounce_off_bar(@ball_x + GOAL_HALF_WIDTH + POST_RADIUS, 0.0, offset_z)
      bounce_off_bar(@ball_x - GOAL_HALF_WIDTH - POST_RADIUS, 0.0, offset_z)
    end
    if @ball_x.abs < GOAL_HALF_WIDTH + POST_RADIUS
      bounce_off_bar(0.0, @ball_y - CROSSBAR_HEIGHT - POST_RADIUS, offset_z)
    end
  end

  # A post or the bar, at the offset (offset_x, offset_y, offset_z) of the
  # ball from its axis.
  def bounce_off_bar(offset_x, offset_y, offset_z)
    distance = Math.sqrt(offset_x * offset_x + offset_y * offset_y + offset_z * offset_z)
    return if distance >= POST_RADIUS + BALL_RADIUS || distance < 0.001
    normal_x = offset_x / distance
    normal_y = offset_y / distance
    normal_z = offset_z / distance
    normal_velocity = @ball_velocity_x * normal_x + @ball_velocity_y * normal_y + @ball_velocity_z * normal_z
    return if normal_velocity >= 0.0
    @ball_velocity_x = (@ball_velocity_x - 1.6 * normal_velocity * normal_x) * 0.9
    @ball_velocity_y = (@ball_velocity_y - 1.6 * normal_velocity * normal_y) * 0.9
    @ball_velocity_z = (@ball_velocity_z - 1.6 * normal_velocity * normal_z) * 0.9
    overlap = POST_RADIUS + BALL_RADIUS - distance
    @ball_x += normal_x * overlap
    @ball_y += normal_y * overlap
    @ball_z += normal_z * overlap
    @has_hit_post = true
    add_trail_point
  end

  def cross_goal_line
    return if @has_crossed_goal_line || @previous_ball_z >= @goal_line_z || @ball_z < @goal_line_z
    @has_crossed_goal_line = true
    # A ball already saved or blocked does not count where it crosses.
    return if @result
    fraction = (@goal_line_z - @previous_ball_z) / (@ball_z - @previous_ball_z)
    cross_x = @goal_line_cross_x = @previous_ball_x + fraction * (@ball_x - @previous_ball_x)
    cross_y = @goal_line_cross_y = @previous_ball_y + fraction * (@ball_y - @previous_ball_y)
    @is_ball_in_goal = cross_x.abs < GOAL_HALF_WIDTH && cross_y < CROSSBAR_HEIGHT
    finish_flight(
      @is_ball_in_goal ? :goal :
        (@has_hit_post ? :post_out :
          (cross_y >= CROSSBAR_HEIGHT && cross_x.abs < GOAL_HALF_WIDTH + 1.5 ? :over : :wide))
    )
  end

  # The net takes the ball: it slows within about a metre and bulges.
  def hit_net
    return if @ball_z < @goal_line_z
    # Once it is a metre in, the mesh round it gives.
    if @ball_z > @goal_line_z + 1.0
      @net_bulge_depth = 0.1 if @net_bulge_depth < 0.1
      @net_bulge_x = @ball_x
      @net_bulge_y = @ball_y
    end
    back_limit_z = @goal_line_z + 2.0 - BALL_RADIUS
    penetration = @ball_z - back_limit_z
    side_penetration = @ball_x.abs - GOAL_HALF_WIDTH + BALL_RADIUS
    penetration = side_penetration if side_penetration > penetration
    roof_penetration = @ball_y - CROSSBAR_HEIGHT + BALL_RADIUS
    penetration = roof_penetration if roof_penetration > penetration
    return if penetration <= 0.0
    @ball_velocity_x *= 0.9
    @ball_velocity_z *= 0.9
    @ball_velocity_y *= 0.9 if @ball_velocity_y > 0.0
    if penetration > 0.5
      @ball_velocity_z = 0.0 if @ball_velocity_z > 0.0 && @ball_z > back_limit_z
      @ball_velocity_x = 0.0 if side_penetration > 0.4
    end
    @net_bulge_depth = penetration if penetration > @net_bulge_depth
    @net_bulge_x = @ball_x
    @net_bulge_y = @ball_y
  end
end
