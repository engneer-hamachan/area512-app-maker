class SolitairGame
  def build_shuffled_card_numbers
    card_numbers = []
    i = 0
    while i < CARD_COUNT
      card_numbers.push(i)
      i += 1
    end
    i = card_numbers.length - 1
    while i > 0
      j = RNG.random_int % (i + 1)
      swapped_card_number = card_numbers[i]
      card_numbers[i] = card_numbers[j]
      card_numbers[j] = swapped_card_number
      i -= 1
    end
    card_numbers
  end

  def start_new_game
    card_numbers = build_shuffled_card_numbers
    @tableau_columns = []
    column_index = 0
    while column_index < TABLEAU_COLUMN_COUNT
      column_cards = []
      n = 0
      while n <= column_index
        card_number = card_numbers.pop
        column_cards.push(n < column_index ? -1 - card_number : card_number)
        n += 1
      end
      @tableau_columns.push(column_cards)
      column_index += 1
    end
    @stock_cards = card_numbers
    @waste_cards = []
    @foundation_card_counts = [0, 0, 0, 0]
    @scrolled_card_counts = [0, 0, 0, 0, 0, 0, 0]
    @cursor_pile_index = STOCK_PILE_INDEX
    @selected_pile_index = NO_PILE_INDEX
    @move_count = 0
    @score = 0
    @elapsed_seconds = 0
    @start_microseconds = Machine.uptime_us
    @is_won = false
    @is_win_recorded = false
  end

  def deal_stock_cards_or_reset_stock
    if @stock_cards.empty?
      @stock_cards = @waste_cards.reverse
      @waste_cards = []
    else
      dealt_card_count = 0
      while dealt_card_count < CARD_COUNT_PER_DEAL && !@stock_cards.empty?
        @waste_cards.push(@stock_cards.pop)
        dealt_card_count += 1
      end
    end
  end
end
