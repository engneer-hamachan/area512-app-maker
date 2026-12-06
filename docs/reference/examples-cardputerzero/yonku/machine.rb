# Draws a machine from the parts it is built with, nose to the right: from its right side
# (machine_side.rb), or from above (machine_top.rb).
# A point is car_x mm ahead of the car's center and car_z mm up from the ground (from the side) or
# to the car's left (from above).
class YonkuMachine
  # By the look of a part: chassis and stay material, body material, roller kind, brake sponge.
  CHASSIS_COLORS = [GRAY_COLOR, SILVER_COLOR, DARK_COLOR, GRAY_COLOR]
  STAY_COLORS = [GRAY_COLOR, SILVER_COLOR, DARK_COLOR, SILVER_COLOR]
  BODY_COLORS = [RED_COLOR, BLUE_COLOR, RED_COLOR, YELLOW_COLOR]
  ROLLER_COLORS = [
    GRAY_COLOR, SKY_COLOR, GRAY_COLOR, SILVER_COLOR, SILVER_COLOR,
    SILVER_COLOR, SILVER_COLOR, SILVER_COLOR, GOLD_COLOR, SILVER_COLOR
  ]
  BRAKE_COLORS = [DARK_COLOR, SILVER_COLOR, GRAY_COLOR, DARK_COLOR, BLUE_COLOR, GREEN_COLOR, RED_COLOR, GRAY_COLOR]
  WHEEL_SPOKE_COUNTS = [5, 6, 3, 4, 8, 0, 3, 5, 5, 5, 6, 0]

  # part_numbers_by_slot: the numbers of the part in each slot, as in PART_NUMBERS. body_shape: one of
  # BODY_SHAPES.
  def initialize(sprite, part_numbers_by_slot, body_shape)
    @sprite = sprite
    @part_numbers_by_slot = part_numbers_by_slot
    @outline_from_above_points = body_shape[0]
    @cockpit_from_above_points = body_shape[1]
    @wing_numbers = body_shape[2]
    @side_profile_points = body_shape[3]
    @wing_heights = body_shape[4]
    @outline_screen_xs = []
    @outline_screen_ys = []
    @tire_radius = read_part_number(4, 1) / 20.0
    # Bigger tires lift the whole car: the chassis bottom sits 10 mm under the axle.
    @chassis_bottom_car_z = @tire_radius - 10.0
    @chassis_bottom_car_z = 1.5 if @chassis_bottom_car_z < 1.5
    @accent_color = read_part_number(1, 5) % 10 == 3 ? RED_COLOR : YELLOW_COLOR
  end

  # number_index: 0 the mass, 1 to 4 the numbers, 5 the look.
  def read_part_number(slot_index, number_index)
    @part_numbers_by_slot[slot_index][number_index]
  end

  # Where and how big the next drawing is: (center_screen_x, base_screen_y) is the car's center, on
  # the ground from the side; slope tilts the car nose up by rise per run; box_extra_pixel_count draws
  # boxes that many pixels wider and taller, as the view from above does.
  def place_drawing(center_screen_x, base_screen_y, pixels_per_millimeter, slope, box_extra_pixel_count)
    @center_screen_x = center_screen_x
    @base_screen_y = base_screen_y
    @pixels_per_millimeter = pixels_per_millimeter
    @box_extra_pixel_count = box_extra_pixel_count
    hypotenuse = Math.sqrt(1.0 + slope * slope)
    @tilt_cosine = 1.0 / hypotenuse
    @tilt_sine = slope / hypotenuse
  end

  # Sets point_screen_x and point_screen_y to the screen point of (car_x, car_z), turned with the car
  # about the point under its center.
  def place_screen_point(car_x, car_z)
    turned_pixel_x = (car_x * @tilt_cosine - car_z * @tilt_sine) * @pixels_per_millimeter
    turned_pixel_z = (car_x * @tilt_sine + car_z * @tilt_cosine) * @pixels_per_millimeter
    @point_screen_x = @center_screen_x + (turned_pixel_x + (turned_pixel_x < 0 ? -0.5 : 0.5)).to_i
    @point_screen_y = @base_screen_y - (turned_pixel_z + (turned_pixel_z < 0 ? -0.5 : 0.5)).to_i
  end

  def add_outline_point(car_x, car_z)
    place_screen_point(car_x, car_z)
    @outline_screen_xs.push(@point_screen_x)
    @outline_screen_ys.push(@point_screen_y)
  end

  def draw_car_line(from_car_x, from_car_z, to_car_x, to_car_z, color)
    place_screen_point(from_car_x, from_car_z)
    from_screen_x = @point_screen_x
    from_screen_y = @point_screen_y
    place_screen_point(to_car_x, to_car_z)
    @sprite.line(from_screen_x, from_screen_y, @point_screen_x, @point_screen_y, color)
  end

  # A filled box between two corners, a plain rectangle while the car is level.
  def fill_car_box(first_car_x, first_car_z, second_car_x, second_car_z, color)
    unless @tilt_sine == 0.0
      set_outline_to_box_corners(first_car_x, first_car_z, second_car_x, second_car_z)
      return YonkuPolygon.fill(@sprite, @outline_screen_xs, @outline_screen_ys, color)
    end

    place_screen_point(
      first_car_x < second_car_x ? first_car_x : second_car_x,
      first_car_z > second_car_z ? first_car_z : second_car_z
    )
    left_screen_x = @point_screen_x
    top_screen_y = @point_screen_y
    place_screen_point(
      first_car_x < second_car_x ? second_car_x : first_car_x,
      first_car_z > second_car_z ? second_car_z : first_car_z
    )
    pixel_width = @point_screen_x - left_screen_x + @box_extra_pixel_count
    pixel_height = @point_screen_y - top_screen_y + @box_extra_pixel_count
    @sprite.fill_rect(left_screen_x, top_screen_y, pixel_width < 1 ? 1 : pixel_width, pixel_height < 1 ? 1 : pixel_height, color)
  end

  def outline_car_box(first_car_x, first_car_z, second_car_x, second_car_z, color)
    set_outline_to_box_corners(first_car_x, first_car_z, second_car_x, second_car_z)
    YonkuPolygon.outline(@sprite, @outline_screen_xs, @outline_screen_ys, color)
  end

  def set_outline_to_box_corners(first_car_x, first_car_z, second_car_x, second_car_z)
    @outline_screen_xs.clear
    @outline_screen_ys.clear
    add_outline_point(first_car_x, first_car_z)
    add_outline_point(second_car_x, first_car_z)
    add_outline_point(second_car_x, second_car_z)
    add_outline_point(first_car_x, second_car_z)
  end

  # Sets the outline to the points [car_x, car_z, car_x, car_z, ...] raised by base_car_z.
  # is_mirrored adds the points again backwards with car_z turned over, for the half outlines of the
  # view from above.
  def set_outline_to_points(points, base_car_z, is_mirrored)
    @outline_screen_xs.clear
    @outline_screen_ys.clear
    index = 0

    while index < points.length
      add_outline_point(points[index], base_car_z + points[index + 1])
      index += 2
    end

    return unless is_mirrored

    index = points.length - 2

    while index >= 0
      add_outline_point(points[index], -points[index + 1])
      index -= 2
    end
  end
end
