class YonkuGame
  # The slots, then a LOAD BEST row after the last slot. TAB turns the left of the screen from the
  # drawing of the car to two pages of its numbers.
  def show_garage
    row_count = SLOT_COUNT + 1
    cursor_index = 0
    @spec_page_index = 0

    loop do
      draw_title("GARAGE", SLOT_HINTS[@spec_page_index] + make_total_mass_text)
      @is_graph_shown = @spec_page_index > 0
      @is_graph_shown ? draw_spec(@spec_page_index) : draw_machine(@part_indices, INSIDE_SLOT_INDICES.include?(cursor_index))
      draw_rows(cursor_index, row_count) { |row_index| row_index == SLOT_COUNT ? LOAD_BEST_TEXT : SLOT_NAMES[row_index] }

      if cursor_index == SLOT_COUNT
        draw_footer(@notice_text || LOAD_BEST_TEXT, "The car of a course's best time")
      else
        part_index = @part_indices[cursor_index]
        draw_footer(@notice_text || PART_NAMES[cursor_index][part_index], PART_DESCRIPTIONS[cursor_index][part_index])
      end

      @notice_text = nil
      key = push_screen_and_wait_for_key
      return if key == :back

      @spec_page_index = (@spec_page_index + 1) % 3 if key == :view

      if key == :enter
        cursor_index == SLOT_COUNT ? load_best_car : choose_part_for(cursor_index)
      end

      cursor_index = move_cursor_index(cursor_index, key, row_count)
    end
  end

  # Puts on the car of a course's best time. The courses are listed where the slots are.
  def load_best_car
    course_count = COURSE_NAMES.length
    cursor_index = 0
    @is_graph_shown = false

    loop do
      best_part_indices = read_best_part_indices(cursor_index)
      draw_title(LOAD_BEST_TEXT, "#{cursor_index + 1}/#{course_count}")
      draw_machine(@part_indices, false)
      draw_rows(cursor_index, course_count) { |row_index| COURSE_NAMES[row_index] }
      draw_footer(COURSE_NAMES[cursor_index], best_part_indices ? LOAD_BEST_GUIDE : "No best car for this course")
      key = push_screen_and_wait_for_key
      return if key == :back

      if key == :enter && best_part_indices
        put_on_parts_and_refit(best_part_indices)
        Area512Data.save(CAR_DATA_NAME, @part_indices.join(",") + "\n")
        @notice_text = "Loaded the best car"
        return
      end

      cursor_index = move_cursor_index(cursor_index, key, course_count)
    end
  end

  # The left of the screen shows the numbers of the part under the cursor against the part on the
  # car; TAB switches it to the drawing of the car with that part put on.
  def choose_part_for(slot_index)
    part_count = PART_NAMES[slot_index].length
    @slot_axes = SLOT_AXES[slot_index]
    cursor_index = @part_indices[slot_index]
    notice_text = nil

    loop do
      part_fits = part_fits_chassis(slot_index, cursor_index)
      draw_title(SLOT_NAMES[slot_index].upcase, "#{PART_HINTS[@is_car_shown ? 1 : 0]}#{cursor_index + 1}/#{part_count}")
      @is_graph_shown = !@is_car_shown

      if @is_car_shown
        preview_part_indices = @part_indices.dup
        preview_part_indices[slot_index] = cursor_index
        draw_machine(preview_part_indices, INSIDE_SLOT_INDICES.include?(slot_index))
      else
        draw_graph(PART_NUMBERS[slot_index][cursor_index], PART_NUMBERS[slot_index][@part_indices[slot_index]])
      end

      draw_rows(cursor_index, part_count) do |row_index|
        @is_row_unusable = !part_fits_chassis(slot_index, row_index)
        "#{row_index == @part_indices[slot_index] ? "*" : ""}#{PART_NAMES[slot_index][row_index]}"
      end

      draw_footer(
        notice_text || PART_NAMES[slot_index][cursor_index],
        part_fits ? PART_DESCRIPTIONS[slot_index][cursor_index] : NO_FIT_TEXT
      )
      notice_text = nil
      key = push_screen_and_wait_for_key
      return if key == :back

      @is_car_shown = !@is_car_shown if key == :view

      if key == :enter
        unless part_fits
          notice_text = NO_FIT_TEXT
          next
        end

        put_on_part_and_save_car(slot_index, cursor_index)
        refitted_slot_names = slot_index == 0 ? refit_drive_parts : []
        @notice_text = "Refitted #{refitted_slot_names.join(" and ")}" unless refitted_slot_names.empty?
        return
      end

      cursor_index = move_cursor_index(cursor_index, key, part_count)
    end
  end

  # The rows of the list on the right, the page the cursor is on. The block gives each row's text,
  # and sets @is_row_unusable for a row to be drawn dim.
  def draw_rows(cursor_index, row_count)
    first_shown_index = find_first_shown_index(cursor_index)
    row_index = 0

    while row_index < LIST_ROW_COUNT && first_shown_index + row_index < row_count
      @is_row_unusable = false
      row_text = yield(first_shown_index + row_index)
      draw_list_row(row_index, row_text, first_shown_index + row_index == cursor_index, @is_row_unusable)
      row_index += 1
    end
  end

  def push_screen_and_wait_for_key
    # The graph or the numbers, on a sprite of their own, go over the left. Their place is left
    # untouched, filled with BRONZE_COLOR, which is in no other part of these screens and is pushed as
    # transparent, so the graph does not blink.
    if @is_graph_shown
      @screen_sprite.fill_rect(0, GRAPH_TOP, GRAPH_WIDTH, GRAPH_HEIGHT, BRONZE_COLOR)
      @screen_sprite.push(0, 0, BRONZE_COLOR)
      @graph_sprite.push(0, GRAPH_TOP)
    else
      @screen_sprite.push(0, 0)
    end

    @key_input.wait_for_key
  end
end
