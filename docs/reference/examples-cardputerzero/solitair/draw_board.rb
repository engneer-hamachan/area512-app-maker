class SolitairGame
  def find_first_visible_waste_card_index
    first_visible_waste_card_index = @waste_cards.length - VISIBLE_WASTE_CARD_COUNT
    first_visible_waste_card_index < 0 ? 0 : first_visible_waste_card_index
  end

  def find_waste_card_screen_left(card_index)
    @board_screen_left +
      WASTE_SLOT_LEFT_IN_BOARD +
      (card_index - find_first_visible_waste_card_index) * WASTE_CARD_STEP_WIDTH
  end

  def draw_waste_cards(card_screen_top)
    if @waste_cards.empty?
      draw_empty_slot(@board_screen_left + WASTE_SLOT_LEFT_IN_BOARD, card_screen_top)
      return
    end

    card_index = find_first_visible_waste_card_index
    while card_index < @waste_cards.length
      draw_card(find_waste_card_screen_left(card_index), card_screen_top, @waste_cards[card_index])
      card_index += 1
    end
  end

  def draw_top_row
    card_screen_top = @board_screen_top + TOP_ROW_CARD_TOP_IN_BOARD
    draw_pile_label(STOCK_PILE_INDEX, @board_screen_left + PILE_LABEL_LEFT_IN_SLOT, @board_screen_top, "ST")
    if @stock_cards.empty?
      draw_empty_slot(@board_screen_left, card_screen_top)
    else
      draw_card_back(@board_screen_left, card_screen_top)
    end
    draw_pile_label(
      WASTE_PILE_INDEX,
      @board_screen_left + WASTE_SLOT_LEFT_IN_BOARD + PILE_LABEL_LEFT_IN_SLOT,
      @board_screen_top,
      "WA"
    )
    draw_waste_cards(card_screen_top)
    suit_index = 0
    while suit_index < SUIT_COUNT
      slot_screen_left = @board_screen_left + FIRST_FOUNDATION_SLOT_LEFT_IN_BOARD + suit_index * COLUMN_WIDTH
      pile_index = FIRST_FOUNDATION_PILE_INDEX + suit_index
      draw_pile_label(pile_index, slot_screen_left + PILE_LABEL_LEFT_IN_SLOT, @board_screen_top, "F#{suit_index + 1}")
      foundation_card_count = @foundation_card_counts[suit_index]
      if foundation_card_count == 0
        draw_empty_slot(slot_screen_left, card_screen_top)
      else
        draw_card(slot_screen_left, card_screen_top, build_card_number(suit_index, foundation_card_count - 1))
      end
      draw_selection_frame(slot_screen_left, card_screen_top) if @selected_pile_index == pile_index
      suit_index += 1
    end
  end

  def build_column_label(column_index)
    face_down_card_count = count_face_down_cards(@tableau_columns[column_index])
    column_label = "#{column_index + 1}"
    column_label = "#{column_label}(#{face_down_card_count})" if face_down_card_count > 0
    column_label
  end

  def draw_scroll_bar(column_index, column_screen_left, tableau_screen_top)
    column_cards = @tableau_columns[column_index]
    return if column_cards.length <= VISIBLE_CARD_COUNT_PER_COLUMN

    scrolled_card_count = @scrolled_card_counts[column_index]
    bar_screen_left = column_screen_left + SCROLL_BAR_LEFT_IN_COLUMN
    mark_screen_left = column_screen_left + SCROLL_MARK_LEFT_IN_COLUMN
    @screen_sprite.line(
      bar_screen_left,
      tableau_screen_top,
      bar_screen_left,
      tableau_screen_top + SCROLL_BAR_HEIGHT,
      SCROLL_BAR_COLOR
    )
    @screen_sprite.text(
      mark_screen_left,
      tableau_screen_top + UP_SCROLL_MARK_TOP_IN_TABLEAU,
      "^",
      scrolled_card_count > 0 ? SCROLLABLE_MARK_COLOR : UNSCROLLABLE_MARK_COLOR
    )
    @screen_sprite.text(
      mark_screen_left,
      tableau_screen_top + DOWN_SCROLL_MARK_TOP_IN_TABLEAU,
      "v",
      scrolled_card_count < find_max_scrolled_card_count(column_cards) ? SCROLLABLE_MARK_COLOR : UNSCROLLABLE_MARK_COLOR
    )
  end

  def draw_tableau_column(column_index)
    column_screen_left = @board_screen_left + column_index * COLUMN_WIDTH
    tableau_screen_top = @board_screen_top + TABLEAU_TOP_IN_BOARD
    column_cards = @tableau_columns[column_index]
    pile_index = FIRST_TABLEAU_PILE_INDEX + column_index
    column_label = build_column_label(column_index)
    draw_pile_label(
      pile_index,
      column_screen_left + (CARD_WIDTH - column_label.length * COLUMN_LABEL_CHARACTER_WIDTH) / 2,
      @board_screen_top + COLUMN_LABEL_TOP_IN_BOARD,
      column_label
    )
    row_index = 0
    while row_index < VISIBLE_CARD_COUNT_PER_COLUMN
      card_index = find_card_index_in_row(column_index, row_index)
      break if card_index >= column_cards.length

      card_screen_top = tableau_screen_top + row_index * STACKED_CARD_STEP_HEIGHT
      draw_card(column_screen_left, card_screen_top, column_cards[card_index])
      if @selected_pile_index == pile_index && card_index >= @selected_tableau_card_index
        draw_selection_frame(column_screen_left, card_screen_top)
      end
      row_index += 1
    end
    draw_empty_slot(column_screen_left, tableau_screen_top) if column_cards.empty?
    draw_scroll_bar(column_index, column_screen_left, tableau_screen_top)
  end

  def draw_board
    @screen_sprite.fill(SCREEN_COLOR)
    @screen_sprite.fill_rect(
      @board_screen_left + TOP_PANEL_LEFT_IN_BOARD,
      @board_screen_top,
      TOP_PANEL_WIDTH,
      TOP_PANEL_HEIGHT,
      TOP_PANEL_COLOR
    )
    draw_top_row
    column_index = 0
    while column_index < TABLEAU_COLUMN_COUNT
      draw_tableau_column(column_index)
      column_index += 1
    end
    if @selected_pile_index == WASTE_PILE_INDEX
      draw_selection_frame(
        find_waste_card_screen_left(@waste_cards.length - 1),
        @board_screen_top + TOP_ROW_CARD_TOP_IN_BOARD
      )
    end
  end

  def draw_end_screen
    end_screen_lines = [
      ["Solitair", END_SCREEN_TITLE_COLOR],
      ["", END_SCREEN_TEXT_COLOR],
      [@is_won ? "Complete." : "Bye.", END_SCREEN_TEXT_COLOR],
      ["Moves #{@move_count}", END_SCREEN_DETAIL_COLOR],
      ["Time #{format_minutes_and_seconds(@elapsed_seconds)}", END_SCREEN_DETAIL_COLOR],
      ["Score #{@score}", END_SCREEN_DETAIL_COLOR],
      ["Best #{@high_score}", END_SCREEN_DETAIL_COLOR]
    ]
    @screen_sprite.fill(SCREEN_COLOR)
    line_screen_top = (Display.height - end_screen_lines.length * END_SCREEN_LINE_HEIGHT) / 2
    end_screen_lines.each do |end_screen_line|
      line_text = end_screen_line[0]
      @screen_sprite.text(
        (Display.width - line_text.length * END_SCREEN_CHARACTER_WIDTH) / 2,
        line_screen_top,
        line_text,
        end_screen_line[1]
      )
      line_screen_top += END_SCREEN_LINE_HEIGHT
    end
  end
end
