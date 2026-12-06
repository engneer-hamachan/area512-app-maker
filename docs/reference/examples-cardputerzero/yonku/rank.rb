class YonkuGame
  # S, A and B: each letter is 7 rows of 5 cells, the left cell in bit 4.
  RANK_GLYPH_ROWS = [
    [0x0f, 0x10, 0x10, 0x0e, 0x01, 0x01, 0x1e],
    [0x0e, 0x11, 0x11, 0x1f, 0x11, 0x11, 0x11],
    [0x1e, 0x11, 0x11, 0x1e, 0x11, 0x11, 0x1e]
  ]
  # The badge sits at the right edge of the result rows.
  RANK_BADGE_LEFT = SCREEN_WIDTH - 59
  RANK_BADGE_TOP = 19
  RANK_BADGE_WIDTH = 56
  RANK_BADGE_HEIGHT = 63
  # The letter lands large and shrinks to its cell size in the badge.
  RANK_LANDING_CELL_SIZES = [8, 6]
  RANK_BADGE_CELL_SIZE = 5
  RANK_LETTER_SHADOW_OFFSET = 3
  RANK_SPARKLE_ARM_LENGTHS = [3, 6, 4]

  # A letter in 5x7 cells of cell_size pixels, leaning right like a racing number: each pixel row
  # sits a third of a pixel further right than the row under it.
  def draw_rank_letter(left, top, rank_index, cell_size, color)
    glyph_rows = RANK_GLYPH_ROWS[rank_index]
    letter_height = 7 * cell_size
    pixel_row_index = 0

    while pixel_row_index < letter_height
      glyph_row_bits = glyph_rows[pixel_row_index / cell_size]
      row_left = left + (letter_height - 1 - pixel_row_index) / 3
      column_index = 0

      while column_index < 5
        if glyph_row_bits & (0x10 >> column_index) != 0
          @screen_sprite.fill_rect(row_left + column_index * cell_size, top + pixel_row_index, cell_size, 1, color)
        end

        column_index += 1
      end

      pixel_row_index += 1
    end
  end

  # The letter centered in the badge with a dark shadow under it.
  def draw_rank_letter_in_badge(rank_index, cell_size)
    letter_width = 5 * cell_size + (7 * cell_size - 1) / 3
    letter_left = RANK_BADGE_LEFT + (RANK_BADGE_WIDTH - letter_width) / 2
    letter_top = RANK_BADGE_TOP + 16 + (RANK_BADGE_HEIGHT - 19 - 7 * cell_size) / 2
    draw_rank_letter(
      letter_left + RANK_LETTER_SHADOW_OFFSET, letter_top + RANK_LETTER_SHADOW_OFFSET, rank_index, cell_size, BACKGROUND_COLOR
    )
    draw_rank_letter(letter_left, letter_top, rank_index, cell_size, RANK_COLORS[rank_index])
  end

  def draw_rank_badge(rank_index)
    sprite = @screen_sprite
    rank_color = RANK_COLORS[rank_index]
    sprite.fill_rect(RANK_BADGE_LEFT, RANK_BADGE_TOP, RANK_BADGE_WIDTH, RANK_BADGE_HEIGHT, BOX_COLOR)
    sprite.rect(RANK_BADGE_LEFT, RANK_BADGE_TOP, RANK_BADGE_WIDTH, RANK_BADGE_HEIGHT, rank_color)
    sprite.rect(RANK_BADGE_LEFT + 3, RANK_BADGE_TOP + 3, RANK_BADGE_WIDTH - 6, RANK_BADGE_HEIGHT - 6, BORDER_COLOR)
    sprite.fill_rect(RANK_BADGE_LEFT + 3, RANK_BADGE_TOP + 3, RANK_BADGE_WIDTH - 6, 14, rank_color)
    sprite.text(RANK_BADGE_LEFT + (RANK_BADGE_WIDTH - 4 * CHARACTER_WIDTH) / 2, RANK_BADGE_TOP + 1, "RANK", BACKGROUND_COLOR)
    draw_rank_letter_in_badge(rank_index, RANK_BADGE_CELL_SIZE)
  end

  # A four-pointed sparkle around an S badge.
  def draw_sparkle(center_screen_x, center_screen_y, arm_length, color)
    @screen_sprite.line(center_screen_x - arm_length, center_screen_y, center_screen_x + arm_length, center_screen_y, color)
    @screen_sprite.line(center_screen_x, center_screen_y - arm_length, center_screen_x, center_screen_y + arm_length, color)
    @screen_sprite.fill_rect(center_screen_x - 1, center_screen_y - 1, 3, 3, color)
  end

  # The letter lands on the badge large and shrinks to its place; an S then sparkles.
  def play_rank_badge(rank_index)
    RANK_LANDING_CELL_SIZES.each do |cell_size|
      clear_rank_area
      draw_rank_letter_in_badge(rank_index, cell_size)
      @screen_sprite.push(0, 0)
      sleep_ms(60)
    end

    clear_rank_area
    draw_rank_badge(rank_index)
    @screen_sprite.push(0, 0)
    return unless rank_index == 0

    RANK_SPARKLE_ARM_LENGTHS.each do |arm_length|
      sleep_ms(90)
      clear_rank_area
      draw_rank_badge(rank_index)
      draw_sparkle(RANK_BADGE_LEFT + 1, RANK_BADGE_TOP + 20, arm_length, SELECTED_COLOR)
      draw_sparkle(RANK_BADGE_LEFT + RANK_BADGE_WIDTH - 3, RANK_BADGE_TOP + RANK_BADGE_HEIGHT - 5, arm_length, SELECTED_COLOR)
      @screen_sprite.push(0, 0)
    end
  end

  # The right edge of the result rows, which holds nothing but the badge.
  def clear_rank_area
    @screen_sprite.fill_rect(RANK_BADGE_LEFT - 3, RANK_BADGE_TOP - 1, SCREEN_WIDTH - RANK_BADGE_LEFT + 3, 73, BACKGROUND_COLOR)
  end
end
