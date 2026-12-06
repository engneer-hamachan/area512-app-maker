class SolitairGame
  # The removed cards, bottom first.
  def remove_selected_cards
    case @selected_pile_index
    when WASTE_PILE_INDEX
      [@waste_cards.pop]
    when FOUNDATION_PILE_INDEX_RANGE
      suit_index = @selected_pile_index - FIRST_FOUNDATION_PILE_INDEX
      @foundation_card_counts[suit_index] -= 1
      [build_card_number(suit_index, @foundation_card_counts[suit_index])]
    else
      column_cards = @tableau_columns[@selected_pile_index - FIRST_TABLEAU_PILE_INDEX]
      removed_cards = []
      removed_cards.unshift(column_cards.pop) while column_cards.length > @selected_tableau_card_index
      removed_cards
    end
  end

  def are_all_cards_on_foundations?
    @foundation_card_counts[0] == RANK_COUNT &&
      @foundation_card_counts[1] == RANK_COUNT &&
      @foundation_card_counts[2] == RANK_COUNT &&
      @foundation_card_counts[3] == RANK_COUNT
  end

  def move_selected_card_to_foundation(suit_index)
    selected_pile_index = @selected_pile_index
    is_one_card_selected_outside_foundations =
      case selected_pile_index
      when WASTE_PILE_INDEX
        true
      when FOUNDATION_PILE_INDEX_RANGE
        false
      else
        @selected_tableau_card_index ==
          @tableau_columns[selected_pile_index - FIRST_TABLEAU_PILE_INDEX].length - 1
      end
    return unless is_one_card_selected_outside_foundations &&
      foundation_accepts_card?(suit_index, find_selected_card)

    remove_selected_cards
    if TABLEAU_PILE_INDEX_RANGE === selected_pile_index
      source_column_index = selected_pile_index - FIRST_TABLEAU_PILE_INDEX
      scroll_to_show_card(source_column_index, @tableau_columns[source_column_index].length - 1)
    end
    @foundation_card_counts[suit_index] += 1
    @move_count += 1
    @is_won = are_all_cards_on_foundations?
    record_score_of_win if @is_won && !@is_win_recorded
  end

  def move_selected_cards_to_tableau(column_index)
    selected_card = find_selected_card
    return unless tableau_column_accepts_card?(column_index, selected_card)

    selected_pile_index = @selected_pile_index
    moved_cards = remove_selected_cards
    if TABLEAU_PILE_INDEX_RANGE === selected_pile_index
      source_column_index = selected_pile_index - FIRST_TABLEAU_PILE_INDEX
      scroll_to_show_card(
        source_column_index,
        find_first_face_up_card_index(@tableau_columns[source_column_index])
      )
    end
    column_cards = @tableau_columns[column_index]
    moved_cards.each { |moved_card| column_cards.push(moved_card) }
    scroll_to_show_card(column_index, find_first_face_up_card_index(column_cards))
    @move_count += 1
  end

  def is_card_playable_to_foundation?(face_up_card)
    foundation_accepts_card?(find_suit_index(face_up_card), face_up_card)
  end

  # nil when no column has one.
  def find_first_column_index_with_playable_top_card
    column_index = 0
    while column_index < TABLEAU_COLUMN_COUNT
      column_cards = @tableau_columns[column_index]
      return column_index if !column_cards.empty? &&
        is_face_up?(column_cards.last) &&
        is_card_playable_to_foundation?(column_cards.last)

      column_index += 1
    end
    nil
  end

  # A selection is kept when no card can move.
  def move_first_playable_card_to_foundation
    if !@waste_cards.empty? && is_card_playable_to_foundation?(@waste_cards.last)
      @selected_pile_index = WASTE_PILE_INDEX
    else
      column_index = find_first_column_index_with_playable_top_card
      return if column_index.nil?

      @selected_pile_index = FIRST_TABLEAU_PILE_INDEX + column_index
      @selected_tableau_card_index = @tableau_columns[column_index].length - 1
    end
    move_selected_card_to_foundation(find_suit_index(find_selected_card))
    clear_selection
  end
end
