class YonkuGame
  # The graph is drawn on a sprite of its own with a smaller font, over the left of the screen.
  GRAPH_TOP = 18
  GRAPH_WIDTH = 157
  GRAPH_HEIGHT = 118
  GRAPH_FONT_SIZE = 12
  GRAPH_CHARACTER_WIDTH = 6
  GRAPH_LINE_HEIGHT = 13
  GRAPH_CENTER_X = 79
  GRAPH_CENTER_Y = 58
  GRAPH_RADIUS = 33
  GRAPH_LABEL_GAP = 4
  NO_FIT_TEXT = "Does not fit this chassis"

  # How far out a part's value of an axis sits: 0.2 for the slot's lowest, 1.0 for its highest.
  def measure_axis_fraction(axis_index, part_numbers)
    axis = @slot_axes[axis_index]
    axis_span = axis[5] - axis[4]
    return 0.6 if axis_span == 0

    0.2 + 0.8 * (part_numbers[axis[1]] - axis[4]) / axis_span
  end

  def make_axis_value_text(axis_index, part_numbers)
    axis = @slot_axes[axis_index]
    sprintf("%.#{axis[3]}f", part_numbers[axis[1]] * axis[2])
  end

  # The part's numbers on a polygon with one spoke per axis: the part under the cursor filled, the
  # part on the car outlined. Each spoke's label and value sit at its tip: on one line above or below
  # the polygon, on two lines beside it. Two axes are shown as bars.
  def draw_graph(part_numbers, fitted_part_numbers)
    sprite = @graph_sprite
    sprite.fill(BACKGROUND_COLOR)
    axis_count = @slot_axes.length
    return draw_bars(part_numbers, fitted_part_numbers) if axis_count < 3

    outer_graph_xs = []
    outer_graph_ys = []
    part_graph_xs = []
    part_graph_ys = []
    fitted_graph_xs = []
    fitted_graph_ys = []
    axis_index = 0

    while axis_index < axis_count
      spoke_angle = Math::PI * 2.0 * axis_index / axis_count - Math::PI / 2.0
      spoke_cosine = Math.cos(spoke_angle)
      spoke_sine = Math.sin(spoke_angle)
      outer_graph_xs.push(GRAPH_CENTER_X + (spoke_cosine * GRAPH_RADIUS).to_i)
      outer_graph_ys.push(GRAPH_CENTER_Y + (spoke_sine * GRAPH_RADIUS).to_i)
      axis_fraction = measure_axis_fraction(axis_index, part_numbers)
      part_graph_xs.push(GRAPH_CENTER_X + (spoke_cosine * GRAPH_RADIUS * axis_fraction).to_i)
      part_graph_ys.push(GRAPH_CENTER_Y + (spoke_sine * GRAPH_RADIUS * axis_fraction).to_i)
      axis_fraction = measure_axis_fraction(axis_index, fitted_part_numbers)
      fitted_graph_xs.push(GRAPH_CENTER_X + (spoke_cosine * GRAPH_RADIUS * axis_fraction).to_i)
      fitted_graph_ys.push(GRAPH_CENTER_Y + (spoke_sine * GRAPH_RADIUS * axis_fraction).to_i)
      sprite.line(GRAPH_CENTER_X, GRAPH_CENTER_Y, outer_graph_xs[axis_index], outer_graph_ys[axis_index], BORDER_COLOR)
      label = @slot_axes[axis_index][0]
      value_text = make_axis_value_text(axis_index, part_numbers)
      tip_graph_x = GRAPH_CENTER_X + (spoke_cosine * (GRAPH_RADIUS + GRAPH_LABEL_GAP)).to_i
      tip_graph_y = GRAPH_CENTER_Y + (spoke_sine * (GRAPH_RADIUS + GRAPH_LABEL_GAP)).to_i

      if spoke_cosine.abs < 0.3
        label_left = tip_graph_x - (label.length + value_text.length + 1) * GRAPH_CHARACTER_WIDTH / 2
        label_top = spoke_sine < 0.0 ? tip_graph_y - GRAPH_LINE_HEIGHT : tip_graph_y
        sprite.text(label_left, label_top, label, BORDER_COLOR)
        sprite.text(label_left + (label.length + 1) * GRAPH_CHARACTER_WIDTH, label_top, value_text, SELECTED_COLOR)
      else
        label_width = (label.length > value_text.length ? label.length : value_text.length) * GRAPH_CHARACTER_WIDTH
        label_left = spoke_cosine > 0.0 ? tip_graph_x + GRAPH_LABEL_GAP : tip_graph_x - GRAPH_LABEL_GAP - label_width
        label_top = tip_graph_y - GRAPH_LINE_HEIGHT
        label_top = tip_graph_y - GRAPH_LINE_HEIGHT * 2 if spoke_sine < -0.3
        label_top = tip_graph_y if spoke_sine > 0.3
        sprite.text(label_left, label_top, label, BORDER_COLOR)
        sprite.text(label_left, label_top + GRAPH_LINE_HEIGHT, value_text, SELECTED_COLOR)
      end

      axis_index += 1
    end

    YonkuPolygon.outline(sprite, outer_graph_xs, outer_graph_ys, BORDER_COLOR)
    YonkuPolygon.fill(sprite, part_graph_xs, part_graph_ys, EMPHASIS_COLOR)
    YonkuPolygon.outline(sprite, part_graph_xs, part_graph_ys, SELECTED_COLOR)
    YonkuPolygon.outline(sprite, fitted_graph_xs, fitted_graph_ys, TEXT_COLOR)
  end

  # One bar per axis, with a mark where the part on the car reaches.
  def draw_bars(part_numbers, fitted_part_numbers)
    sprite = @graph_sprite
    axis_index = 0

    while axis_index < @slot_axes.length
      bar_top = 18 + axis_index * 43
      value_text = make_axis_value_text(axis_index, part_numbers)
      sprite.text(5, bar_top, @slot_axes[axis_index][0], BORDER_COLOR)
      sprite.text(149 - value_text.length * GRAPH_CHARACTER_WIDTH, bar_top, value_text, SELECTED_COLOR)
      sprite.rect(5, bar_top + 15, 144, 13, BORDER_COLOR)
      sprite.fill_rect(6, bar_top + 16, (142 * measure_axis_fraction(axis_index, part_numbers)).to_i, 11, EMPHASIS_COLOR)
      sprite.fill_rect(6 + (142 * measure_axis_fraction(axis_index, fitted_part_numbers)).to_i, bar_top + 13, 1, 17, TEXT_COLOR)
      axis_index += 1
    end
  end
end
