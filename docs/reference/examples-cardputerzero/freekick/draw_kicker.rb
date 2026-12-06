# Drawing the kicker from his joints: red shirt and socks, white shorts,
# black boots and hair.
class FreeKickGame
  # A body-local point (right metres to his right, up metres high, forward
  # metres ahead) into @joint_screen_x and @joint_screen_y.
  def place_kicker_joint(right, up, forward)
    project(
      @kicker_body_x + right * @kicker_facing_z + forward * @kicker_facing_x,
      up,
      @kicker_body_z - right * @kicker_facing_x + forward * @kicker_facing_z
    )
    @joint_screen_x = @projected_screen_x.to_i
    @joint_screen_y = @projected_screen_y.to_i
  end

  def draw_kicker_leg(right, thigh_angle, knee_bend, hip_height, pixels_per_metre)
    place_kicker_joint(right, hip_height, 0.0)
    hip_screen_x = @joint_screen_x
    hip_screen_y = @joint_screen_y
    up = hip_height - 0.45 * Math.cos(thigh_angle)
    forward = 0.45 * Math.sin(thigh_angle)
    place_kicker_joint(right, up, forward)
    knee_screen_x = @joint_screen_x
    knee_screen_y = @joint_screen_y
    up -= 0.45 * Math.cos(thigh_angle - knee_bend)
    forward += 0.45 * Math.sin(thigh_angle - knee_bend)
    place_kicker_joint(right, up, forward)
    draw_limb(hip_screen_x, hip_screen_y, knee_screen_x, knee_screen_y, (0.15 * pixels_per_metre).to_i, SKIN_COLOR)
    draw_limb(knee_screen_x, knee_screen_y, @joint_screen_x, @joint_screen_y, (0.12 * pixels_per_metre).to_i, RED_COLOR)
    ankle_screen_x = @joint_screen_x
    ankle_screen_y = @joint_screen_y
    place_kicker_joint(right, up - 0.03, forward + 0.13)
    draw_limb(
      ankle_screen_x, ankle_screen_y, @joint_screen_x, @joint_screen_y, (0.1 * pixels_per_metre).to_i + 1, BLACK_COLOR
    )
  end

  def draw_kicker
    @kicker_facing_x = Math.sin(@kicker_yaw)
    @kicker_facing_z = Math.cos(@kicker_yaw)
    return unless project(@kicker_body_x, 0.0, @kicker_body_z)
    # Skipped once the camera has risen past his head.
    return if @projected_depth < 1.0 ||
      @horizon_screen_y - @focal_length * (2.0 - @camera_y) / @projected_depth > @screen_height + 5
    pixels_per_metre = @focal_length / @projected_depth
    fill_ellipse(
      @projected_screen_x.to_i, @projected_screen_y.to_i,
      (0.38 * pixels_per_metre).to_i, (0.07 * pixels_per_metre).to_i, BLACK_COLOR
    )
    left_leg_height = Math.cos(@left_thigh_angle) + Math.cos(@left_thigh_angle - @left_knee_bend)
    right_leg_height = Math.cos(@right_thigh_angle) + Math.cos(@right_thigh_angle - @right_knee_bend)
    hip_height = 0.45 * (left_leg_height > right_leg_height ? left_leg_height : right_leg_height) + 0.07
    is_right_leg_nearer =
      measure_depth(@kicker_body_x + 0.11 * @kicker_facing_z, @kicker_body_z - 0.11 * @kicker_facing_x) <
      measure_depth(@kicker_body_x - 0.11 * @kicker_facing_z, @kicker_body_z + 0.11 * @kicker_facing_x)
    # The far leg first, so the near one covers it.
    if is_right_leg_nearer
      draw_kicker_leg(-0.11, @left_thigh_angle, @left_knee_bend, hip_height, pixels_per_metre)
      draw_kicker_leg(0.11, @right_thigh_angle, @right_knee_bend, hip_height, pixels_per_metre)
    else
      draw_kicker_leg(0.11, @right_thigh_angle, @right_knee_bend, hip_height, pixels_per_metre)
      draw_kicker_leg(-0.11, @left_thigh_angle, @left_knee_bend, hip_height, pixels_per_metre)
    end
    shoulder_height = hip_height + 0.52
    lean = -0.05 * @arm_outward
    place_kicker_joint(0.0, hip_height - 0.12, 0.0)
    waist_screen_x = @joint_screen_x
    waist_screen_y = @joint_screen_y
    place_kicker_joint(0.0, shoulder_height, lean)
    shoulder_width = (0.4 * pixels_per_metre).to_i
    shoulder_screen_x = @joint_screen_x
    shoulder_screen_y = @joint_screen_y
    # The arms first: the shirt covers their tops.
    side = -1.0
    while side < 2.0
      outward = side < 0.0 ? 0.55 * @arm_outward : 0.15 * @arm_outward
      swing = side < 0.0 ? @left_arm_swing : @right_arm_swing
      place_kicker_joint(
        side * (0.24 + outward),
        shoulder_height - 0.55 * Math.cos(swing) + outward * 0.6,
        0.55 * Math.sin(swing) - (side > 0.0 ? 0.2 * @arm_outward : 0.0)
      )
      draw_limb(
        shoulder_screen_x + (side * shoulder_width * 0.45).to_i, shoulder_screen_y + 1,
        @joint_screen_x, @joint_screen_y, (0.09 * pixels_per_metre).to_i + 1, SKIN_COLOR
      )
      side += 2.0
    end
    draw_limb(
      waist_screen_x, waist_screen_y, waist_screen_x, waist_screen_y - (0.2 * pixels_per_metre).to_i,
      (0.36 * pixels_per_metre).to_i, WHITE_COLOR
    )
    draw_limb(
      waist_screen_x, waist_screen_y - (0.17 * pixels_per_metre).to_i, shoulder_screen_x, shoulder_screen_y,
      shoulder_width, RED_COLOR
    )
    place_kicker_joint(0.0, shoulder_height + 0.2, lean * 1.5)
    head_radius = (0.11 * pixels_per_metre + 0.6).to_i
    @screen_sprite.fill_rect(
      @joint_screen_x - head_radius / 3, @joint_screen_y,
      head_radius * 2 / 3 + 1, shoulder_screen_y - @joint_screen_y + 1, SKIN_COLOR
    )
    @screen_sprite.fill_circle(@joint_screen_x, @joint_screen_y, head_radius, SKIN_COLOR)
    # Dark hair over the back and top of the head; the nape shows below it.
    if head_radius >= 3
      @screen_sprite.fill_circle(@joint_screen_x, @joint_screen_y - head_radius / 3, head_radius - 1, BLACK_COLOR)
    else
      @screen_sprite.fill_rect(
        @joint_screen_x - head_radius, @joint_screen_y - head_radius, head_radius * 2 + 1, head_radius + 1, BLACK_COLOR
      )
    end
  end
end
