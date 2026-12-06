class SolitairGame
  def move_cursor_by(pile_index_step)
    @cursor_pile_index += pile_index_step
    @cursor_pile_index = LAST_TABLEAU_PILE_INDEX if @cursor_pile_index < STOCK_PILE_INDEX
    @cursor_pile_index = STOCK_PILE_INDEX if @cursor_pile_index > LAST_TABLEAU_PILE_INDEX
  end

  def clear_selection
    @selected_pile_index = NO_PILE_INDEX
  end

  def select_waste_top_card
    @selected_pile_index = WASTE_PILE_INDEX unless @waste_cards.empty?
  end

  def select_foundation_top_card(suit_index)
    return if @foundation_card_counts[suit_index] == 0

    @selected_pile_index = FIRST_FOUNDATION_PILE_INDEX + suit_index
  end

  def turn_top_card_face_up(column_index)
    column_cards = @tableau_columns[column_index]
    top_card_index = column_cards.length - 1
    column_cards[top_card_index] = -1 - column_cards[top_card_index]
    @move_count += 1
  end

  def select_face_up_cards_or_turn_top_card(column_index)
    column_cards = @tableau_columns[column_index]
    return if column_cards.empty?

    if is_face_up?(column_cards.last)
      @selected_pile_index = FIRST_TABLEAU_PILE_INDEX + column_index
      @selected_tableau_card_index = find_first_face_up_card_index(column_cards)
      scroll_to_show_card(column_index, @selected_tableau_card_index)
    else
      turn_top_card_face_up(column_index)
    end
  end

  def shift_selected_tableau_card_index_by(card_index_step)
    return unless TABLEAU_PILE_INDEX_RANGE === @selected_pile_index

    column_index = @selected_pile_index - FIRST_TABLEAU_PILE_INDEX
    column_cards = @tableau_columns[column_index]
    card_index = @selected_tableau_card_index + card_index_step
    return if card_index < 0 ||
      card_index >= column_cards.length ||
      !is_face_up?(column_cards[card_index])

    @selected_tableau_card_index = card_index
    scroll_to_show_card(column_index, card_index)
  end

  def find_selected_card
    case @selected_pile_index
    when WASTE_PILE_INDEX
      @waste_cards.last
    when FOUNDATION_PILE_INDEX_RANGE
      suit_index = @selected_pile_index - FIRST_FOUNDATION_PILE_INDEX
      build_card_number(suit_index, @foundation_card_counts[suit_index] - 1)
    else
      @tableau_columns[@selected_pile_index - FIRST_TABLEAU_PILE_INDEX][@selected_tableau_card_index]
    end
  end
end
