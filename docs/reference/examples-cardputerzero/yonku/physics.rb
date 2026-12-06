class YonkuCar
  # Moves the car on by STEP_SECONDS. In the air, and when it reaches the end of a segment, it moves
  # in EVENT_SUBSTEP_COUNT shorter moves, so that it takes off and lands near the right place.
  def step(course)
    move_count = 1
    if @is_airborne || @distance + @speed * STEP_SECONDS >= measure_path_length(course, @segment_index)
      move_count = EVENT_SUBSTEP_COUNT
    end
    @move_seconds = STEP_SECONDS / move_count

    while move_count > 0 && !@is_finished && !@retire_reason
      move(course)
      move_count -= 1
    end
  end

  def move(course)
    @time += @move_seconds
    slope = course.measure_slope(@segment_index, @lane)
    path_radius = course.measure_lane_radius(@segment_index, @lane)
    # Corners are run with the rollers on the outer fence, so a wider car takes a line further inside.
    path_radius += @line_offset if course.read_segment_kind(@segment_index) == YonkuCourse::CORNER

    if @is_airborne
      fly
    else
      drive(slope, path_radius, course.read_bank_angle(@segment_index))
    end

    return if @retire_reason

    advance(course, slope)
    check_flight(course) if @is_airborne && !@is_finished && !@retire_reason
  end

  # On a bank the track carries part of the turn, so the rollers push less on the fence and the
  # tires press harder on the track.
  def drive(slope, path_radius, bank_angle)
    speed = @speed
    dynamic_pressure = HALF_AIR_DENSITY * speed * speed
    sideways_acceleration = path_radius > 0.0 ? speed * speed / path_radius : 0.0
    fence_push_acceleration = sideways_acceleration * Math.cos(bank_angle) - GRAVITY * Math.sin(bank_angle)
    normal_force = @mass * (GRAVITY * Math.cos(bank_angle) + sideways_acceleration * Math.sin(bank_angle)) +
                   dynamic_pressure * @downforce_area
    motor_current = (@voltage - @motor_constant * speed * @motor_speed_per_speed) / @resistance
    drive_force = (motor_current - @no_load_current) * @force_per_ampere
    grip_force = normal_force * @grip_coefficient
    drive_force = grip_force if drive_force > grip_force
    drive_force = -grip_force if drive_force < -grip_force
    drive_force -= normal_force * @rolling_resistance + dynamic_pressure * @drag_area + @mass * GRAVITY * slope

    if path_radius > 0.0
      fence_push_acceleration = 0.0 if fence_push_acceleration < 0.0
      drive_force -= @roller_friction * @mass * fence_push_acceleration + normal_force * @corner_scrub / path_radius
      @retire_reason = "Rolled over in a corner" if fence_push_acceleration > @corner_limit
    end

    @speed = speed + drive_force / @effective_mass * @move_seconds
    @speed = 0.0 if @speed < 0.0

    # The rear kicked up at the foot of a slope rises and falls back onto the track.
    if @rear_lift_speed != 0.0
      @rear_lift += (@rear_lift_speed - GRAVITY * @move_seconds / 2.0) * @move_seconds
      @rear_lift_speed -= GRAVITY * @move_seconds

      if @rear_lift <= 0.0
        @rear_lift = 0.0
        @rear_lift_speed = 0.0
      end
    end

    check_stuck(slope)
  end

  def check_stuck(slope)
    if @speed > 0.05 || slope <= 0.0
      @stuck_time = 0.0
      return
    end

    @stuck_time += @move_seconds
    @retire_reason = "Stalled on a slope" if @stuck_time > STUCK_SECONDS
  end

  # Falls for one move under gravity and downforce, which stay the same through the move.
  def fly
    speed = @speed
    dynamic_pressure = HALF_AIR_DENSITY * speed * speed
    fall_acceleration = GRAVITY + dynamic_pressure * @downforce_area / @mass
    @height += (@vertical_speed - fall_acceleration * @move_seconds / 2.0) * @move_seconds
    @vertical_speed -= fall_acceleration * @move_seconds
    @speed = speed - dynamic_pressure * @drag_area / @mass * @move_seconds
  end

  # Checks the car in the air against the track under the place it has moved to.
  def check_flight(course)
    ground_height = course.measure_track_height(@segment_index, @distance / course.measure_lane_length(@segment_index, @lane), @lane)
    clearance = @height - ground_height

    if clearance <= 0.0
      land(course.measure_slope(@segment_index, @lane), ground_height)
    elsif course.measure_lane_radius(@segment_index, @lane) > 0.0 && clearance > FENCE_CLEARANCE
      fly_over_fence(course.read_segment_kind(@segment_index) == YonkuCourse::LANE_CHANGE)
    end
  end

  # A car in the air that crosses into or out of a corner or lane change between two moves is checked
  # against the fence at the crossing, which it passed @distance / @speed seconds ago.
  def cross_in_air(course, left_segment_kind)
    segment_kind = course.read_segment_kind(@segment_index)
    return if segment_kind == YonkuCourse::STRAIGHT && left_segment_kind == YonkuCourse::STRAIGHT

    seconds_since_crossing = @distance / @speed
    crossing_height = @height - (@vertical_speed + GRAVITY * seconds_since_crossing / 2.0) * seconds_since_crossing
    return unless crossing_height - course.read_lane_start_height(@segment_index, @lane) > FENCE_CLEARANCE

    fly_over_fence(segment_kind == YonkuCourse::LANE_CHANGE || left_segment_kind == YonkuCourse::LANE_CHANGE)
  end

  def fly_over_fence(is_lane_change)
    @retire_reason = is_lane_change ? "Flew off the lane change" : "Jumped into a corner"
  end

  # A car turning nose up or down in the air lands on one end first, which hits harder.
  def land(slope, ground_height)
    impact_speed = @speed * slope - @vertical_speed + (@pitch_rate * @wheelbase / 2.0).abs
    impact_speed = 0.0 if impact_speed < 0.0
    @height = ground_height
    @pitch_rate = 0.0

    if impact_speed > @landing_limit
      @retire_reason = "Bounced out on landing"
      return
    end

    @speed -= impact_speed * LANDING_SPEED_LOSS
    rebound_speed = impact_speed * @bounce_factor

    if rebound_speed < SETTLE_SPEED
      @is_airborne = false
      @vertical_speed = 0.0
    else
      @vertical_speed = @speed * slope + rebound_speed
    end
  end
end
