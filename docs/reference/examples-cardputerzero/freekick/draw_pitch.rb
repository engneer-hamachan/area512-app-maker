# The grass, the markings on it, and the goal.
class FreeKickGame
  # The theme's colors, for the panels and the top row, from the compositor.
  # Its select_color marks what is chosen, and its title_color stands out as
  # the Cardputer's emphasis color did. outside_color is the darker ground of
  # the settings panel, as the Cardputer's box color was.
  def load_theme_colors
    @background_color = Theme.background_color
    @text_color = Theme.text_color
    @emphasis_color = Theme.title_color
    @border_color = Theme.border_color
    @selected_color = Theme.select_color
    @box_color = Theme.outside_color
    # What is under the cursor is filled with @selected_color and written in @ink_color, as the
    # compositor's launcher shows its selected row.
    @ink_color = Theme.ink_color
  end

  # Mown stripes across the pitch, 5.5 m wide from the goal line, below the
  # boards of the 8 px column at screen_x; drawn as two columns 4 px wide,
  # so their steps stay small.
  def draw_grass(screen_x)
    @screen_sprite.fill_rect(
      screen_x, @board_bottom_screen_y, 8, @screen_height - @board_bottom_screen_y, DARK_GRASS_COLOR
    )
    half = 0
    while half < 2
      depth_per_metre = @camera_yaw_cosine -
        (screen_x + 2 + half * 4 - VIEW_CENTER_SCREEN_X) / @focal_length * @camera_yaw_sine
      depth_per_metre = 0.25 if depth_per_metre < 0.25
      stripe_z = @goal_line_z + 5.5
      stripe_top_screen_y =
        (@horizon_screen_y + @focal_length * @camera_y * depth_per_metre / (stripe_z - @camera_z)).to_i + 1
      stripe_top_screen_y = @board_bottom_screen_y if stripe_top_screen_y < @board_bottom_screen_y
      while stripe_top_screen_y < @screen_height
        depth = (stripe_z - 5.5 - @camera_z) / depth_per_metre
        stripe_bottom_screen_y =
          depth > 0.3 ? (@horizon_screen_y + @focal_length * @camera_y / depth).to_i + 1 : @screen_height
        stripe_bottom_screen_y = @screen_height if stripe_bottom_screen_y > @screen_height
        if stripe_bottom_screen_y > stripe_top_screen_y
          @screen_sprite.fill_rect(
            screen_x + half * 4, stripe_top_screen_y, 4, stripe_bottom_screen_y - stripe_top_screen_y,
            LIGHT_GRASS_COLOR
          )
        end
        stripe_z -= 11.0
        depth = (stripe_z - @camera_z) / depth_per_metre
        stripe_top_screen_y =
          depth > 0.3 ? (@horizon_screen_y + @focal_length * @camera_y / depth).to_i + 1 : @screen_height
      end
      half += 1
    end
  end

  def draw_markings
    goal_line_z = @goal_line_z
    draw_world_line(-34.0, 0.0, goal_line_z, 34.0, 0.0, goal_line_z, WHITE_COLOR)
    box_half_width = 9.16
    while box_half_width < 21.0
      box_depth = box_half_width < 10.0 ? 5.5 : 16.5
      draw_world_line(
        -box_half_width, 0.0, goal_line_z, -box_half_width, 0.0, goal_line_z - box_depth, WHITE_COLOR
      )
      draw_world_line(
        box_half_width, 0.0, goal_line_z, box_half_width, 0.0, goal_line_z - box_depth, WHITE_COLOR
      )
      draw_world_line(
        -box_half_width, 0.0, goal_line_z - box_depth, box_half_width, 0.0, goal_line_z - box_depth, WHITE_COLOR
      )
      box_half_width += 11.0
    end
    arc_angle = -0.9273
    while arc_angle < 0.9
      next_arc_angle = arc_angle + 0.2318
      draw_world_line(
        9.15 * Math.sin(arc_angle), 0.0, goal_line_z - 11.0 - 9.15 * Math.cos(arc_angle),
        9.15 * Math.sin(next_arc_angle), 0.0, goal_line_z - 11.0 - 9.15 * Math.cos(next_arc_angle),
        WHITE_COLOR
      )
      arc_angle = next_arc_angle
    end
  end

  # How much the net line at net_x is pulled by the ball in it, 0 to 1.
  def measure_net_pull(net_x)
    return 0.0 if @net_bulge_depth <= 0.0
    pull = 1.0 - (net_x - @net_bulge_x).abs / 2.0
    pull > 0.0 ? pull : 0.0
  end

  def draw_net
    goal_line_z = @goal_line_z
    back_z = goal_line_z + 2.0
    top_y = 2.2
    net_x = -GOAL_HALF_WIDTH
    while net_x <= GOAL_HALF_WIDTH + 0.01
      pull = measure_net_pull(net_x)
      if pull > 0.0
        # The ball in the net drags the mesh near it back and toward itself.
        pulled_y = clamp(@net_bulge_y, 0.3, top_y - 0.3)
        pulled_x = net_x + (@net_bulge_x - net_x) * 0.45 * pull
        draw_world_line(net_x, 0.0, back_z, pulled_x, pulled_y, back_z + 0.8 * pull, WHITE_COLOR)
        draw_world_line(pulled_x, pulled_y, back_z + 0.8 * pull, net_x, top_y, back_z, WHITE_COLOR)
      else
        draw_world_line(net_x, 0.0, back_z, net_x, top_y, back_z, WHITE_COLOR)
      end
      draw_world_line(net_x, CROSSBAR_HEIGHT, goal_line_z, net_x, top_y, back_z, WHITE_COLOR)
      net_x += 0.61
    end
    net_y = 0.55
    while net_y < top_y
      draw_world_line(-GOAL_HALF_WIDTH, net_y, back_z, GOAL_HALF_WIDTH, net_y, back_z, WHITE_COLOR)
      net_y += 0.55
    end
    side_x = -GOAL_HALF_WIDTH
    while side_x < 4.0
      draw_world_line(side_x, 0.0, goal_line_z, side_x, 0.0, back_z, WHITE_COLOR)
      draw_world_line(side_x, CROSSBAR_HEIGHT, goal_line_z, side_x, top_y, back_z, WHITE_COLOR)
      side_x += GOAL_HALF_WIDTH * 2.0
    end
  end

  def draw_goal_frame
    post_x = -GOAL_HALF_WIDTH - POST_RADIUS
    while post_x < 4.0
      if project(post_x, 0.0, @goal_line_z)
        bottom_screen_x = @projected_screen_x
        bottom_screen_y = @projected_screen_y
        project(post_x, CROSSBAR_HEIGHT + POST_RADIUS * 2.0, @goal_line_z)
        post_width = (0.12 * @focal_length / @projected_depth).to_i
        post_width = 1 if post_width < 1
        @screen_sprite.fill_rect(
          (bottom_screen_x - post_width * 0.5).to_i, @projected_screen_y.to_i,
          post_width, (bottom_screen_y - @projected_screen_y).to_i + 1, WHITE_COLOR
        )
      end
      post_x += (GOAL_HALF_WIDTH + POST_RADIUS) * 2.0
    end
    return unless project(-GOAL_HALF_WIDTH - POST_RADIUS * 2.0, CROSSBAR_HEIGHT + POST_RADIUS * 2.0, @goal_line_z)
    left_screen_x = @projected_screen_x
    left_screen_y = @projected_screen_y
    project(GOAL_HALF_WIDTH + POST_RADIUS * 2.0, CROSSBAR_HEIGHT + POST_RADIUS * 2.0, @goal_line_z)
    bar_width = (0.12 * @focal_length / @projected_depth).to_i
    bar_width = 1 if bar_width < 1
    row = 0
    while row < bar_width
      @screen_sprite.line(
        left_screen_x.to_i, left_screen_y.to_i + row,
        @projected_screen_x.to_i, @projected_screen_y.to_i + row, WHITE_COLOR
      )
      row += 1
    end
  end
end
