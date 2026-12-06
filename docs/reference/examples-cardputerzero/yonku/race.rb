# A race of three laps, run as it is shown, with the car that set the course's best as the ghost.
class YonkuRace
  # Side view of the track: meters along the lane to pixels, and track height to pixels.
  PIXELS_PER_METER = 213.0
  PIXELS_PER_HEIGHT_METER = 277.0
  CAR_SCREEN_X = 107
  CAR_PIXELS_PER_MILLIMETER = 0.43
  VIEW_TOP = 18
  # The numbers are the last 30 rows of the screen: two lines of text.
  VIEW_BOTTOM = SCREEN_HEIGHT - 30
  FLOOR_SCREEN_Y = VIEW_BOTTOM - 15
  TRACK_THICKNESS = 5
  FENCE_HEIGHT = 14
  COLUMN_WIDTH = 2
  # The small course map in the top right corner.
  MAP_LEFT = SCREEN_WIDTH - 94
  MAP_TOP = 21
  MAP_WIDTH = 91
  MAP_HEIGHT = 55
  MAP_FRAME_MARGIN = 3
  TOP_SPEED_ON_GAUGE = 12.5
  SCREEN_CENTER_X = SCREEN_WIDTH / 2
  # Shirts of the people in the stands.
  STAND_COLORS = [RED_COLOR, BLUE_COLOR, GREEN_COLOR, YELLOW_COLOR, SILVER_COLOR]
  WAIT_MILLISECONDS = 5

  attr_reader :car, :course, :course_index, :previous_best_milliseconds, :is_new_best

  # best_milliseconds and best_part_indices are nil when the course has no best yet.
  def initialize(sprite, key_input, course_index, part_indices, best_milliseconds, best_part_indices)
    @sprite = sprite
    @key_input = key_input
    @course_index = course_index
    @course = YonkuCourse.new(YonkuGame::COURSE_NAMES[course_index], YonkuGame::COURSE_SEGMENT_LINES[course_index])
    @previous_best_milliseconds = best_milliseconds
    part_numbers_by_slot = YonkuGame.collect_part_numbers_by_slot(part_indices)
    @car = YonkuCar.new(part_numbers_by_slot)
    @car_machine = YonkuMachine.new(sprite, part_numbers_by_slot, YonkuGame.find_body_shape(part_indices))

    if best_part_indices
      best_part_numbers_by_slot = YonkuGame.collect_part_numbers_by_slot(best_part_indices)
      @ghost = YonkuCar.new(best_part_numbers_by_slot)
      @ghost_machine = YonkuMachine.new(sprite, best_part_numbers_by_slot, YonkuGame.find_body_shape(best_part_indices))
    end

    @frame_count = 0
    build_map
  end

  # Three red lamps light one by one and all turn to go; then the cars run in real time. Returns
  # false when the player quits, true when the car finishes or retires.
  def run_race
    lamp_index = 0

    while lamp_index <= 3
      render(true)
      @sprite.fill_rect(SCREEN_CENTER_X - 48, 30, 96, 30, DARK_COLOR)
      @sprite.rect(SCREEN_CENTER_X - 48, 30, 96, 30, SILVER_COLOR)
      index = 0

      while index < 3
        lamp_color = lamp_index == 3 ? GREEN_COLOR : (index < lamp_index ? RED_COLOR : GRAY_COLOR)
        @sprite.fill_circle(SCREEN_CENTER_X - 24 + index * 24, 45, 9, lamp_color)
        index += 1
      end

      @sprite.text(SCREEN_CENTER_X - 12, 65, "GO!", GREEN_COLOR) if lamp_index == 3
      @sprite.push(0, 0)
      sleep_ms(lamp_index == 3 ? 300 : 700)
      lamp_index += 1
    end

    started_millis = Machine.board_millis
    car = @car
    ghost = @ghost
    course = @course

    until car.is_finished || car.retire_reason
      return false if @key_input.read_key == :back

      race_seconds = (Machine.board_millis - started_millis) / 1000.0

      while car.time < race_seconds && !car.is_finished && !car.retire_reason
        car.step(course)
        ghost.step(course) if ghost
      end

      render(true)
      @sprite.push(0, 0)
      sleep_ms(WAIT_MILLISECONDS)
    end

    @is_new_best = car.is_finished && (@previous_best_milliseconds.nil? || car.finish_time < @previous_best_milliseconds / 1000.0)
    true
  end

  # A checkered banner sweeping across the track, framed so its dark squares stand out from the dark
  # background, or the car tumbling off the track and out of sight.
  def play_ending
    car = @car
    sprite = @sprite
    is_finished = car.is_finished
    start_screen_y = convert_height_to_screen_y(measure_car_height(car))
    frame_index = 0

    while frame_index < 24
      if is_finished
        render(true)
        banner_left = SCREEN_WIDTH - frame_index * 16
        sprite.fill_rect(banner_left - 4, 47, 184, 26, BORDER_COLOR)
        sprite.rect(banner_left - 3, 48, 182, 24, SELECTED_COLOR)
        square_index = 0

        while square_index < 16
          sprite.fill_rect(banner_left + square_index * 11, 50, 11, 10, square_index % 2 == 0 ? TEXT_COLOR : BACKGROUND_COLOR)
          sprite.fill_rect(banner_left + square_index * 11, 60, 11, 10, square_index % 2 == 0 ? BACKGROUND_COLOR : TEXT_COLOR)
          square_index += 1
        end

        sprite.fill_rect(banner_left + 52, 75, 72, 19, BOX_COLOR)
        sprite.rect(banner_left + 52, 75, 72, 19, SELECTED_COLOR)
        sprite.text(banner_left + 60, 76, "FINISH!", SELECTED_COLOR)
      else
        render(false)
        # Tilts of the tumble, a turn every 6 frames.
        tumble_slope = [0.4, 1.5, 6.0, -6.0, -1.5, -0.4][frame_index % 6]
        @car_machine.draw_side(
          CAR_SCREEN_X + frame_index * 8, start_screen_y - frame_index * 11 + frame_index * frame_index * 5 / 8,
          CAR_PIXELS_PER_MILLIMETER, false, tumble_slope
        )
        sprite.fill_rect(SCREEN_CENTER_X - 53, 33, 107, 21, BOX_COLOR)
        sprite.rect(SCREEN_CENTER_X - 53, 33, 107, 21, EMPHASIS_COLOR)
        sprite.text(SCREEN_CENTER_X - 44, 35, "COURSE OUT!", frame_index % 6 < 4 ? EMPHASIS_COLOR : SELECTED_COLOR)
      end

      sprite.push(0, 0)
      sleep_ms(is_finished ? 30 : 40)
      frame_index += 1
    end
  end
end
