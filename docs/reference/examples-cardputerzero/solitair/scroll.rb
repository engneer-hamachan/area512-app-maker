class SolitairGame
  def find_max_scrolled_card_count(column_cards)
    if column_cards.length <= VISIBLE_CARD_COUNT_PER_COLUMN
      0
    else
      column_cards.length - VISIBLE_CARD_COUNT_PER_COLUMN
    end
  end

  def clamp_scrolled_card_count(column_index)
    max_scrolled_card_count = find_max_scrolled_card_count(@tableau_columns[column_index])
    @scrolled_card_counts[column_index] =
      @scrolled_card_counts[column_index].clamp(0, max_scrolled_card_count)
  end

  # Clamped first, as the column may have lost cards.
  def scroll_to_show_card(column_index, card_index)
    clamp_scrolled_card_count(column_index)
    column_cards = @tableau_columns[column_index]
    return if column_cards.length <= VISIBLE_CARD_COUNT_PER_COLUMN
    return if card_index == 0 || card_index == column_cards.length - 1

    first_middle_card_index = @scrolled_card_counts[column_index] + 1
    last_middle_card_index = first_middle_card_index + MIDDLE_ROW_COUNT - 1
    if card_index < first_middle_card_index
      @scrolled_card_counts[column_index] = card_index - 1
    elsif card_index > last_middle_card_index
      @scrolled_card_counts[column_index] = card_index - MIDDLE_ROW_COUNT
    end
    clamp_scrolled_card_count(column_index)
  end

  def scroll_cursor_column_by(card_index_step)
    return unless TABLEAU_PILE_INDEX_RANGE === @cursor_pile_index

    column_index = @cursor_pile_index - FIRST_TABLEAU_PILE_INDEX
    @scrolled_card_counts[column_index] += card_index_step
    clamp_scrolled_card_count(column_index)
  end

  def find_card_index_in_row(column_index, row_index)
    column_cards = @tableau_columns[column_index]
    return row_index if column_cards.length <= VISIBLE_CARD_COUNT_PER_COLUMN

    case row_index
    when 0 then 0
    when LAST_ROW_INDEX then column_cards.length - 1
    else @scrolled_card_counts[column_index] + row_index
    end
  end
end
