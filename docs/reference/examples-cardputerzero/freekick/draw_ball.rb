# The ball with its shadow on the grass, and the trail of dots behind it.
class FreeKickGame
  # The ball is drawn centred where it touches the ground when it lies on
  # it, so it sits on its shadow; the trail uses the same point.
  def draw_ball
    return unless project(@ball_x, 0.0, @ball_z)
    exact_radius = BALL_RADIUS * @focal_length / @projected_depth
    radius = exact_radius.to_i
    radius = 1 if radius < 1
    fill_ellipse(
      @projected_screen_x.to_i, @projected_screen_y.to_i, radius + 1 + radius / 2, (radius * 0.45).to_i, BLACK_COLOR
    )
    project(@ball_x, @ball_y - BALL_RADIUS, @ball_z)
    ball_screen_x = @projected_screen_x.to_i
    ball_screen_y = @projected_screen_y.to_i
    if radius >= 2
      @screen_sprite.fill_circle(ball_screen_x, ball_screen_y, radius, WHITE_COLOR)
      # Black panels once it is big enough to show them.
      if radius >= 4
        @screen_sprite.fill_circle(ball_screen_x, ball_screen_y, radius / 3, BLACK_COLOR)
        @screen_sprite.pixel(ball_screen_x - radius + 1, ball_screen_y - 1, BLACK_COLOR)
        @screen_sprite.pixel(ball_screen_x + radius - 2, ball_screen_y + 1, BLACK_COLOR)
      end
    elsif exact_radius >= 1.25 || @is_ball_in_goal
      @screen_sprite.fill_rect(ball_screen_x - 1, ball_screen_y - 1, 3, 3, WHITE_COLOR)
    else
      @screen_sprite.fill_rect(ball_screen_x, ball_screen_y - 1, 2, 2, WHITE_COLOR)
    end
  end

  # The trail points between the depth drawn last (@trail_drawn_depth) and
  # this depth.
  def draw_trail_down_to(depth)
    # Not the first metres beside the kicker: the dots start past him.
    trail_start_depth = @is_ball_flying ? measure_depth(@kicker_body_x, @kicker_body_z) + 1.5 : 0.4
    newest_point_index = @trail_points.length - 7
    @trail_points.each_with_index do |trail_point, point_index|
      point_x = trail_point[0]
      point_y = trail_point[1]
      point_z = trail_point[2]
      point_depth = measure_depth(point_x, point_z)
      if point_depth > trail_start_depth && point_depth > depth && point_depth <= @trail_drawn_depth &&
          project(point_x, point_y - BALL_RADIUS, point_z) &&
          @projected_screen_x >= 0 && @projected_screen_y >= 0 && @projected_screen_y < @screen_height
        @screen_sprite.fill_rect(
          @projected_screen_x.to_i, @projected_screen_y.to_i, 2, 2,
          point_index >= newest_point_index ? WHITE_COLOR : YELLOW_COLOR
        )
      end
    end
    @trail_drawn_depth = depth
  end
end
