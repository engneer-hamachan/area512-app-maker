class YonkuMachine
  # From the right side. ground_screen_y is the screen row the tires stand on; a ghost is outlines
  # only.
  def draw_side(center_screen_x, ground_screen_y, pixels_per_millimeter, is_ghost, slope)
    place_drawing(center_screen_x, ground_screen_y, pixels_per_millimeter, slope, 0)
    chassis_bottom_car_z = @chassis_bottom_car_z
    body_base_car_z = chassis_bottom_car_z + 5.0
    half_wheelbase = read_part_number(0, 1) / 2.0

    unless is_ghost
      # The brake sponge hangs under the rear stay; thicker sponge reaches closer to the track.
      brake_look = read_part_number(11, 5)

      if brake_look > 0
        sponge_bottom_car_z = 4.0 - brake_look % 10
        sponge_bottom_car_z = 0.5 if sponge_bottom_car_z < 0.5
        brake_color = BRAKE_COLORS[brake_look / 10]
        fill_car_box(-78, sponge_bottom_car_z, -62, chassis_bottom_car_z + 5, brake_color)
        outline_car_box(-78, sponge_bottom_car_z, -62, chassis_bottom_car_z + 5, GRAY_COLOR) if brake_color == DARK_COLOR
      end

      chassis_material = read_part_number(0, 5) % 10
      fill_car_box(-62, chassis_bottom_car_z, 62, chassis_bottom_car_z + 7, CHASSIS_COLORS[chassis_material])
      outline_car_box(-62, chassis_bottom_car_z, 62, chassis_bottom_car_z + 7, chassis_material == 2 ? GRAY_COLOR : DARK_COLOR)

      if chassis_material == 3
        [-40, -18, 18, 40].each do |hole_car_x|
          fill_car_box(hole_car_x - 5, chassis_bottom_car_z + 2, hole_car_x + 5, chassis_bottom_car_z + 5, DARK_COLOR)
        end
      end
    end

    # The body by material (ABS, light, clear, drilled).
    body_material = read_part_number(1, 5) % 10
    profile_points = @side_profile_points
    set_outline_to_points(profile_points, body_base_car_z, false)
    is_clear = is_ghost || body_material == 2
    YonkuPolygon.fill(@sprite, @outline_screen_xs, @outline_screen_ys, BODY_COLORS[body_material]) unless is_clear
    YonkuPolygon.outline(@sprite, @outline_screen_xs, @outline_screen_ys, is_clear ? SKY_COLOR : DARK_COLOR)

    unless is_ghost
      # A decal stripe along the side, and a lighter line under it.
      unless is_clear
        if @tilt_sine == 0.0
          place_screen_point(0, body_base_car_z + 5)
          YonkuPolygon.fill_screen_row(@sprite, @outline_screen_xs, @outline_screen_ys, @point_screen_y, @accent_color)
          YonkuPolygon.fill_screen_row(@sprite, @outline_screen_xs, @outline_screen_ys, @point_screen_y + 1, SILVER_COLOR)
        else
          draw_car_line(-60, body_base_car_z + 5, 50, body_base_car_z + 5, @accent_color)
        end
      end

      # The window sits under the roof, two pixels below its top and two pixels in from the side
      # outline, so the roof line stays whole at every scale.
      roof_car_z = 0
      index = 1

      while index < profile_points.length
        roof_car_z = profile_points[index] if profile_points[index] > roof_car_z
        index += 2
      end

      millimeters_per_pixel = 1.0 / @pixels_per_millimeter
      window_top_car_z = roof_car_z - (millimeters_per_pixel * 2.0 > 3.0 ? millimeters_per_pixel * 2.0 : 3.0)
      window_bottom_car_z = window_top_car_z - (millimeters_per_pixel * 3.0 > 6.0 ? millimeters_per_pixel * 3.0 : 6.0)
      window_inset = millimeters_per_pixel * 2.0
      measure_profile_span(profile_points, window_top_car_z)
      window_top_front_car_x = @span_front_car_x - window_inset
      window_top_back_car_x = @span_back_car_x + window_inset
      measure_profile_span(profile_points, window_bottom_car_z)

      if window_top_front_car_x > window_top_back_car_x &&
         @span_front_car_x - window_inset > @span_back_car_x + window_inset
        @outline_screen_xs.clear
        @outline_screen_ys.clear
        add_outline_point(window_top_front_car_x, body_base_car_z + window_top_car_z)
        add_outline_point(@span_front_car_x - window_inset, body_base_car_z + window_bottom_car_z)
        add_outline_point(@span_back_car_x + window_inset, body_base_car_z + window_bottom_car_z)
        add_outline_point(window_top_back_car_x, body_base_car_z + window_top_car_z)
        YonkuPolygon.fill(@sprite, @outline_screen_xs, @outline_screen_ys, SKY_COLOR)
      end

      if body_material == 3
        [-50, -30, 30].each do |hole_car_x|
          fill_car_box(hole_car_x - 6, body_base_car_z + 4, hole_car_x + 6, body_base_car_z + 8, DARK_COLOR)
        end
      end

      # Each wing is three numbers: two car_x of its ends, and its half width from above.
      wing_numbers = @wing_numbers
      index = 0

      while index + 2 < wing_numbers.length
        wing_back_car_x = wing_numbers[index] < wing_numbers[index + 1] ? wing_numbers[index] : wing_numbers[index + 1]
        wing_front_car_x = wing_numbers[index] < wing_numbers[index + 1] ? wing_numbers[index + 1] : wing_numbers[index]
        wing_bottom_car_z = body_base_car_z + @wing_heights[index / 3 * 2]
        fill_car_box(wing_back_car_x, wing_bottom_car_z, wing_front_car_x, body_base_car_z + @wing_heights[index / 3 * 2 + 1], @accent_color)

        if wing_bottom_car_z > body_base_car_z + 12
          wing_middle_car_x = (wing_back_car_x + wing_front_car_x) / 2
          fill_car_box(wing_middle_car_x - 1, body_base_car_z + 10, wing_middle_car_x + 1, wing_bottom_car_z, DARK_COLOR)
        end

        index += 3
      end

      draw_side_stay(9, 7, -1.0)
      draw_side_stay(8, 6, 1.0)
    end

    draw_side_tire(-half_wheelbase, is_ghost)
    draw_side_tire(half_wheelbase, is_ghost)
    # Side dampers hang low between the wheels; front and rear ones ride on the stays.
    damper_look = is_ghost ? 0 : read_part_number(10, 5)
    return if damper_look == 0

    damper_position = damper_look / 10
    damper_length = 6.0 + read_part_number(10, 0) / 10.0
    damper_height = damper_look % 10 == 3 ? 4.0 : 7.0
    damper_car_x = damper_position == 2 ? 62 : (damper_position == 3 ? -62 : 0)
    damper_bottom_car_z = chassis_bottom_car_z + (damper_position == 1 ? 2 : 8)
    fill_car_box(
      damper_car_x - damper_length / 2, damper_bottom_car_z,
      damper_car_x + damper_length / 2, damper_bottom_car_z + damper_height, SILVER_COLOR
    )
    outline_car_box(
      damper_car_x - damper_length / 2, damper_bottom_car_z,
      damper_car_x + damper_length / 2, damper_bottom_car_z + damper_height, GRAY_COLOR
    )
  end

  # Sets span_front_car_x and span_back_car_x to the front-most and back-most car_x where the side
  # outline crosses car_z.
  def measure_profile_span(profile_points, car_z)
    point_count = profile_points.length / 2
    @span_front_car_x = -1000.0
    @span_back_car_x = 1000.0
    index = 0

    while index < point_count
      next_index = (index + 1) % point_count
      from_car_x = profile_points[index * 2]
      from_car_z = profile_points[index * 2 + 1]
      to_car_x = profile_points[next_index * 2]
      to_car_z = profile_points[next_index * 2 + 1]

      if (from_car_z <= car_z && car_z < to_car_z) || (to_car_z <= car_z && car_z < from_car_z)
        crossing_car_x = from_car_x + (car_z - from_car_z) * (to_car_x - from_car_x) / (to_car_z - from_car_z)
        @span_front_car_x = crossing_car_x if crossing_car_x > @span_front_car_x
        @span_back_car_x = crossing_car_x if crossing_car_x < @span_back_car_x
      end

      index += 1
    end
  end

  # The roller stay reaches out from the chassis; the roller sits at its tip, inside the 165 mm
  # length. Seen from the side a roller is a short cylinder, as wide as its diameter. side_sign is 1
  # for the front and -1 for the rear.
  def draw_side_stay(stay_slot_index, roller_slot_index, side_sign)
    stay_material = read_part_number(stay_slot_index, 5) % 10
    half_roller_diameter = read_part_number(roller_slot_index, 3) / 2.0
    roller_kind = read_part_number(roller_slot_index, 5)
    roller_car_x = side_sign * (82.5 - half_roller_diameter)
    stay_bottom_car_z = @chassis_bottom_car_z + 5
    stay_back_car_x = roller_car_x < side_sign * 56 ? roller_car_x : side_sign * 56
    stay_front_car_x = roller_car_x < side_sign * 56 ? side_sign * 56 : roller_car_x
    fill_car_box(stay_back_car_x, stay_bottom_car_z, stay_front_car_x, stay_bottom_car_z + 2, STAY_COLORS[stay_material])
    outline_car_box(stay_back_car_x, stay_bottom_car_z, stay_front_car_x, stay_bottom_car_z + 2, GRAY_COLOR) if stay_material == 2

    if stay_material == 3
      4.times do |index|
        draw_car_line(
          side_sign * 60 - 4 + index * 2, stay_bottom_car_z + 2,
          side_sign * 60 - 3 + index * 2, stay_bottom_car_z + 6, YELLOW_COLOR
        )
      end
    end

    roller_bottom_car_z = stay_bottom_car_z - 3
    roller_back_car_x = roller_car_x - half_roller_diameter
    roller_front_car_x = roller_car_x + half_roller_diameter
    roller_color = ROLLER_COLORS[roller_kind]
    fill_car_box(roller_back_car_x, roller_bottom_car_z, roller_front_car_x, roller_bottom_car_z + 6, roller_color)

    if roller_kind == 4 || roller_kind == 6
      fill_car_box(roller_back_car_x, roller_bottom_car_z + 2, roller_front_car_x, roller_bottom_car_z + 4, RED_COLOR)
    end

    if roller_kind == 7
      fill_car_box(roller_back_car_x, roller_bottom_car_z + 2, roller_front_car_x, roller_bottom_car_z + 4, GOLD_COLOR)
    end

    if roller_kind >= 2 && roller_kind <= 4
      fill_car_box(roller_back_car_x + 1, roller_bottom_car_z + 6, roller_front_car_x - 1, roller_bottom_car_z + 10, roller_color)
    end

    if roller_kind >= 5
      fill_car_box(roller_car_x - 0.5, roller_bottom_car_z - 1, roller_car_x + 0.5, roller_bottom_car_z + 8, DARK_COLOR)
    end
  end

  # Tires, sponge ones lighter; spoke count and colors by wheel kind: aluminum bright, carbon dark.
  def draw_side_tire(axle_car_x, is_ghost)
    tire_pixel_radius = (@tire_radius * @pixels_per_millimeter + 0.5).to_i
    place_screen_point(axle_car_x, @tire_radius)
    center_screen_x = @point_screen_x
    center_screen_y = @point_screen_y
    return @sprite.circle(center_screen_x, center_screen_y, tire_pixel_radius, SKY_COLOR) if is_ghost

    is_sponge = read_part_number(4, 5) / 10 >= 7
    @sprite.fill_circle(center_screen_x, center_screen_y, tire_pixel_radius, is_sponge ? GRAY_COLOR : DARK_COLOR)
    @sprite.circle(center_screen_x, center_screen_y, tire_pixel_radius, is_sponge ? DARK_COLOR : GRAY_COLOR)
    wheel_look = read_part_number(5, 5)
    wheel_face_color = wheel_look >= 10 ? SILVER_COLOR : (wheel_look == 8 ? GRAY_COLOR : YELLOW_COLOR)
    wheel_pixel_radius = tire_pixel_radius * 6 / 10
    @sprite.fill_circle(center_screen_x, center_screen_y, wheel_pixel_radius, wheel_face_color)
    return if wheel_look == 5

    spoke_count = WHEEL_SPOKE_COUNTS[wheel_look]
    spoke_color = wheel_face_color == GRAY_COLOR ? SILVER_COLOR : DARK_COLOR
    index = 0

    while index < spoke_count
      spoke_angle = index * 6.2832 / spoke_count
      @sprite.line(
        center_screen_x, center_screen_y,
        center_screen_x + (Math.cos(spoke_angle) * wheel_pixel_radius).to_i,
        center_screen_y + (Math.sin(spoke_angle) * wheel_pixel_radius).to_i, spoke_color
      )
      index += 1
    end

    @sprite.fill_circle(center_screen_x, center_screen_y, wheel_pixel_radius / 3, wheel_look == 9 ? RED_COLOR : spoke_color)
  end
end
