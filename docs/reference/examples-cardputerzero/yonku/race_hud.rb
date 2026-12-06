class YonkuRace
  # Segments a to g of each digit 0-9, as bits 0-6.
  DIGIT_SEGMENT_BITS = [0x3f, 0x06, 0x5b, 0x4f, 0x66, 0x6d, 0x7d, 0x07, 0x7f, 0x6f]
  # [left, top, width, height] of segments a to g in a digit 9 pixels wide and 16 tall.
  DIGIT_SEGMENT_RECTS = [[1, 0, 7, 2], [7, 1, 2, 7], [7, 9, 2, 7], [1, 14, 7, 2], [0, 9, 2, 7], [0, 1, 2, 7], [1, 8, 7, 1]]
  LAP_LEFT = SCREEN_WIDTH - 7 * CHARACTER_WIDTH - 16
  GHOST_GAP_LEFT = SCREEN_WIDTH - 90

  # The course name and lap above the view; under it the time as "ss.cc" in seven-segment digits, a
  # bar of 14 blocks filling up to TOP_SPEED_ON_GAUGE with km/h beside it, and the seconds the car is
  # behind the ghost: the ghost's lead in meters at the ghost's speed.
  def draw_hud
    sprite = @sprite
    car = @car
    sprite.fill_rect(0, 0, SCREEN_WIDTH, VIEW_TOP, BACKGROUND_COLOR)
    sprite.text(3, 1, @course.name, EMPHASIS_COLOR)
    lap_number = car.lap < YonkuCar::LAP_COUNT ? car.lap + 1 : YonkuCar::LAP_COUNT
    sprite.text(LAP_LEFT, 1, "LAP #{lap_number}/#{YonkuCar::LAP_COUNT}", SELECTED_COLOR)
    sprite.fill_rect(0, VIEW_BOTTOM, SCREEN_WIDTH, SCREEN_HEIGHT - VIEW_BOTTOM, BACKGROUND_COLOR)
    sprite.line(0, VIEW_BOTTOM, SCREEN_WIDTH, VIEW_BOTTOM, BORDER_COLOR)
    time_hundredths = (car.time * 100).to_i
    time_hundredths = 9999 if time_hundredths > 9999
    sprite.fill_rect(29, VIEW_BOTTOM + 20, 2, 2, SELECTED_COLOR)
    digit_index = 0

    while digit_index < 4
      segment_bits = DIGIT_SEGMENT_BITS[time_hundredths / 10 ** (3 - digit_index) % 10]
      digit_left = 5 + digit_index * 12 + (digit_index > 1 ? 5 : 0)
      segment_index = 0

      while segment_index < 7
        if segment_bits & (1 << segment_index) != 0
          segment_rect = DIGIT_SEGMENT_RECTS[segment_index]
          sprite.fill_rect(
            digit_left + segment_rect[0], VIEW_BOTTOM + 6 + segment_rect[1], segment_rect[2], segment_rect[3], SELECTED_COLOR
          )
        end

        segment_index += 1
      end

      digit_index += 1
    end

    speed = car.speed
    lit_block_count = (speed / TOP_SPEED_ON_GAUGE * 14).to_i
    block_index = 0

    while block_index < 14
      block_color = DARK_COLOR

      if block_index < lit_block_count
        block_color = block_index >= 11 ? RED_COLOR : (block_index >= 7 ? YELLOW_COLOR : GREEN_COLOR)
      end

      block_height = 8 + block_index * 5 / 8
      sprite.fill_rect(69 + block_index * 7, VIEW_BOTTOM + 25 - block_height, 5, block_height, block_color)
      block_index += 1
    end

    sprite.text(169, VIEW_BOTTOM + 9, "#{(speed * 3.6).to_i}km/h", TEXT_COLOR)
    ghost = @ghost
    return if ghost.nil? || ghost.is_finished || ghost.retire_reason || ghost.speed < 0.5

    ghost_gap_seconds = (ghost.measure_progress(@course) - car.measure_progress(@course)) / ghost.speed
    ghost_gap_hundredths = (ghost_gap_seconds.abs * 100).to_i
    sprite.text(GHOST_GAP_LEFT, VIEW_BOTTOM + 1, "GHOST", TEXT_COLOR)
    sprite.text(
      GHOST_GAP_LEFT + 8, VIEW_BOTTOM + 14,
      "#{ghost_gap_seconds < 0.0 ? "-" : "+"}#{ghost_gap_hundredths / 100}.#{(ghost_gap_hundredths % 100).to_s.rjust(2, "0")}",
      ghost_gap_seconds < 0.0 ? SELECTED_COLOR : EMPHASIS_COLOR
    )
  end

  # Screen points along the middle lane for the small map.
  def build_map
    course = @course
    course.measure_poses
    fit_map(course)
    @map_screen_xs = []
    @map_screen_ys = []
    segment_index = 0

    while segment_index < course.segment_count
      division_count = course.count_map_divisions(segment_index)
      division_index = 0

      while division_index < division_count
        course.move_pose_to(segment_index, division_index * 1.0 / division_count)
        @map_screen_xs.push(MAP_LEFT + ((course.pose_x - @map_left_pose_x) * @map_pixels_per_meter).to_i)
        @map_screen_ys.push(MAP_TOP + ((@map_top_pose_y - course.pose_y) * @map_pixels_per_meter).to_i)
        division_index += 1
      end

      segment_index += 1
    end
  end

  def fit_map(course)
    left_pose_x = 0.0
    right_pose_x = 0.0
    bottom_pose_y = 0.0
    top_pose_y = 0.0
    segment_index = 0

    while segment_index < course.segment_count
      course.move_pose_to(segment_index, 0.5)
      left_pose_x = course.pose_x if course.pose_x < left_pose_x
      right_pose_x = course.pose_x if course.pose_x > right_pose_x
      bottom_pose_y = course.pose_y if course.pose_y < bottom_pose_y
      top_pose_y = course.pose_y if course.pose_y > top_pose_y
      segment_index += 1
    end

    map_margin = 0.6
    pixels_per_meter_across = (MAP_WIDTH - 2) / (right_pose_x - left_pose_x + map_margin * 2)
    pixels_per_meter_down = (MAP_HEIGHT - 2) / (top_pose_y - bottom_pose_y + map_margin * 2)
    @map_pixels_per_meter = pixels_per_meter_across < pixels_per_meter_down ? pixels_per_meter_across : pixels_per_meter_down
    @map_left_pose_x = (left_pose_x + right_pose_x) / 2 - MAP_WIDTH / 2.0 / @map_pixels_per_meter
    @map_top_pose_y = (top_pose_y + bottom_pose_y) / 2 + MAP_HEIGHT / 2.0 / @map_pixels_per_meter
  end

  # The course as lines between the map's points, and a dot for each car between the points around
  # it.
  def draw_map
    sprite = @sprite
    point_count = @map_screen_xs.length
    sprite.fill_rect(
      MAP_LEFT - MAP_FRAME_MARGIN, MAP_TOP - MAP_FRAME_MARGIN,
      MAP_WIDTH + MAP_FRAME_MARGIN * 2, MAP_HEIGHT + MAP_FRAME_MARGIN * 2, BACKGROUND_COLOR
    )
    sprite.rect(
      MAP_LEFT - MAP_FRAME_MARGIN, MAP_TOP - MAP_FRAME_MARGIN,
      MAP_WIDTH + MAP_FRAME_MARGIN * 2, MAP_HEIGHT + MAP_FRAME_MARGIN * 2, BORDER_COLOR
    )
    index = 0

    while index < point_count
      next_index = (index + 1) % point_count
      sprite.line(@map_screen_xs[index], @map_screen_ys[index], @map_screen_xs[next_index], @map_screen_ys[next_index], SILVER_COLOR)
      index += 1
    end

    draw_car_on_map(@ghost, SKY_COLOR) if @ghost
    draw_car_on_map(@car, RED_COLOR)
  end

  def draw_car_on_map(car, color)
    course = @course
    segment_index = 0
    point_index = 0

    while segment_index < car.segment_index
      point_index += course.count_map_divisions(segment_index)
      segment_index += 1
    end

    division_position = car.distance / course.measure_lane_length(segment_index, car.lane) * course.count_map_divisions(segment_index)
    point_count = @map_screen_xs.length
    point_index = (point_index + division_position.to_i) % point_count
    fraction_to_next_point = division_position - division_position.to_i
    next_point_index = (point_index + 1) % point_count
    car_map_screen_x = @map_screen_xs[point_index] + (@map_screen_xs[next_point_index] - @map_screen_xs[point_index]) * fraction_to_next_point
    car_map_screen_y = @map_screen_ys[point_index] + (@map_screen_ys[next_point_index] - @map_screen_ys[point_index]) * fraction_to_next_point
    @sprite.fill_circle(car_map_screen_x.to_i, car_map_screen_y.to_i, 3, color)
  end
end
