class YonkuGame
  MENU_ITEMS = ["RACE", "GARAGE", "QUIT"]
  MENU_CHOICES = [:race, :garage, :quit]
  MENU_ITEM_BOX_WIDTH = 80
  MENU_ITEM_BOX_HEIGHT = 18
  MENU_ITEM_SPACING = 96
  MENU_FIRST_ITEM_BOX_LEFT = (SCREEN_WIDTH - MENU_ITEM_SPACING * 2 - MENU_ITEM_BOX_WIDTH) / 2
  MENU_GROUND_TOP = 121
  MENU_ITEM_BOX_TOP = 131
  MENU_CAR_NUMBERS_TOP = 154
  MENU_CAR_PIXELS_PER_MILLIMETER = 1.2

  # Returns :race, :garage or :quit, by the cursor moved with the keys and ENTER.
  def show_menu
    cursor_index = 0

    loop do
      draw_menu(cursor_index)
      key = @key_input.wait_for_key
      return :quit if key == :back
      return MENU_CHOICES[cursor_index] if key == :enter

      cursor_index = move_cursor_index(cursor_index, key == :left ? :up : (key == :right ? :down : key), MENU_ITEMS.length)
    end
  end

  def draw_menu(cursor_index)
    sprite = @screen_sprite
    sprite.fill(BACKGROUND_COLOR)
    sprite.text(200, 18, "TIME ATTACK", SELECTED_COLOR)
    sprite.fill_rect(0, MENU_GROUND_TOP, SCREEN_WIDTH, 5, GRAY_COLOR)
    sprite.fill_rect(0, MENU_GROUND_TOP, SCREEN_WIDTH, 1, SILVER_COLOR)
    machine = YonkuMachine.new(
      sprite, YonkuGame.collect_part_numbers_by_slot(@part_indices), YonkuGame.find_body_shape(@part_indices)
    )
    machine.draw_side(SCREEN_WIDTH / 2, MENU_GROUND_TOP, MENU_CAR_PIXELS_PER_MILLIMETER, false, 0.0)

    MENU_ITEMS.each_index do |item_index|
      is_selected = item_index == cursor_index
      box_left = MENU_FIRST_ITEM_BOX_LEFT + item_index * MENU_ITEM_SPACING
      sprite.fill_rect(box_left, MENU_ITEM_BOX_TOP, MENU_ITEM_BOX_WIDTH, MENU_ITEM_BOX_HEIGHT, SELECTED_COLOR) if is_selected
      sprite.rect(box_left, MENU_ITEM_BOX_TOP, MENU_ITEM_BOX_WIDTH, MENU_ITEM_BOX_HEIGHT, is_selected ? SELECTED_COLOR : BORDER_COLOR)
      sprite.text(
        box_left + (MENU_ITEM_BOX_WIDTH - MENU_ITEMS[item_index].length * CHARACTER_WIDTH) / 2, MENU_ITEM_BOX_TOP + 1,
        MENU_ITEMS[item_index], is_selected ? INK_COLOR : TEXT_COLOR
      )
    end

    motor_name = PART_NAMES[MOTOR_SLOT_INDEX][@part_indices[MOTOR_SLOT_INDEX]]
    sprite.text(4, MENU_CAR_NUMBERS_TOP, "#{make_total_mass_text}  top #{make_top_speed_text}  #{motor_name}", TEXT_COLOR)
    # The title has a sprite of its own with a big font. Its place is left untouched: EMPHASIS_COLOR
    # is in no other part of this screen, and is pushed as transparent, so the title does not blink.
    sprite.fill_rect(TITLE_LOGO_LEFT, TITLE_LOGO_TOP, TITLE_LOGO_WIDTH, TITLE_LOGO_HEIGHT, EMPHASIS_COLOR)
    sprite.push(0, 0, EMPHASIS_COLOR)
    @title_sprite.fill(BACKGROUND_COLOR)
    @title_sprite.text(0, 0, "MINI 4WD", EMPHASIS_COLOR)
    @title_sprite.push(TITLE_LOGO_LEFT, TITLE_LOGO_TOP)
  end
end
