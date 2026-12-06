class YonkuMachine
  MOTOR_STRIPE_COLORS = [
    GRAY_COLOR, DARK_COLOR, GREEN_COLOR, RED_COLOR, BLUE_COLOR, SKY_COLOR, RED_COLOR,
    YELLOW_COLOR, BRONZE_COLOR, GOLD_COLOR, DARK_COLOR, BLUE_COLOR, GREEN_COLOR
  ]
  AXLE_COLORS = [SILVER_COLOR, GRAY_COLOR, DARK_COLOR, DARK_COLOR, SILVER_COLOR, DARK_COLOR]

  def convert_millimeters_to_pixels(millimeters)
    pixel_count = millimeters * @pixels_per_millimeter
    (pixel_count + (pixel_count < 0 ? -0.5 : 0.5)).to_i
  end

  # From above, with (center_screen_x, center_screen_y) the car's center. is_see_through draws the
  # body as an outline only, to show what is under it.
  def draw_top(center_screen_x, center_screen_y, pixels_per_millimeter, is_see_through)
    place_drawing(center_screen_x, center_screen_y, pixels_per_millimeter, 0.0, 1)
    brake_look = read_part_number(11, 5)

    if brake_look > 0
      brake_color = BRAKE_COLORS[brake_look / 10]
      fill_car_box(-80, -12, -70, 12, brake_color)
      outline_car_box(-80, -12, -70, 12, brake_color == GRAY_COLOR ? DARK_COLOR : GRAY_COLOR)
    end

    draw_top_stay(8, 6, 1)
    draw_top_stay(9, 7, -1)
    chassis_material = read_part_number(0, 5) % 10
    fill_car_box(-62, -30, 62, 30, CHASSIS_COLORS[chassis_material])
    outline_car_box(-62, -30, 62, 30, chassis_material == 2 ? GRAY_COLOR : DARK_COLOR)

    if chassis_material == 3
      [-40, -14, 14, 40].each do |hole_car_x|
        fill_car_box(hole_car_x - 6, 18, hole_car_x + 6, 26, BACKGROUND_COLOR)
        fill_car_box(hole_car_x - 6, -26, hole_car_x + 6, -18, BACKGROUND_COLOR)
      end
    end

    # Motor, batteries, gears, axles, bearings and terminals, placed by where the chassis puts the motor.
    motor_position = read_part_number(0, 5) / 10
    motor_car_x = [-39, 39, -14][motor_position]
    battery_car_x = [0, -20, 26][motor_position]
    half_wheelbase = read_part_number(0, 1) / 2
    axle_color = AXLE_COLORS[read_part_number(13, 5)]
    bearing_look = read_part_number(14, 5)
    bearing_color = bearing_look >= 2 ? GOLD_COLOR : (bearing_look == 1 ? SILVER_COLOR : GRAY_COLOR)

    [-half_wheelbase, half_wheelbase].each do |axle_car_x|
      fill_car_box(axle_car_x - 1, -40, axle_car_x + 1, 40, axle_color)
      [-31, 31].each { |bearing_car_z| fill_car_box(axle_car_x - 3, bearing_car_z - 2, axle_car_x + 3, bearing_car_z + 2, bearing_color) }
    end

    is_nickel_battery = read_part_number(12, 5) == 1

    [-8, 8].each do |battery_car_z|
      fill_car_box(battery_car_x - 25, battery_car_z - 7, battery_car_x + 25, battery_car_z + 7, is_nickel_battery ? BLUE_COLOR : GOLD_COLOR)
      fill_car_box(battery_car_x - 5, battery_car_z - 7, battery_car_x + 5, battery_car_z + 7, is_nickel_battery ? SKY_COLOR : DARK_COLOR)
      fill_car_box(
        battery_car_x + 25, battery_car_z - 3, battery_car_x + 28, battery_car_z + 3,
        read_part_number(15, 5) == 0 ? SILVER_COLOR : GOLD_COLOR
      )
    end

    if motor_position < 2
      draw_car_line(motor_car_x, 0, motor_position == 0 ? half_wheelbase : -read_part_number(0, 1) / 2, 0, SILVER_COLOR)
    end

    is_double_shaft = motor_position == 2
    half_motor_length = is_double_shaft ? 13 : 9
    half_motor_width = is_double_shaft ? 10 : 13
    fill_car_box(motor_car_x - half_motor_length, -half_motor_width, motor_car_x + half_motor_length, half_motor_width, SILVER_COLOR)
    stripe_color = MOTOR_STRIPE_COLORS[read_part_number(2, 5) % 13]
    fill_car_box(motor_car_x - half_motor_length, -half_motor_width, motor_car_x - half_motor_length + 4, half_motor_width, stripe_color)

    if is_double_shaft
      fill_car_box(motor_car_x + half_motor_length - 4, -half_motor_width, motor_car_x + half_motor_length, half_motor_width, stripe_color)
    end

    gear_pixel_radius = convert_millimeters_to_pixels(read_part_number(3, 1) / 80.0 + 1)
    place_screen_point(motor_car_x + (motor_position == 1 ? -12 : 12), 16)
    @sprite.fill_circle(@point_screen_x, @point_screen_y, gear_pixel_radius, read_part_number(3, 5) == 2 ? DARK_COLOR : GOLD_COLOR)
    @sprite.circle(@point_screen_x, @point_screen_y, gear_pixel_radius, BRONZE_COLOR)
    [half_wheelbase, -half_wheelbase].each { |axle_car_x| [1, -1].each { |side_sign| draw_top_tire(axle_car_x, side_sign) } }
    # The body, as an outline only when see-through or clear.
    body_material = read_part_number(1, 5) % 10
    is_clear = is_see_through || body_material == 2
    set_outline_to_points(@outline_from_above_points, 0, true)
    YonkuPolygon.fill(@sprite, @outline_screen_xs, @outline_screen_ys, BODY_COLORS[body_material]) unless is_clear
    YonkuPolygon.outline(@sprite, @outline_screen_xs, @outline_screen_ys, is_clear ? SKY_COLOR : DARK_COLOR)
    set_outline_to_points(@cockpit_from_above_points, 0, true)
    YonkuPolygon.fill(@sprite, @outline_screen_xs, @outline_screen_ys, SKY_COLOR) unless is_clear
    YonkuPolygon.outline(@sprite, @outline_screen_xs, @outline_screen_ys, is_clear ? SKY_COLOR : DARK_COLOR)

    if !is_clear && body_material == 3
      [-50, -30, 40].each do |hole_car_x|
        fill_car_box(hole_car_x - 5, 22, hole_car_x + 5, 26, BACKGROUND_COLOR)
        fill_car_box(hole_car_x - 5, -26, hole_car_x + 5, -22, BACKGROUND_COLOR)
      end
    end

    wing_numbers = @wing_numbers
    index = 0

    while index + 2 < wing_numbers.length
      wing_half_width = wing_numbers[index + 2]

      unless is_clear
        fill_car_box(wing_numbers[index], -wing_half_width, wing_numbers[index + 1], wing_half_width, @accent_color)
      end

      outline_car_box(wing_numbers[index], -wing_half_width, wing_numbers[index + 1], wing_half_width, is_clear ? SKY_COLOR : DARK_COLOR)
      index += 3
    end

    # Side dampers sit between the wheels; front and rear ones ride on the stays.
    damper_look = read_part_number(10, 5)
    return if damper_look == 0

    damper_position = damper_look / 10
    damper_length = 6.0 + read_part_number(10, 0) / 12.0
    damper_width = damper_look % 10 == 3 ? 4.0 : 6.0

    [-1, 1].each do |side_sign|
      damper_car_x = damper_position == 1 ? 0 : (damper_position == 2 ? 66 : -66)
      damper_car_z = damper_position == 1 ? side_sign * 41 : side_sign * 14
      damper_car_x_size = damper_position == 1 ? damper_length : damper_width
      damper_car_z_size = damper_position == 1 ? damper_width : damper_length
      fill_car_box(
        damper_car_x - damper_car_x_size / 2, damper_car_z - damper_car_z_size / 2,
        damper_car_x + damper_car_x_size / 2, damper_car_z + damper_car_z_size / 2, SILVER_COLOR
      )
      outline_car_box(
        damper_car_x - damper_car_x_size / 2, damper_car_z - damper_car_z_size / 2,
        damper_car_x + damper_car_x_size / 2, damper_car_z + damper_car_z_size / 2, GRAY_COLOR
      )
    end
  end

  # The stay spreads from the chassis end to the rollers, inside the 105 mm width and 165 mm length.
  # side_sign is 1 for the front and -1 for the rear.
  def draw_top_stay(stay_slot_index, roller_slot_index, side_sign)
    roller_diameter = read_part_number(roller_slot_index, 3)
    stay_tip_car_x = side_sign * (82.5 - roller_diameter / 2.0)
    roller_side_car_z = read_part_number(stay_slot_index, 1) / 2.0 - roller_diameter / 2.0
    stay_material = read_part_number(stay_slot_index, 5) % 10
    @outline_screen_xs.clear
    @outline_screen_ys.clear
    add_outline_point(side_sign * 58, 22)
    add_outline_point(stay_tip_car_x, roller_side_car_z)
    add_outline_point(stay_tip_car_x, -roller_side_car_z)
    add_outline_point(side_sign * 58, -22)
    YonkuPolygon.fill(@sprite, @outline_screen_xs, @outline_screen_ys, STAY_COLORS[stay_material])
    YonkuPolygon.outline(@sprite, @outline_screen_xs, @outline_screen_ys, stay_material == 2 ? GRAY_COLOR : DARK_COLOR)
    roller_kind = read_part_number(roller_slot_index, 5)
    roller_pixel_radius = convert_millimeters_to_pixels(roller_diameter / 2.0)
    roller_color = ROLLER_COLORS[roller_kind]
    has_ring = roller_kind == 4 || roller_kind == 6

    [roller_side_car_z, -roller_side_car_z].each do |roller_car_z|
      place_screen_point(stay_tip_car_x, roller_car_z)
      @sprite.fill_circle(@point_screen_x, @point_screen_y, roller_pixel_radius, has_ring ? RED_COLOR : roller_color)
      @sprite.fill_circle(@point_screen_x, @point_screen_y, roller_pixel_radius - 1, roller_color) if has_ring

      if roller_kind >= 2 && roller_kind <= 4 && roller_pixel_radius > 3
        @sprite.circle(@point_screen_x, @point_screen_y, roller_pixel_radius - 2, DARK_COLOR)
      end

      @sprite.pixel(@point_screen_x, @point_screen_y, DARK_COLOR)
    end
  end

  # Tire tread shows the compound: lines across, along, dots for sponge, none for slicks. side_sign
  # is 1 for the left and -1 for the right.
  def draw_top_tire(axle_car_x, side_sign)
    tire_radius = read_part_number(4, 1) / 20.0
    tire_half_width = read_part_number(4, 5) % 10 == 3 ? 4.0 : 5.0
    tire_car_z = side_sign * 39
    fill_car_box(axle_car_x - tire_radius, tire_car_z - tire_half_width, axle_car_x + tire_radius, tire_car_z + tire_half_width, DARK_COLOR)
    outline_car_box(axle_car_x - tire_radius, tire_car_z - tire_half_width, axle_car_x + tire_radius, tire_car_z + tire_half_width, GRAY_COLOR)
    compound = read_part_number(4, 5) / 10

    unless compound == 3 || compound == 4
      tread_step = compound == 0 ? 4 : 6
      tread_offset_from_axle = -tire_radius + 2

      while tread_offset_from_axle < tire_radius - 1
        tread_car_x = axle_car_x + tread_offset_from_axle

        if compound >= 7
          place_screen_point(tread_car_x, tire_car_z)
          @sprite.pixel(@point_screen_x, @point_screen_y, GRAY_COLOR)
        elsif compound == 1 || compound == 2
          draw_car_line(tread_car_x, tire_car_z, tread_car_x + 2, tire_car_z, GRAY_COLOR)
        else
          draw_car_line(tread_car_x, tire_car_z - tire_half_width + 1, tread_car_x, tire_car_z + tire_half_width - 1, GRAY_COLOR)
        end

        tread_offset_from_axle += tread_step
      end
    end

    wheel_look = read_part_number(5, 5)
    draw_car_line(
      axle_car_x - tire_radius * 0.6, tire_car_z - side_sign * tire_half_width,
      axle_car_x + tire_radius * 0.6, tire_car_z - side_sign * tire_half_width,
      wheel_look >= 10 ? SILVER_COLOR : (wheel_look == 8 ? GRAY_COLOR : YELLOW_COLOR)
    )
  end
end
