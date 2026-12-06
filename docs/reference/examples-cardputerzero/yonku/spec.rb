class YonkuGame
  # The numbers the race works out from the whole car, by YonkuCar#set_spec, on two pages of the graph
  # sprite: speed first, then cornering and landing. TAB in the slot list turns the pages.
  def draw_spec(spec_page_index)
    car = YonkuCar.new(YonkuGame.collect_part_numbers_by_slot(@part_indices))
    sprite = @graph_sprite
    sprite.fill(BACKGROUND_COLOR)
    brake_friction_number = read_chosen_part_number(11, 1)

    if spec_page_index == 1
      push_acceleration = (car.voltage / car.resistance - car.no_load_current) * car.force_per_ampere / car.effective_mass
      drive_percent = read_chosen_part_number(0, 2) * 0.001 * read_chosen_part_number(GEAR_SLOT_INDEX, 2) * 0.001 *
                      read_chosen_part_number(13, 1) * 0.001 * read_chosen_part_number(14, 1) * 0.001 *
                      read_chosen_part_number(5, 2) * 0.1
      spec_texts = [
        "TOP", make_top_speed_text,
        "ACCEL", sprintf("%.1fm/s2", push_acceleration),
        "MOTOR", sprintf("%drpm %.1fmNm", read_chosen_part_number(MOTOR_SLOT_INDEX, 1), read_chosen_part_number(MOTOR_SLOT_INDEX, 2) * 0.01),
        "BATT", sprintf("%.2fV %dmOhm", read_chosen_part_number(12, 1) * 0.001, read_chosen_part_number(12, 2) + read_chosen_part_number(15, 1)),
        "GEAR", sprintf("%.2f:1 WB%d", read_chosen_part_number(GEAR_SLOT_INDEX, 3) * 0.001, read_chosen_part_number(0, 1)),
        "DRIVE", sprintf("%.1f", drive_percent) + "%",
        "TIRE", sprintf("%.1fmm", read_chosen_part_number(4, 1) * 0.1),
        "ROLL", sprintf("%.3f", car.rolling_resistance),
        "AERO", "drag#{read_chosen_part_number(1, 1) / 10} down#{read_chosen_part_number(1, 2) / 10}"
      ]
    else
      spec_texts = [
        "GRIP", sprintf("%.2f", car.grip_coefficient),
        "SCRUB", sprintf("%.3f", car.corner_scrub),
        "ROLLER", sprintf("%.3f", car.roller_friction),
        "WIDE", "#{(read_chosen_part_number(8, 1) + read_chosen_part_number(9, 1)) / 2}mm",
        "STAB", (read_chosen_part_number(6, 2) + read_chosen_part_number(7, 2) + read_chosen_part_number(10, 2)).to_s,
        "BOUNCE", sprintf("%.2f", car.bounce_factor),
        "LAND", sprintf("%.2fm/s", car.landing_limit),
        "CORNER", sprintf("%.0fm/s2", car.corner_limit),
        "BRAKE", brake_friction_number == 0 ? "none" : sprintf("%.3f", car.brake_friction)
      ]
    end

    index = 0

    while index < spec_texts.length
      row_top = 2 + index / 2 * GRAPH_LINE_HEIGHT
      sprite.text(3, row_top, spec_texts[index], BORDER_COLOR)
      sprite.text(3 + 7 * GRAPH_CHARACTER_WIDTH, row_top, spec_texts[index + 1], SELECTED_COLOR)
      index += 2
    end
  end
end
