class YonkuCar
  def advance(course, slope)
    @distance += @speed * @move_seconds
    path_length = measure_path_length(course, @segment_index)

    while @distance >= path_length
      @distance -= path_length
      left_segment_kind = course.read_segment_kind(@segment_index)
      @lane = (@lane + 1) % YonkuCourse::LANE_COUNT if left_segment_kind == YonkuCourse::LANE_CHANGE
      @segment_index += 1

      if @segment_index == course.segment_count
        @segment_index = 0
        finish_lap
        return if @is_finished || @retire_reason
      end

      if @is_airborne
        cross_in_air(course, left_segment_kind)
        return if @retire_reason
      end

      next_slope = course.measure_slope(@segment_index, @lane)

      # Leaving a crest, the car keeps rising along the old slope while the track falls away, turning
      # as the rear still kicked up from the last dip moves it.
      if !@is_airborne && next_slope < slope - 0.001
        # It left the crest @distance / @speed seconds ago and has been falling since.
        seconds_since_crest = @distance / @speed
        @is_airborne = true
        @height = course.read_lane_start_height(@segment_index, @lane) +
                  (@speed * slope - GRAVITY * seconds_since_crest / 2.0) * seconds_since_crest
        @vertical_speed = @speed * slope - GRAVITY * seconds_since_crest
        @pitch_rate = @rear_lift > 0.0 ? @rear_lift_speed / @wheelbase : 0.0
        @rear_lift = 0.0
        @rear_lift_speed = 0.0
      # At a dip the track pushes the car up: the brake pads rub and the rear kicks up off the bend.
      elsif !@is_airborne && next_slope > slope + 0.001
        rubbed_speed_squared = @speed * @speed - 2.0 * GRAVITY * @brake_friction
        @speed = rubbed_speed_squared > 0.0 ? Math.sqrt(rubbed_speed_squared) : 0.0
        @rear_lift_speed = @speed * (next_slope - slope) * @bounce_factor
      end

      slope = next_slope
      path_length = measure_path_length(course, @segment_index)
    end
  end

  def finish_lap
    @lap_times.push(@time - @distance / @speed)
    @lap += 1
    @is_finished = true if @lap == LAP_COUNT
  end
end
