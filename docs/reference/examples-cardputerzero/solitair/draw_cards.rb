class SolitairGame
  def draw_pile_label(pile_index, label_screen_left, label_screen_top, label)
    unless pile_index == @cursor_pile_index
      @screen_sprite.text(label_screen_left, label_screen_top, label, LABEL_COLOR)
      return
    end

    @screen_sprite.fill_rect(
      label_screen_left - 1,
      label_screen_top,
      label.length * CHARACTER_WIDTH + 2,
      FONT_SIZE,
      CURSOR_LABEL_BACKGROUND_COLOR
    )
    @screen_sprite.text(label_screen_left, label_screen_top, label, CURSOR_LABEL_COLOR)
  end

  def fill_card_inside(card_screen_left, card_screen_top, color)
    @screen_sprite.fill_rect(
      card_screen_left + CARD_BORDER_WIDTH,
      card_screen_top + CARD_BORDER_WIDTH,
      CARD_WIDTH - 2 * CARD_BORDER_WIDTH,
      CARD_HEIGHT - 2 * CARD_BORDER_WIDTH,
      color
    )
  end

  def draw_empty_slot(slot_screen_left, slot_screen_top)
    fill_card_inside(slot_screen_left, slot_screen_top, EMPTY_SLOT_COLOR)
    @screen_sprite.rect(slot_screen_left, slot_screen_top, CARD_WIDTH, CARD_HEIGHT, EMPTY_SLOT_EDGE_COLOR)
  end

  def draw_card_shadow(card_screen_left, card_screen_top)
    @screen_sprite.fill_rect(
      card_screen_left + CARD_SHADOW_OFFSET,
      card_screen_top + CARD_SHADOW_OFFSET,
      CARD_WIDTH,
      CARD_HEIGHT,
      CARD_SHADOW_COLOR
    )
  end

  def draw_card_back(card_screen_left, card_screen_top)
    draw_card_shadow(card_screen_left, card_screen_top)
    fill_card_inside(card_screen_left, card_screen_top, CARD_BACK_COLOR)
    @screen_sprite.rect(card_screen_left, card_screen_top, CARD_WIDTH, CARD_HEIGHT, CARD_BACK_EDGE_COLOR)
  end

  def draw_card(card_screen_left, card_screen_top, card)
    unless is_face_up?(card)
      draw_card_back(card_screen_left, card_screen_top)
      return
    end

    if is_red_card?(card)
      card_inside_color = RED_CARD_INSIDE_COLOR
      card_edge_color = RED_CARD_EDGE_COLOR
      mark_color = RED_CARD_MARK_COLOR
    else
      card_inside_color = BLACK_CARD_INSIDE_COLOR
      card_edge_color = BLACK_CARD_EDGE_COLOR
      mark_color = BLACK_CARD_MARK_COLOR
    end
    draw_card_shadow(card_screen_left, card_screen_top)
    fill_card_inside(card_screen_left, card_screen_top, card_inside_color)
    @screen_sprite.rect(card_screen_left, card_screen_top, CARD_WIDTH, CARD_HEIGHT, card_edge_color)
    @screen_sprite.text(
      card_screen_left + RANK_MARK_LEFT_IN_CARD,
      card_screen_top + RANK_MARK_TOP_IN_CARD,
      RANK_MARKS[find_rank_index(card)],
      mark_color
    )
    @screen_sprite.text(
      card_screen_left + SUIT_MARK_LEFT_IN_CARD,
      card_screen_top + SUIT_MARK_TOP_IN_CARD,
      SUIT_MARKS[find_suit_index(card)],
      mark_color
    )
  end

  def draw_selection_frame(card_screen_left, card_screen_top)
    frame_line_index = 0
    while frame_line_index < SELECTION_FRAME_THICKNESS
      frame_margin = SELECTION_FRAME_MARGIN + frame_line_index
      @screen_sprite.rect(
        card_screen_left - frame_margin,
        card_screen_top - frame_margin,
        CARD_WIDTH + 2 * frame_margin,
        CARD_HEIGHT + 2 * frame_margin,
        SELECTION_FRAME_COLOR
      )
      frame_line_index += 1
    end
  end
end
