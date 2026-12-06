class YonkuGame
  # The course out reason is wrapped at the last space that fits the column right of the machine.
  RESULT_COLUMN_CHARACTER_COUNT = (SCREEN_WIDTH - LIST_LEFT) / CHARACTER_WIDTH

  # Shows the race just run. Returns true to race again.
  def show_race_result(race)
    car = race.car
    draw_title("RESULT", race.course.name)
    draw_machine(@part_indices, false)
    car.is_finished ? draw_finish(race) : draw_course_out(car)
    draw_footer(RESULT_GUIDES[0], RESULT_GUIDES[1])
    @screen_sprite.push(0, 0)

    if car.is_finished
      finish_milliseconds = (car.finish_time * 1000).to_i
      play_rank_badge(find_rank_index(finish_milliseconds, COURSE_FASTEST_MILLISECONDS[race.course_index]))
    end

    loop do
      key = @key_input.wait_for_key
      return true if key == :enter
      return false if key == :back
    end
  end

  def draw_finish(race)
    car = race.car
    finish_milliseconds = (car.finish_time * 1000).to_i
    draw_result_row(0, "FINISH!", SELECTED_COLOR)
    draw_result_row(1, "TIME #{make_milliseconds_text(finish_milliseconds)}", TEXT_COLOR)

    if race.is_new_best
      draw_result_row(2, "NEW RECORD!", EMPHASIS_COLOR)
    else
      draw_result_row(2, "BEST #{make_milliseconds_text(race.previous_best_milliseconds)}", TEXT_COLOR)
      draw_result_row(3, "+#{make_milliseconds_text(finish_milliseconds - race.previous_best_milliseconds)}", EMPHASIS_COLOR)
    end

    previous_lap_milliseconds = 0
    lap_index = 0

    car.lap_times.each do |lap_time|
      lap_milliseconds = (lap_time * 1000).to_i
      draw_result_row(4 + lap_index, "LAP#{lap_index + 1} #{make_milliseconds_text(lap_milliseconds - previous_lap_milliseconds)}", BORDER_COLOR)
      previous_lap_milliseconds = lap_milliseconds
      lap_index += 1
    end
  end

  def draw_course_out(car)
    reason = car.retire_reason
    cut_index = reason.length
    index = 0

    while reason.length > RESULT_COLUMN_CHARACTER_COUNT && index <= RESULT_COLUMN_CHARACTER_COUNT
      cut_index = index if reason[index] == " "
      index += 1
    end

    draw_result_row(0, "COURSE OUT!", EMPHASIS_COLOR)
    draw_result_row(1, reason[0...cut_index], SELECTED_COLOR)
    draw_result_row(2, reason[cut_index + 1..-1].to_s, SELECTED_COLOR) if cut_index < reason.length
    draw_result_row(3, "LAP #{car.lap + 1} #{make_milliseconds_text((car.time * 1000).to_i)}s", TEXT_COLOR)
    hint_lines = ["Try a brake or", "a mass damper"]
    hint_lines = ["Try a weaker brake", "or more torque"] if reason.start_with?("Stalled")
    hint_lines = ["Try 2-step rollers", "or wider stays"] if reason.start_with?("Rolled")
    draw_result_row(5, hint_lines[0], BORDER_COLOR)
    draw_result_row(6, hint_lines[1], BORDER_COLOR)
  end

  def draw_result_row(row_index, text, color)
    @screen_sprite.text(LIST_LEFT, LIST_TOP + row_index * LINE_HEIGHT, text, color)
  end
end
