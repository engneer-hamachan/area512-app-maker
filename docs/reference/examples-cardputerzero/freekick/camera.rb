# The broadcast camera behind the ball: world (x right, y up, z to the goal)
# to the screen. It faces the aim, so turning AIM turns the view.
class FreeKickGame
  def aim_yaw
    @goal_yaw + @settings[:aim] * RADIANS_PER_DEGREE
  end

  def reset_camera
    @camera_yaw = aim_yaw
    @camera_yaw_sine = Math.sin(@camera_yaw)
    @camera_yaw_cosine = Math.cos(@camera_yaw)
    @camera_x = @ball_start_x - CAMERA_DISTANCE_BEHIND_BALL * @camera_yaw_sine
    @camera_z = -CAMERA_DISTANCE_BEHIND_BALL * @camera_yaw_cosine
    @camera_y = CAMERA_HEIGHT
    @horizon_screen_y = HORIZON_SCREEN_Y
    @focal_length = FOCAL_LENGTH
    @zoom_start_focal_length = @zoom_start_goal_middle_screen_y = nil
  end

  # The depth along the view and the screen place of a world point, in
  # @projected_depth, @projected_screen_x and @projected_screen_y. False when
  # the point is behind the camera.
  def project(world_x, world_y, world_z)
    offset_x = world_x - @camera_x
    offset_z = world_z - @camera_z
    depth = offset_x * @camera_yaw_sine + offset_z * @camera_yaw_cosine
    return false if depth < 0.3
    @projected_depth = depth
    @projected_screen_x =
      VIEW_CENTER_SCREEN_X + @focal_length * (offset_x * @camera_yaw_cosine - offset_z * @camera_yaw_sine) / depth
    @projected_screen_y = @horizon_screen_y - @focal_length * (world_y - @camera_y) / depth
    true
  end

  def measure_depth(world_x, world_z)
    (world_x - @camera_x) * @camera_yaw_sine + (world_z - @camera_z) * @camera_yaw_cosine
  end

  # A world line, cut where it passes behind the camera.
  def draw_world_line(start_x, start_y, start_z, end_x, end_y, end_z, color)
    start_depth = measure_depth(start_x, start_z) - 0.4
    end_depth = measure_depth(end_x, end_z) - 0.4
    return if start_depth < 0.0 && end_depth < 0.0
    if start_depth < 0.0 || end_depth < 0.0
      cut = start_depth / (start_depth - end_depth)
      if start_depth < 0.0
        start_x += (end_x - start_x) * cut
        start_y += (end_y - start_y) * cut
        start_z += (end_z - start_z) * cut
      else
        end_x = start_x + (end_x - start_x) * cut
        end_y = start_y + (end_y - start_y) * cut
        end_z = start_z + (end_z - start_z) * cut
      end
    end
    project(start_x, start_y, start_z)
    start_screen_x = @projected_screen_x.to_i
    start_screen_y = @projected_screen_y.to_i
    project(end_x, end_y, end_z)
    @screen_sprite.line(start_screen_x, start_screen_y, @projected_screen_x.to_i, @projected_screen_y.to_i, color)
  end

  # The camera never moves: from the setup through the run-up it stays
  # still, and after the strike it only zooms in on the goal (2.3 times),
  # easing the goal's middle to ZOOMED_GOAL_MIDDLE_SCREEN_Y, so the kicker
  # leaves through the bottom of the picture. It stops still at the result.
  def zoom_camera_to_goal
    return if @result
    @zoom_start_focal_length ||= @focal_length
    goal_depth = measure_depth(0.0, @goal_line_z)
    @zoom_start_goal_middle_screen_y ||=
      @horizon_screen_y + @zoom_start_focal_length * (@camera_y - 1.22) / goal_depth
    zoom = clamp((@flight_time - 0.05) / 0.9, 0.0, 1.0)
    zoom = zoom * zoom * (3.0 - 2.0 * zoom)
    @focal_length = @zoom_start_focal_length * (1.0 + 1.3 * zoom)
    @horizon_screen_y = @zoom_start_goal_middle_screen_y +
      zoom * (ZOOMED_GOAL_MIDDLE_SCREEN_Y - @zoom_start_goal_middle_screen_y) -
      @focal_length * (@camera_y - 1.22) / goal_depth
  end
end
