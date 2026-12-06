class SolitairGame
  def initialize
    @board_screen_left = (Display.width - BOARD_WIDTH) / 2
    @board_screen_top = (Display.height - BOARD_HEIGHT) / 2
    @is_quitting = false
    load_high_score
    start_new_game
  end

  def press_tableau_column_key(column_index)
    @cursor_pile_index = FIRST_TABLEAU_PILE_INDEX + column_index
    if @selected_pile_index == NO_PILE_INDEX
      select_face_up_cards_or_turn_top_card(column_index)
    else
      move_selected_cards_to_tableau(column_index)
      clear_selection
    end
  end

  def press_space_or_enter_key
    if @selected_pile_index == NO_PILE_INDEX
      case @cursor_pile_index
      when STOCK_PILE_INDEX
        deal_stock_cards_or_reset_stock
      when WASTE_PILE_INDEX
        select_waste_top_card
      when FOUNDATION_PILE_INDEX_RANGE
        select_foundation_top_card(@cursor_pile_index - FIRST_FOUNDATION_PILE_INDEX)
      else
        select_face_up_cards_or_turn_top_card(@cursor_pile_index - FIRST_TABLEAU_PILE_INDEX)
      end
      return
    end

    case @cursor_pile_index
    when FOUNDATION_PILE_INDEX_RANGE
      move_selected_card_to_foundation(@cursor_pile_index - FIRST_FOUNDATION_PILE_INDEX)
    when TABLEAU_PILE_INDEX_RANGE
      move_selected_cards_to_tableau(@cursor_pile_index - FIRST_TABLEAU_PILE_INDEX)
    end
    clear_selection
  end

  def press_foundation_key
    if @selected_pile_index == NO_PILE_INDEX
      is_cursor_before_last_foundation =
        @cursor_pile_index >= FIRST_FOUNDATION_PILE_INDEX &&
        @cursor_pile_index < LAST_FOUNDATION_PILE_INDEX
      @cursor_pile_index = is_cursor_before_last_foundation ? @cursor_pile_index + 1 : FIRST_FOUNDATION_PILE_INDEX
    else
      move_selected_card_to_foundation(find_suit_index(find_selected_card))
      clear_selection
    end
  end

  def press_key(key)
    case key
    when "0"
      @cursor_pile_index = WASTE_PILE_INDEX
      select_waste_top_card if @selected_pile_index == NO_PILE_INDEX
    when "1", "2", "3", "4", "5", "6", "7"
      press_tableau_column_key(key.to_i - 1)
    when "h"
      move_cursor_by(-1)
    when "l"
      move_cursor_by(1)
    when "j", "k"
      card_index_step = key == "j" ? 1 : -1
      if @selected_pile_index == NO_PILE_INDEX
        scroll_cursor_column_by(card_index_step)
      else
        shift_selected_tableau_card_index_by(card_index_step)
      end
    when "d"
      clear_selection
      deal_stock_cards_or_reset_stock
    when " ", "\r", "\n"
      press_space_or_enter_key
    when "a"
      move_first_playable_card_to_foundation
    when "f"
      press_foundation_key
    when "n"
      start_new_game
    when "q"
      @is_quitting = true
    end
  end

  def run
    @screen_sprite = Sprite.new(Display.width, Display.height, FONT_SIZE)
    STDIN.raw!
    begin
      until @is_quitting
        draw_board
        @screen_sprite.push(0, 0)
        press_key(STDIN.getch)
      end
      draw_end_screen
      @screen_sprite.push(0, 0)
      # Any key closes the end screen.
      STDIN.getch
    ensure
      STDIN.cooked!
      @screen_sprite.delete
    end
  end
end

SolitairGame.new.run
