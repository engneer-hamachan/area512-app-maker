# Sky, stands, crowd, floodlights, flags and the boards behind the goal.
# The stands are a slope from 7 m behind the goal line, 1 to 3 tiers high.
class FreeKickGame
  # Screen columns 8 px wide: stand top, tier gaps, boards and grass.
  def draw_stands
    tier_count = @stadium[:tier_count]
    # Stands 4, 6 and 8 m high: from the raised camera their roof, lamps and
    # flags stay below the top row, and the sky above space stands shows
    # stars.
    @stand_height = @stadium[:has_stars] ? 8.0 : 2.0 + 2.0 * tier_count
    @stand_depth = 2.0 + 5.0 * tier_count
    @stand_front_z = @goal_line_z + 7.0
    @stand_top_screen_y = @screen_height
    column_index = 0
    while column_index < @screen_width / 8
      screen_x = column_index * 8
      depth_per_metre = @camera_yaw_cosine - (screen_x + 4 - VIEW_CENTER_SCREEN_X) / @focal_length * @camera_yaw_sine
      depth_per_metre = 0.25 if depth_per_metre < 0.25
      roof_screen_y = (@horizon_screen_y - @focal_length * (@stand_height - @camera_y) * depth_per_metre /
        (@stand_front_z + @stand_depth - @camera_z)).to_i
      board_depth = (@goal_line_z + 5.0 - @camera_z) / depth_per_metre
      board_top_screen_y = (@horizon_screen_y - @focal_length * (0.9 - @camera_y) / board_depth).to_i
      @board_bottom_screen_y = (@horizon_screen_y + @focal_length * @camera_y / board_depth).to_i + 1
      @stand_top_screen_y = roof_screen_y if roof_screen_y < @stand_top_screen_y
      @screen_sprite.fill_rect(screen_x, roof_screen_y, 8, board_top_screen_y - roof_screen_y, STAND_COLOR)
      @screen_sprite.fill_rect(screen_x, roof_screen_y, 8, 1, BLACK_COLOR)
      tier_index = 1
      while tier_index < tier_count
        tier_fraction = tier_index.to_f / tier_count
        @screen_sprite.fill_rect(
          screen_x,
          (@horizon_screen_y - @focal_length * (@stand_height * tier_fraction - @camera_y) * depth_per_metre /
            (@stand_front_z + @stand_depth * tier_fraction - @camera_z)).to_i,
          8, 1, BLACK_COLOR
        )
        tier_index += 1
      end
      # Advertising boards, four columns to a board, with a band of letters.
      board_color = BOARD_COLORS[(column_index >> 2) & 3]
      board_height = @board_bottom_screen_y - board_top_screen_y
      @screen_sprite.fill_rect(screen_x, board_top_screen_y, 8, board_height, board_color)
      column_in_board = column_index & 3
      if board_height > 3
        @screen_sprite.fill_rect(
          screen_x + (column_in_board == 0 ? 2 : 0), board_top_screen_y + board_height / 3,
          column_in_board == 3 ? 5 : (column_in_board == 0 ? 6 : 8), board_height / 3 + 1,
          board_color == WHITE_COLOR ? BLUE_COLOR : WHITE_COLOR
        )
      end
      draw_grass(screen_x)
      column_index += 1
    end
  end

  # Head head_index of the crowd, at a fixed seat; false when out of view.
  def project_crowd_head(head_index)
    seat_hash = (head_index * 1103515245 + 12345) & 0x7fffffff
    row_hash = (seat_hash * 1103515245 + 12345) & 0x7fffffff
    row_count = @stadium[:tier_count] * 4
    row_fraction = (((row_hash >> 9) % row_count) + 0.6) / row_count
    @head_color = CROWD_COLORS[(row_hash >> 16) & 7]
    project(
      -42.0 + 84.0 * ((seat_hash >> 9) & 0xffff) / 65536.0,
      @stand_height * row_fraction + 0.4,
      @stand_front_z + @stand_depth * row_fraction
    )
  end

  # In a celebration the heads jump, and camera flashes go off.
  def draw_crowd
    crowd_count = @stadium[:crowd_count]
    head_index = 0
    while head_index < crowd_count
      if project_crowd_head(head_index)
        # A head is a dot from afar, a small block in a close-up.
        head_size = (0.25 * @focal_length / @projected_depth).to_i
        jump_height = @is_celebrating ?
          (head_size < 1 ? 1 : head_size) * (2 - ((head_index * 5 + @frame_count) % 6 - 2.5).abs.to_i) : 0
        head_screen_y = @projected_screen_y.to_i - jump_height
        if head_size < 2
          @screen_sprite.pixel(@projected_screen_x.to_i, head_screen_y, @head_color)
        else
          @screen_sprite.fill_rect(@projected_screen_x.to_i, head_screen_y, head_size, head_size, @head_color)
        end
      end
      head_index += 1
    end
    return unless @is_celebrating
    flash_index = 0
    while flash_index < 5
      if project_crowd_head((@frame_count * 7919 + flash_index * 104729) % crowd_count)
        @screen_sprite.fill_rect(@projected_screen_x.to_i - 1, @projected_screen_y.to_i - 1, 3, 1, WHITE_COLOR)
        @screen_sprite.fill_rect(@projected_screen_x.to_i, @projected_screen_y.to_i - 2, 1, 3, WHITE_COLOR)
      end
      flash_index += 1
    end
  end

  # Floodlight banks on poles on the stand roof from プロリーグ, flags
  # between them from 世界リーグ.
  def draw_lights_and_flags
    roof_z = @stand_front_z + @stand_depth
    if @stadium[:has_floodlights]
      light_x = -14.0
      while light_x < 15.0
        if project(light_x, @stand_height + 2.5, roof_z)
          draw_world_line(light_x, @stand_height, roof_z, light_x, @stand_height + 2.5, roof_z, STAND_COLOR)
          project(light_x, @stand_height + 2.5, roof_z)
          bank_width = (1.6 * @focal_length / @projected_depth).to_i + 3
          @screen_sprite.fill_rect(
            @projected_screen_x.to_i - bank_width / 2 - 1, @projected_screen_y.to_i - 3, bank_width + 2, 5, BLACK_COLOR
          )
          @screen_sprite.fill_rect(
            @projected_screen_x.to_i - bank_width / 2, @projected_screen_y.to_i - 2, bank_width, 3, WHITE_COLOR
          )
        end
        light_x += light_x > -6.0 && light_x < 0.0 ? 10.0 : 9.0
      end
    end
    return unless @stadium[:has_flags]
    flag_x = -36.0
    while flag_x < 37.0
      if project(flag_x, @stand_height + 2.6, roof_z)
        draw_world_line(flag_x, @stand_height, roof_z, flag_x, @stand_height + 2.6, roof_z, WHITE_COLOR)
        project(flag_x, @stand_height + 2.6, roof_z)
        @screen_sprite.fill_rect(
          @projected_screen_x.to_i + 1, @projected_screen_y.to_i,
          (1.6 * @focal_length / @projected_depth).to_i + 2, (@focal_length / @projected_depth).to_i + 2,
          BOARD_COLORS[((flag_x + 36.0) / 9.0).to_i & 3]
        )
      end
      flag_x += 9.0
    end
  end

  # Stars and a ringed planet, far away: they move only when the view turns.
  def project_sky_point(azimuth, elevation)
    relative_azimuth = azimuth - @camera_yaw
    return false if relative_azimuth.abs > 1.0
    @projected_screen_x = VIEW_CENTER_SCREEN_X + @focal_length * Math.tan(relative_azimuth)
    @projected_screen_y = @horizon_screen_y - @focal_length * Math.tan(elevation) / Math.cos(relative_azimuth)
    @projected_screen_x >= 0 && @projected_screen_x < @screen_width &&
      @projected_screen_y < @stand_top_screen_y - 1 && @projected_screen_y > 13
  end

  def draw_space
    star_index = 0
    while star_index < 60
      star_hash = (star_index * 2654435 + 4321) & 0xffffff
      if project_sky_point(@goal_yaw - 0.9 + (star_hash & 0xfff) / 2275.0, 0.045 + (star_hash >> 12) / 60000.0)
        @screen_sprite.pixel(
          @projected_screen_x.to_i, @projected_screen_y.to_i, star_index % 4 == 0 ? YELLOW_COLOR : WHITE_COLOR
        )
      end
      star_index += 1
    end
    return unless project_sky_point(@goal_yaw + 0.42, 0.075)
    planet_screen_x = @projected_screen_x.to_i
    planet_screen_y = @projected_screen_y.to_i
    @screen_sprite.fill_circle(planet_screen_x, planet_screen_y, 5, RED_COLOR)
    @screen_sprite.fill_circle(planet_screen_x + 1, planet_screen_y - 1, 3, YELLOW_COLOR)
    @screen_sprite.fill_circle(planet_screen_x + 2, planet_screen_y - 2, 1, WHITE_COLOR)
    @screen_sprite.line(planet_screen_x - 11, planet_screen_y + 2, planet_screen_x + 11, planet_screen_y - 2, STAND_COLOR)
    @screen_sprite.line(planet_screen_x - 11, planet_screen_y + 3, planet_screen_x + 11, planet_screen_y - 1, WHITE_COLOR)
  end
end
