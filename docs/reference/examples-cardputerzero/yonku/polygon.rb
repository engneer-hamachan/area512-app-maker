class YonkuPolygon
  def self.fill(sprite, screen_xs, screen_ys, color)
    screen_y = screen_ys.min
    bottom_screen_y = screen_ys.max

    while screen_y <= bottom_screen_y
      fill_screen_row(sprite, screen_xs, screen_ys, screen_y, color)
      screen_y += 1
    end
  end

  # Fills between pairs of edge crossings of the line through the middle of the row.
  def self.fill_screen_row(sprite, screen_xs, screen_ys, screen_y, color)
    crossing_screen_xs = []
    point_count = screen_xs.length
    middle_screen_y = screen_y + 0.5
    index = 0

    while index < point_count
      next_index = (index + 1) % point_count
      from_screen_y = screen_ys[index]
      to_screen_y = screen_ys[next_index]

      if (from_screen_y <= middle_screen_y && middle_screen_y < to_screen_y) ||
         (to_screen_y <= middle_screen_y && middle_screen_y < from_screen_y)
        crossing_screen_xs.push(
          screen_xs[index] +
            (middle_screen_y - from_screen_y) * (screen_xs[next_index] - screen_xs[index]) / (to_screen_y - from_screen_y)
        )
      end

      index += 1
    end

    crossing_screen_xs.sort!
    index = 0

    while index + 1 < crossing_screen_xs.length
      left_screen_x = (crossing_screen_xs[index] + 0.5).to_i
      right_screen_x = (crossing_screen_xs[index + 1] + 0.5).to_i
      sprite.fill_rect(left_screen_x, screen_y, right_screen_x - left_screen_x, 1, color) if right_screen_x > left_screen_x
      index += 2
    end
  end

  def self.outline(sprite, screen_xs, screen_ys, color)
    point_count = screen_xs.length
    index = 0

    while index < point_count
      next_index = (index + 1) % point_count
      sprite.line(screen_xs[index], screen_ys[index], screen_xs[next_index], screen_ys[next_index], color)
      index += 1
    end
  end
end
