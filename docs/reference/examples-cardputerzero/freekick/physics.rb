# The flight: one fixed step of STEP_SECONDS at a time. Gravity, drag with
# the drag crisis, Magnus lift from the spin, wind as moving air, and the
# knuckle ball's wobble.
class FreeKickGame
  def step_flight
    return unless @is_ball_flying
    if @result
      @time_after_result += STEP_SECONDS
      if @is_ball_frozen
        step_keeper_dive
        return
      end
    end
    air_velocity_x = @ball_velocity_x - @wind_velocity_x
    air_velocity_z = @ball_velocity_z - @wind_velocity_z
    air_velocity_y = @ball_velocity_y
    air_speed = Math.sqrt(
      air_velocity_x * air_velocity_x + air_velocity_y * air_velocity_y + air_velocity_z * air_velocity_z
    )
    acceleration_x = acceleration_z = 0.0
    acceleration_y = -9.81
    if air_speed > 0.05
      drag = AIR_DRAG_FACTOR * find_drag_coefficient(air_speed) * air_speed
      acceleration_x -= drag * air_velocity_x
      acceleration_y -= drag * air_velocity_y
      acceleration_z -= drag * air_velocity_z
      spin_speed = Math.sqrt(@ball_spin_x * @ball_spin_x + @ball_spin_y * @ball_spin_y + @ball_spin_z * @ball_spin_z)
      if spin_speed > 0.05
        magnus = AIR_DRAG_FACTOR * find_lift_coefficient(BALL_RADIUS * spin_speed / air_speed) * air_speed /
          spin_speed
        acceleration_x += magnus * (@ball_spin_y * air_velocity_z - @ball_spin_z * air_velocity_y)
        acceleration_y += magnus * (@ball_spin_z * air_velocity_x - @ball_spin_x * air_velocity_z)
        acceleration_z += magnus * (@ball_spin_x * air_velocity_y - @ball_spin_y * air_velocity_x)
      end
      horizontal_air_speed = Math.sqrt(air_velocity_x * air_velocity_x + air_velocity_z * air_velocity_z)
      if @is_knuckle_ball && @ball_y > 0.12 && horizontal_air_speed > 0.1
        wobble_phase = @flight_time * TWO_PI
        wobble_force = AIR_DRAG_FACTOR * air_speed * air_speed * clamp((air_speed - 18.0) / 4.0, 0.0, 1.0) *
          clamp(1.0 - spin_speed / TWO_PI, 0.0, 1.0)
        wobble = 0.16 * wobble_force *
          (Math.sin(@knuckle_frequency_1 * wobble_phase + @knuckle_phase_1) +
            0.6 * Math.sin(@knuckle_frequency_2 * wobble_phase + @knuckle_phase_2)) /
          horizontal_air_speed
        acceleration_x += wobble * air_velocity_z
        acceleration_z -= wobble * air_velocity_x
      end
    end
    record_largest_curve unless @has_bounced || @has_crossed_goal_line || @result
    @ball_velocity_x += acceleration_x * STEP_SECONDS
    @ball_velocity_y += acceleration_y * STEP_SECONDS
    @ball_velocity_z += acceleration_z * STEP_SECONDS
    @previous_ball_x = @ball_x
    @previous_ball_y = @ball_y
    @previous_ball_z = @ball_z
    @ball_x += @ball_velocity_x * STEP_SECONDS
    @ball_y += @ball_velocity_y * STEP_SECONDS
    @ball_z += @ball_velocity_z * STEP_SECONDS
    @ball_spin_x *= 0.998889
    @ball_spin_y *= 0.998889
    @ball_spin_z *= 0.998889
    @flight_time += STEP_SECONDS unless @result
    hit_everything
    step_keeper
    # A dot every 0.9 m the ball travels, and for 0.6 s after the result, so
    # a ball that comes back off the wall shows its way back; the dots stay
    # apart on the screen.
    if (!@result || @time_after_result < 0.6) &&
        (@ball_x - @last_trail_ball_x) ** 2 + (@ball_y - @last_trail_ball_y) ** 2 +
          (@ball_z - @last_trail_ball_z) ** 2 > 0.81
      add_trail_point
    end
    finish_flight(:short) if @flight_time >= 10.0
  end

  # The largest sideways distance from the launch line, which the score
  # counts as curve.
  def record_largest_curve
    sideways_distance = (@ball_x - @ball_start_x) * @launch_heading_z - @ball_z * @launch_heading_x
    @largest_curve = sideways_distance if sideways_distance.abs > @largest_curve.abs
  end

  def finish_flight(result)
    return if @result
    @result = result
    add_trail_point
    @result_tail_duration = result == :goal ? 2.0 : 1.2
  end

  def report_shot
    {
      result: @result,
      goal_line_cross_x: @goal_line_cross_x,
      goal_line_cross_y: @goal_line_cross_y,
      curve: @largest_curve,
      is_knuckle_ball: @is_knuckle_ball,
      distance: @setup[:distance]
    }
  end
end
