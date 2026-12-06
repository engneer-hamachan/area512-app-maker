# The wall facing the kicker, and the keeper. Sizes are metres times the
# pixels per metre at their depth.
class FreeKickGame
  def fill_ellipse(center_screen_x, center_screen_y, radius_x, radius_y, color)
    radius_y = 1 if radius_y < 1
    row_offset = -radius_y
    while row_offset <= radius_y
      width_fraction = 1.0 - (row_offset * row_offset) / ((radius_y + 0.5) * (radius_y + 0.5))
      half_width = (radius_x * Math.sqrt(width_fraction)).to_i
      @screen_sprite.fill_rect(
        center_screen_x - half_width, center_screen_y + row_offset, half_width * 2 + 1, 1, color
      )
      row_offset += 1
    end
  end

  # A limb thickness pixels thick, with a round end.
  def draw_limb(start_screen_x, start_screen_y, end_screen_x, end_screen_y, thickness, color)
    half_thickness = thickness / 2
    is_steep = (end_screen_x - start_screen_x).abs < (end_screen_y - start_screen_y).abs
    stroke = 0
    while stroke < thickness || stroke == 0
      if is_steep
        @screen_sprite.line(
          start_screen_x - half_thickness + stroke, start_screen_y,
          end_screen_x - half_thickness + stroke, end_screen_y, color
        )
      else
        @screen_sprite.line(
          start_screen_x, start_screen_y - half_thickness + stroke,
          end_screen_x, end_screen_y - half_thickness + stroke, color
        )
      end
      stroke += 1
    end
    @screen_sprite.fill_circle(end_screen_x, end_screen_y, half_thickness, color) if thickness >= 4
  end

  # The wall men face the kicker, a dark seam between their shirts.
  def draw_wall
    jump_height = @wall_jump_height
    wall_distance = @setup[:wall_distance]
    offset_across = @wall_offset_across - (@wall_player_count - 1) * 0.5 * WALL_PLAYER_WIDTH
    player_index = 0
    while player_index < @wall_player_count
      if project(
        @ball_start_x + @wall_line_direction_x * wall_distance + @wall_line_direction_z * offset_across,
        0.0,
        @wall_line_direction_z * wall_distance - @wall_line_direction_x * offset_across
      ) && @projected_depth > 2.5
        pixels_per_metre = @focal_length / @projected_depth
        center_screen_x = @projected_screen_x
        fill_ellipse(
          center_screen_x.to_i, @projected_screen_y.to_i,
          (0.3 * pixels_per_metre).to_i, (0.06 * pixels_per_metre).to_i, BLACK_COLOR
        )
        feet_screen_y = @projected_screen_y - jump_height * pixels_per_metre
        left_screen_x = (center_screen_x - 0.21 * pixels_per_metre + 0.5).to_i
        body_width = (center_screen_x + 0.21 * pixels_per_metre + 0.5).to_i - left_screen_x
        body_width = 2 if body_width < 2
        shoulder_screen_y = (feet_screen_y - 1.45 * pixels_per_metre).to_i
        @screen_sprite.fill_rect(
          left_screen_x - 1, shoulder_screen_y, 1, (0.75 * pixels_per_metre).to_i + 1, BLACK_COLOR
        )
        @screen_sprite.fill_rect(
          left_screen_x, shoulder_screen_y, body_width, (0.53 * pixels_per_metre).to_i + 1, BLUE_COLOR
        )
        @screen_sprite.fill_rect(
          left_screen_x, (feet_screen_y - 0.93 * pixels_per_metre).to_i,
          body_width, (0.2 * pixels_per_metre).to_i + 1, WHITE_COLOR
        )
        leg_width = (0.09 * pixels_per_metre).to_i + 1
        leg_height = (0.74 * pixels_per_metre).to_i
        @screen_sprite.fill_rect(
          (center_screen_x - 0.12 * pixels_per_metre).to_i, (feet_screen_y - 0.74 * pixels_per_metre).to_i,
          leg_width, leg_height, SKIN_COLOR
        )
        @screen_sprite.fill_rect(
          (center_screen_x + 0.03 * pixels_per_metre).to_i, (feet_screen_y - 0.74 * pixels_per_metre).to_i,
          leg_width, leg_height, SKIN_COLOR
        )
        @screen_sprite.fill_rect(
          (center_screen_x - 0.12 * pixels_per_metre).to_i, (feet_screen_y - 0.3 * pixels_per_metre).to_i,
          (0.25 * pixels_per_metre).to_i + 1, (0.22 * pixels_per_metre).to_i + 1, BLUE_COLOR
        )
        @screen_sprite.fill_rect(
          (center_screen_x - 0.12 * pixels_per_metre).to_i, (feet_screen_y - 0.08 * pixels_per_metre).to_i,
          (0.25 * pixels_per_metre).to_i + 1, (0.08 * pixels_per_metre).to_i + 1, BLACK_COLOR
        )
        # Close up: the arms down in front, the hands over the groin.
        if pixels_per_metre > 14.0
          draw_limb(
            left_screen_x, shoulder_screen_y + 1,
            center_screen_x.to_i - 1, (feet_screen_y - 0.95 * pixels_per_metre).to_i,
            (0.08 * pixels_per_metre).to_i, SKIN_COLOR
          )
          draw_limb(
            left_screen_x + body_width - 1, shoulder_screen_y + 1,
            center_screen_x.to_i + 1, (feet_screen_y - 0.95 * pixels_per_metre).to_i,
            (0.08 * pixels_per_metre).to_i, SKIN_COLOR
          )
        end
        head_radius = (0.11 * pixels_per_metre).to_i
        if head_radius < 2
          @screen_sprite.fill_rect(center_screen_x.to_i - 1, shoulder_screen_y - 4, 3, 4, SKIN_COLOR)
          @screen_sprite.fill_rect(center_screen_x.to_i - 1, shoulder_screen_y - 4, 3, 1, BLACK_COLOR)
        else
          @screen_sprite.fill_circle(center_screen_x.to_i, shoulder_screen_y - head_radius, head_radius, SKIN_COLOR)
          @screen_sprite.fill_rect(
            center_screen_x.to_i - head_radius + 1, shoulder_screen_y - head_radius * 2,
            head_radius * 2 - 1, head_radius / 2 + 1, BLACK_COLOR
          )
        end
      end
      offset_across += WALL_PLAYER_WIDTH
      player_index += 1
    end
  end

  # A point of the keeper, along metres along his body from the feet and
  # across metres across it, into @joint_screen_x and @joint_screen_y. His
  # body lies in one plane, so it is placed on the screen directly.
  def place_keeper_joint(along, across)
    @joint_screen_x = (@projected_screen_x + along * @keeper_body_screen_direction_x -
      across * @keeper_body_screen_direction_y).to_i
    @joint_screen_y = (@projected_screen_y + along * @keeper_body_screen_direction_y +
      across * @keeper_body_screen_direction_x).to_i
  end

  # He faces the kick: legs apart, arms out in the ready stance; in a dive
  # his body leans along the line from his feet to his hands, arms beyond
  # his head.
  def draw_keeper
    keeper_z = @goal_line_z - KEEPER_DISTANCE_FROM_GOAL_LINE
    return unless project(@keeper_hand_x, @keeper_hand_y, keeper_z)
    hand_screen_x = @projected_screen_x
    hand_screen_y = @projected_screen_y
    project(@keeper_foot_x, @keeper_jump_height, keeper_z)
    body_length = Math.sqrt((@keeper_hand_x - @keeper_foot_x) ** 2 + (@keeper_hand_y - @keeper_jump_height) ** 2) +
      0.001
    @keeper_body_screen_direction_x = (hand_screen_x - @projected_screen_x) / body_length
    @keeper_body_screen_direction_y = (hand_screen_y - @projected_screen_y) / body_length
    pixels_per_metre = @focal_length / @projected_depth
    fill_ellipse(
      @projected_screen_x.to_i, (@projected_screen_y + @keeper_jump_height * pixels_per_metre).to_i,
      (0.4 * pixels_per_metre).to_i + 1, (0.06 * pixels_per_metre).to_i, BLACK_COLOR
    )
    stretch = @keeper_dive_time < 0.0 ? 0.0 : clamp(@keeper_dive_time / 0.35, 0.0, 1.0)
    place_keeper_joint(0.92, 0.0)
    hip_screen_x = @joint_screen_x
    hip_screen_y = @joint_screen_y
    leg_thickness = (0.14 * pixels_per_metre).to_i + 1
    place_keeper_joint(0.0, -0.17)
    draw_limb(hip_screen_x - 1, hip_screen_y, @joint_screen_x, @joint_screen_y, leg_thickness, BLACK_COLOR)
    place_keeper_joint(0.0, 0.17)
    draw_limb(hip_screen_x, hip_screen_y, @joint_screen_x, @joint_screen_y, leg_thickness, BLACK_COLOR)
    place_keeper_joint(1.42, 0.0)
    draw_limb(
      hip_screen_x, hip_screen_y, @joint_screen_x, @joint_screen_y, (0.3 * pixels_per_metre).to_i + 1, YELLOW_COLOR
    )
    place_keeper_joint(1.64, 0.0)
    head_radius = (0.12 * pixels_per_metre).to_i
    @screen_sprite.fill_circle(@joint_screen_x, @joint_screen_y, head_radius < 1 ? 1 : head_radius, SKIN_COLOR)
    glove_half_size = (0.06 * pixels_per_metre).to_i
    side = -1.0
    while side < 2.0
      place_keeper_joint(1.38, side * 0.15)
      shoulder_screen_x = @joint_screen_x
      shoulder_screen_y = @joint_screen_y
      place_keeper_joint(1.2 + 0.75 * stretch, side * (0.5 - 0.38 * stretch))
      draw_limb(
        shoulder_screen_x, shoulder_screen_y, @joint_screen_x, @joint_screen_y,
        (0.08 * pixels_per_metre).to_i + 1, YELLOW_COLOR
      )
      @screen_sprite.fill_rect(
        @joint_screen_x - glove_half_size - (side < 0.0 ? 1 : 0), @joint_screen_y - glove_half_size - 1,
        glove_half_size * 2 + 2, glove_half_size * 2 + 2, WHITE_COLOR
      )
      side += 2.0
    end
  end
end
