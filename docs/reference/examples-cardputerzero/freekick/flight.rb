# From the eight settings to the ball leaving the foot.
class FreeKickGame
  def launch_ball(settings)
    foot = settings[:foot]
    boot = settings[:boot]
    power = settings[:power]
    error_scale = (0.1 + 0.24 * settings[:run]) * FOOT_ERROR_FACTORS[foot] * BOOT_ERROR_FACTORS[boot] *
      (power > 86 ? 1.0 + (power - 86) / 14.0 : 1.0)
    struck_spot_x = settings[:spot_x] + next_random_normal * 0.2 * error_scale
    struck_spot_y = settings[:spot_y] + next_random_normal * 0.2 * error_scale
    contact_offset_x = struck_spot_x * 0.1875
    contact_offset_y = struck_spot_y * 0.1875
    speed = (6.0 + 0.2 * power) * (0.74 + 0.05 * settings[:run]) * 1.3 * FOOT_SPEED_FACTORS[foot] *
      BOOT_SPEED_FACTORS[boot] *
      (1.0 - 0.3 * (contact_offset_x * contact_offset_x + contact_offset_y * contact_offset_y))
    spin = speed * 0.5064 * FOOT_SPIN_FACTORS[foot] * BOOT_SPIN_FACTORS[boot]
    side_spin = spin * contact_offset_x + FOOT_CURL_SPINS[foot]
    top_spin = spin * contact_offset_y
    # A knuckle ball is what the player chose (the centre, struck hard); the
    # small spin his error adds does not turn it into a spinning ball.
    chosen_side_spin = settings[:spot_x] * 0.1875 * spin + FOOT_CURL_SPINS[foot]
    chosen_top_spin = settings[:spot_y] * 0.1875 * spin
    is_knuckle_ball = chosen_side_spin * chosen_side_spin + chosen_top_spin * chosen_top_spin < 1.0 &&
      speed > 26.5
    if is_knuckle_ball
      side_spin *= 0.3
      top_spin *= 0.3
    end
    # The caption names the kick that was chosen, for the same reason.
    kind = is_knuckle_ball ? "無回転" :
      (chosen_side_spin.abs >= 1.2 ? "カーブ" : (chosen_top_spin >= 1.5 ? "ドライブ" : "ストレート"))
    speed *= 1.0 + next_random_normal * 0.03 * error_scale
    {
      speed: speed,
      yaw: @goal_yaw / RADIANS_PER_DEGREE + settings[:aim] + next_random_normal * 1.0 * error_scale,
      elevation: settings[:lift] - struck_spot_y + next_random_normal * 0.9 * error_scale,
      side_spin: side_spin,
      top_spin: top_spin,
      is_knuckle_ball: is_knuckle_ball,
      knuckle_seed: next_random_bits,
      kind: kind
    }
  end

  # The broadcast caption: speed, spin and what the kick looks like.
  def build_kick_caption(launch)
    spin_per_second = Math.sqrt(launch[:side_spin] ** 2 + launch[:top_spin] ** 2)
    "#{(launch[:speed] * 3.6 + 0.5).to_i}km/h #{format_one_decimal(spin_per_second)}r/s #{launch[:kind]}"
  end

  def find_drag_coefficient(speed)
    return 0.45 if speed <= 10.0
    return 0.22 if speed >= 20.0
    fraction = (speed - 10.0) / 10.0
    0.45 - 0.23 * fraction * fraction * (3.0 - 2.0 * fraction)
  end

  def find_lift_coefficient(spin_ratio)
    spin_ratio <= 0.0 ? 0.0 : 1.0 / (2.0 + 1.0 / spin_ratio)
  end

  def start_flight(settings)
    reset_flight
    launch = @launch = launch_ball(settings)
    yaw = launch[:yaw] * RADIANS_PER_DEGREE
    elevation = launch[:elevation] * RADIANS_PER_DEGREE
    @launch_heading_x = Math.sin(yaw)
    @launch_heading_z = Math.cos(yaw)
    horizontal_speed = launch[:speed] * Math.cos(elevation)
    @ball_velocity_x = horizontal_speed * @launch_heading_x
    @ball_velocity_z = horizontal_speed * @launch_heading_z
    @ball_velocity_y = launch[:speed] * Math.sin(elevation)
    @ball_spin_y = -TWO_PI * launch[:side_spin]
    @ball_spin_x = TWO_PI * launch[:top_spin] * @launch_heading_z
    @ball_spin_z = -TWO_PI * launch[:top_spin] * @launch_heading_x
    @is_knuckle_ball = launch[:is_knuckle_ball]
    knuckle_seed = launch[:knuckle_seed]
    @knuckle_frequency_1 = 1.5 + (knuckle_seed & 0xff) / 127.5
    @knuckle_frequency_2 = 1.5 + ((knuckle_seed >> 8) & 0xff) / 127.5
    @knuckle_phase_1 = ((knuckle_seed >> 16) & 0xff) / 40.6
    knuckle_seed = (knuckle_seed * 69069 + 1) & 0xffffff
    @knuckle_phase_2 = (knuckle_seed & 0xff) / 40.6
    # The keeper's misreading of this ball: larger when it is fast and from
    # far (a close ball he reads well), and for a knuckle ball once its
    # wobble has had a long flight to grow.
    @keeper_misread_distance = (((knuckle_seed >> 4) & 0xff) / 127.5 - 1.0) * 0.85 *
      clamp((launch[:speed] - 22.0) / 9.0, 0.15, 1.0) * (1.45 - 0.085 * clamp(@stage, 1, 12)) *
      clamp((@setup[:distance] - 14.0) / 10.0, 0.3, 1.0) *
      (@is_knuckle_ball ? 1.0 + 32.0 * clamp((@setup[:distance] - 19.0) / 7.0, 0.0, 1.0) : 1.0)
    @is_ball_flying = true
    @keeper_next_read_time = 0
    @goal_line_cross_x = @goal_line_cross_y = nil
    @has_keeper_seen_ball = false
    @keeper_target_x = @keeper_x
    @keeper_target_y = 1.0
    @keeper_time_to_target = 9.0
    @keeper_last_read_time = 0.0
    add_trail_point
  end

  def is_flight_done?
    !@is_ball_flying || (@result && @time_after_result >= @result_tail_duration)
  end

  def add_trail_point
    return if @trail_points.length >= TRAIL_POINT_LIMIT
    @last_trail_ball_x = @ball_x
    @last_trail_ball_y = @ball_y
    @last_trail_ball_z = @ball_z
    @trail_points.push([@ball_x, @ball_y, @ball_z])
  end
end
