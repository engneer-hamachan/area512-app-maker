class YonkuRace
  def measure_car_height(car)
    return car.height if car.is_airborne

    @course.measure_track_height(car.segment_index, car.distance / @course.measure_lane_length(car.segment_index, car.lane), car.lane)
  end

  def convert_height_to_screen_y(height)
    FLOOR_SCREEN_Y - (height * PIXELS_PER_HEIGHT_METER).to_i
  end

  # Rise per run of the car on the screen: the track's slope, or the flight path in the air.
  def measure_screen_slope(car)
    screen_slope = car.is_airborne ? car.vertical_speed / (car.speed + 0.1) : @course.measure_slope(car.segment_index, car.lane)
    screen_slope *= PIXELS_PER_HEIGHT_METER / PIXELS_PER_METER
    return 0.6 if screen_slope > 0.6
    return -0.6 if screen_slope < -0.6

    screen_slope
  end

  # One frame: the stands and their boards moving slower than the track, the floor, speed lines,
  # the track, the ghost and the car (is_with_cars), the map and the numbers.
  def render(is_with_cars)
    @frame_count += 1
    frame_count = @frame_count
    sprite = @sprite
    car = @car
    course = @course
    sprite.fill(BACKGROUND_COLOR)
    sprite.fill_rect(0, VIEW_TOP, SCREEN_WIDTH, 38, DARK_COLOR)
    stand_scroll_pixel_count = (car.measure_progress(course) * PIXELS_PER_METER * 0.3).to_i
    stand_row_index = 0

    while stand_row_index < 3
      person_screen_x = -(stand_scroll_pixel_count % 16) - (stand_row_index % 2) * 8
      person_screen_y = VIEW_TOP + 10 + stand_row_index * 11

      while person_screen_x < SCREEN_WIDTH + 8
        sprite.fill_circle(person_screen_x, person_screen_y, 3, (person_screen_x / 8 + stand_row_index) % 3 == 0 ? BRONZE_COLOR : GOLD_COLOR)
        sprite.fill_rect(person_screen_x - 3, person_screen_y + 4, 7, 4, STAND_COLORS[(person_screen_x / 16 + stand_row_index * 2) % 5])
        person_screen_x += 16
      end

      stand_row_index += 1
    end

    sprite.fill_rect(0, VIEW_TOP + 38, SCREEN_WIDTH, 3, SILVER_COLOR)
    board_screen_x = -(stand_scroll_pixel_count % 213)

    while board_screen_x < SCREEN_WIDTH
      sprite.fill_rect(board_screen_x + 27, VIEW_TOP + 42, 85, 14, RED_COLOR)
      sprite.text(board_screen_x + 31, VIEW_TOP + 41, "MINI 4WD", YELLOW_COLOR)
      sprite.fill_rect(board_screen_x + 133, VIEW_TOP + 42, 53, 14, BLUE_COLOR)
      sprite.text(board_screen_x + 143, VIEW_TOP + 41, "GO!!", SILVER_COLOR)
      board_screen_x += 213
    end

    sprite.fill_rect(0, FLOOR_SCREEN_Y + TRACK_THICKNESS, SCREEN_WIDTH, VIEW_BOTTOM - FLOOR_SCREEN_Y - TRACK_THICKNESS, GREEN_COLOR)

    if is_with_cars && car.speed > 6.0
      speed_line_length = (car.speed * 4).to_i
      speed_line_index = 0

      while speed_line_index < 5
        sprite.fill_rect(
          SCREEN_WIDTH - (frame_count * 41 + speed_line_index * 71) % (SCREEN_WIDTH + speed_line_length),
          VIEW_TOP + 63 + (speed_line_index * 37 + frame_count * 13) % 50, speed_line_length, 1, SILVER_COLOR
        )
        speed_line_index += 1
      end
    end

    draw_track

    if is_with_cars
      ghost = @ghost

      if ghost && !ghost.is_finished && !ghost.retire_reason
        ghost_screen_x = CAR_SCREEN_X + ((ghost.measure_progress(course) - car.measure_progress(course)) * PIXELS_PER_METER).to_i

        if ghost_screen_x < 16 || ghost_screen_x > SCREEN_WIDTH - 16
          sprite.text(
            ghost_screen_x < 16 ? 3 : SCREEN_WIDTH - 6 * CHARACTER_WIDTH - 3, VIEW_TOP + 60,
            ghost_screen_x < 16 ? "<GHOST" : "GHOST>", TEXT_COLOR
          )
        else
          @ghost_machine.draw_side(
            ghost_screen_x, convert_height_to_screen_y(measure_car_height(ghost)), CAR_PIXELS_PER_MILLIMETER, true,
            measure_screen_slope(ghost)
          )
        end
      end

      car_screen_y = convert_height_to_screen_y(measure_car_height(car))

      if car.is_airborne
        ground_screen_y = convert_height_to_screen_y(
          course.measure_track_height(car.segment_index, car.distance / course.measure_lane_length(car.segment_index, car.lane), car.lane)
        )
        sprite.fill_rect(CAR_SCREEN_X - 16, ground_screen_y - 1, 32, 3, DARK_COLOR)
      end

      @car_machine.draw_side(CAR_SCREEN_X, car_screen_y, CAR_PIXELS_PER_MILLIMETER, false, measure_screen_slope(car))

      # Rollers grinding along the fence in a corner.
      if course.measure_lane_radius(car.segment_index, car.lane) > 0.0 && !car.is_airborne
        spark_index = 0

        while spark_index < 3
          spark_screen_x = CAR_SCREEN_X + 27 - spark_index * 3
          sprite.line(
            spark_screen_x, car_screen_y - 5 - spark_index * 3,
            spark_screen_x - (frame_count * 7 + spark_index * 5) % 12 - 4, car_screen_y - 8 - spark_index * 4,
            spark_index == 0 ? YELLOW_COLOR : GOLD_COLOR
          )
          spark_index += 1
        end
      end
    end

    draw_map
    draw_hud
  end

  # The track seen from the side, one column at a time from the left edge of the screen: blue fences
  # with posts on straights, striped ones in corners and lane changes, pillars under raised track, and
  # the checkered start and finish gate.
  def draw_track
    car = @car
    course = @course
    sprite = @sprite
    segment_count = course.segment_count
    lane = car.lane
    segment_index = car.segment_index
    distance_into_segment = car.distance - CAR_SCREEN_X / PIXELS_PER_METER

    # The lane changes at the end of a lane change, the same as the car's.
    while distance_into_segment < 0.0
      segment_index = (segment_index - 1 + segment_count) % segment_count
      lane = (lane + YonkuCourse::LANE_COUNT - 1) % YonkuCourse::LANE_COUNT if course.read_segment_kind(segment_index) == YonkuCourse::LANE_CHANGE
      distance_into_segment += course.measure_lane_length(segment_index, lane)
    end

    segment_length = course.measure_lane_length(segment_index, lane)
    column_meters = COLUMN_WIDTH / PIXELS_PER_METER
    column_progress = car.measure_progress(course) - CAR_SCREEN_X / PIXELS_PER_METER
    column_screen_x = 0

    while column_screen_x < SCREEN_WIDTH
      while distance_into_segment >= segment_length
        distance_into_segment -= segment_length
        lane = (lane + 1) % YonkuCourse::LANE_COUNT if course.read_segment_kind(segment_index) == YonkuCourse::LANE_CHANGE
        segment_index = (segment_index + 1) % segment_count
        segment_length = course.measure_lane_length(segment_index, lane)
        next unless segment_index == 0

        gate_bottom_screen_y = convert_height_to_screen_y(course.read_lane_start_height(0, lane))
        row_index = 0

        while row_index < 9
          square_top = gate_bottom_screen_y - 50 + row_index * 5
          sprite.fill_rect(column_screen_x, square_top, 5, 5, row_index % 2 == 0 ? SILVER_COLOR : DARK_COLOR)
          sprite.fill_rect(column_screen_x + 5, square_top, 5, 5, row_index % 2 == 0 ? DARK_COLOR : SILVER_COLOR)
          row_index += 1
        end

        sprite.fill_rect(column_screen_x, gate_bottom_screen_y - 55, 35, 16, RED_COLOR)
        sprite.text(column_screen_x + 2, gate_bottom_screen_y - 55, "GOAL", YELLOW_COLOR)
      end

      track_height = course.measure_track_height(segment_index, distance_into_segment / segment_length, lane)
      track_screen_y = convert_height_to_screen_y(track_height)
      segment_kind = course.read_segment_kind(segment_index)
      # Counts quarter meters, for fence posts and pillars that move past at the car's speed.
      quarter_meter_count = (column_progress * 4).to_i
      is_post = quarter_meter_count != @last_quarter_meter_count
      @last_quarter_meter_count = quarter_meter_count

      if track_height > 0.004 && is_post && quarter_meter_count % 2 == 0
        sprite.fill_rect(column_screen_x, track_screen_y + TRACK_THICKNESS, 1, FLOOR_SCREEN_Y - track_screen_y, GRAY_COLOR)
      end

      sprite.fill_rect(column_screen_x, track_screen_y, COLUMN_WIDTH, TRACK_THICKNESS, GRAY_COLOR)
      sprite.fill_rect(column_screen_x, track_screen_y, COLUMN_WIDTH, 1, SILVER_COLOR)

      if segment_kind == YonkuCourse::STRAIGHT
        sprite.fill_rect(column_screen_x, track_screen_y - FENCE_HEIGHT, COLUMN_WIDTH, FENCE_HEIGHT, BLUE_COLOR)
        sprite.fill_rect(column_screen_x, track_screen_y - FENCE_HEIGHT, 1, FENCE_HEIGHT, SILVER_COLOR) if is_post
      else
        fence_row_index = 1

        while fence_row_index < FENCE_HEIGHT
          if (column_screen_x + fence_row_index * 2) % 16 < 7
            stripe_color = segment_kind == YonkuCourse::CORNER ? RED_COLOR : YELLOW_COLOR
          else
            stripe_color = segment_kind == YonkuCourse::CORNER ? SILVER_COLOR : DARK_COLOR
          end

          sprite.fill_rect(column_screen_x, track_screen_y - fence_row_index, COLUMN_WIDTH, 1, stripe_color)
          fence_row_index += 1
        end
      end

      sprite.fill_rect(column_screen_x, track_screen_y - FENCE_HEIGHT, COLUMN_WIDTH, 1, SILVER_COLOR)
      distance_into_segment += column_meters
      column_progress += column_meters
      column_screen_x += COLUMN_WIDTH
    end
  end
end
