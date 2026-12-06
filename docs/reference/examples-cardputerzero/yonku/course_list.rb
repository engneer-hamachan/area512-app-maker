class YonkuGame
  # Returns the chosen course index, or nil to go back. The cursor starts on the course raced last.
  def choose_course
    course_count = COURSE_NAMES.length
    selected_course_text = Area512Data.load(SELECTED_COURSE_DATA_NAME)
    cursor_index = selected_course_text ? selected_course_text.strip.to_i : 0

    loop do
      fastest_milliseconds = COURSE_FASTEST_MILLISECONDS[cursor_index]
      draw_title(
        "COURSE #{cursor_index + 1}/#{course_count}",
        "S #{make_milliseconds_text(fastest_milliseconds + RANK_S_MARGIN)}  A #{make_milliseconds_text(fastest_milliseconds + RANK_A_MARGIN)}"
      )
      first_shown_index = cursor_index < COURSE_ROW_COUNT ? 0 : cursor_index - COURSE_ROW_COUNT + 1
      row_index = 0

      while row_index < COURSE_ROW_COUNT && first_shown_index + row_index < course_count
        draw_course_row(row_index, first_shown_index + row_index, first_shown_index + row_index == cursor_index)
        row_index += 1
      end

      draw_footer(COURSE_DESCRIPTIONS[cursor_index], COURSE_START_GUIDE)
      @screen_sprite.push(0, 0)
      key = @key_input.wait_for_key
      return nil if key == :back
      return cursor_index if key == :enter

      cursor_index = move_cursor_index(cursor_index, key, course_count)
    end
  end

  # The course name, then the rank and time of its best run.
  def draw_course_row(row_index, course_index, is_selected)
    row_top = COURSE_ROW_TOP + row_index * COURSE_ROW_HEIGHT
    @screen_sprite.fill_rect(0, row_top - 3, SCREEN_WIDTH, 20, SELECTED_COLOR) if is_selected
    @screen_sprite.text(11, row_top, COURSE_NAMES[course_index], is_selected ? INK_COLOR : TEXT_COLOR)
    best_milliseconds = read_best_milliseconds(course_index)

    unless best_milliseconds
      @screen_sprite.text(SCREEN_WIDTH - 9 * CHARACTER_WIDTH - 11, row_top, "NO RECORD", is_selected ? INK_COLOR : DIM_COLOR)
      return
    end

    best_text = make_milliseconds_text(best_milliseconds)
    best_left = SCREEN_WIDTH - best_text.length * CHARACTER_WIDTH - 11
    @screen_sprite.text(best_left, row_top, best_text, is_selected ? INK_COLOR : TEXT_COLOR)
    draw_rank_chip(best_left - 21, row_top, find_rank_index(best_milliseconds, COURSE_FASTEST_MILLISECONDS[course_index]))
  end

  # A small letter chip for the course list.
  def draw_rank_chip(left, top, rank_index)
    @screen_sprite.fill_rect(left, top, 15, 16, RANK_COLORS[rank_index])
    @screen_sprite.text(left + 4, top, RANK_LETTERS[rank_index], BACKGROUND_COLOR)
  end
end
