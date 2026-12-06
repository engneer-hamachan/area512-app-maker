class YonkuGame
  # Moves the cursor of a list of row_count rows, wrapping at both ends.
  def move_cursor_index(cursor_index, key, row_count)
    return (cursor_index + row_count - 1) % row_count if key == :up
    return (cursor_index + 1) % row_count if key == :down

    cursor_index
  end

  def find_first_shown_index(cursor_index)
    cursor_index < LIST_ROW_COUNT ? 0 : cursor_index - LIST_ROW_COUNT + 1
  end

  def draw_title(title, note)
    @screen_sprite.fill(BACKGROUND_COLOR)
    @screen_sprite.fill_rect(0, 0, SCREEN_WIDTH, TITLE_BAR_HEIGHT, BOX_COLOR)
    @screen_sprite.text(4, 0, title, EMPHASIS_COLOR)
    @screen_sprite.text(SCREEN_WIDTH - note.length * CHARACTER_WIDTH - 4, 0, note, SELECTED_COLOR)
  end

  def draw_footer(first_line, second_line)
    @screen_sprite.line(0, FOOTER_TOP, SCREEN_WIDTH - 1, FOOTER_TOP, BORDER_COLOR)
    @screen_sprite.text(4, FOOTER_TOP + 2, first_line, SELECTED_COLOR)
    @screen_sprite.text(4, FOOTER_TOP + 2 + LINE_HEIGHT, second_line, TEXT_COLOR)
  end

  # A row of the list on the right of the machine.
  def draw_list_row(row_index, text, is_selected, is_unusable)
    row_top = LIST_TOP + row_index * LINE_HEIGHT
    @screen_sprite.fill_rect(LIST_LEFT - 3, row_top, SCREEN_WIDTH - LIST_LEFT + 3, LINE_HEIGHT, SELECTED_COLOR) if is_selected
    text_color = is_selected ? INK_COLOR : (is_unusable ? DIM_COLOR : TEXT_COLOR)
    @screen_sprite.text(LIST_LEFT, row_top, text, text_color)
  end

  # The machine from above and from the side, on the left of the screen.
  def draw_machine(part_indices, is_see_through)
    machine = YonkuMachine.new(
      @screen_sprite, YonkuGame.collect_part_numbers_by_slot(part_indices), YonkuGame.find_body_shape(part_indices)
    )
    machine.draw_top(MACHINE_CENTER_SCREEN_X, TOP_VIEW_CENTER_SCREEN_Y, MACHINE_PIXELS_PER_MILLIMETER, is_see_through)
    @screen_sprite.line(5, SIDE_VIEW_GROUND_SCREEN_Y, LIST_LEFT - 11, SIDE_VIEW_GROUND_SCREEN_Y, BORDER_COLOR)
    machine.draw_side(MACHINE_CENTER_SCREEN_X, SIDE_VIEW_GROUND_SCREEN_Y, MACHINE_PIXELS_PER_MILLIMETER, false, 0.0)
  end
end
