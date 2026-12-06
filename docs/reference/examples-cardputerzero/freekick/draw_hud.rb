# The top row, the wind and distance plate, the settings panel and the
# broadcast caption.
class FreeKickGame
  SETTINGS_PANEL_WIDTH = 76
  SETTINGS_ROW_SCREEN_Y = [14, 40, 58, 70, 82, 94, 106]

  def draw_right_aligned_text(right_screen_x, screen_y, text, color)
    @screen_sprite.text(right_screen_x - text.length * 6, screen_y, text, color)
  end

  def draw_top_row
    @screen_sprite.fill_rect(0, 0, @screen_width, 12, @background_color)
    @screen_sprite.line(0, 12, @screen_width - 1, 12, @border_color)
    @screen_sprite.text(1, 0, LEAGUE_NAMES[league_index_of(@stage)], @text_color)
    @screen_sprite.text(66, 0, @is_practice ? "練習" : "S#{@stage}", @emphasis_color)
    draw_right_aligned_text(
      @screen_width - 2, 0, (@kick_clock_seconds < 0 ? 0 : @kick_clock_seconds.to_i).to_s, @text_color
    )
    return if @is_practice
    draw_right_aligned_text(128, 0, @shown_score.to_s, @selected_color)
    @screen_sprite.text(134, 0, "HI", @emphasis_color)
    draw_right_aligned_text(186, 0, @high_score.to_s, @text_color)
    life_index = 0
    while life_index < 3
      if life_index < 3 - @miss_count
        @screen_sprite.fill_circle(193 + life_index * 8, 5, 3, @text_color)
      else
        @screen_sprite.circle(193 + life_index * 8, 5, 3, @box_color)
      end
      life_index += 1
    end
  end

  # The wind as seen from the ball: up is toward the goal (not the aim, so
  # turning AIM leaves it as it is).
  def draw_wind
    @screen_sprite.fill_rect(0, 13, 96, 12, @background_color)
    wind_angle = @setup[:wind_direction] * RADIANS_PER_DEGREE - @goal_yaw
    wind_speed = @setup[:wind_speed]
    if wind_speed < 0.05
      @screen_sprite.circle(8, 19, 2, @text_color)
    else
      arrow_half_x = (Math.sin(wind_angle) * 6.0).to_i
      arrow_half_y = (Math.cos(wind_angle) * -4.5).to_i
      @screen_sprite.line(8 - arrow_half_x, 19 - arrow_half_y, 8 + arrow_half_x, 19 + arrow_half_y, @selected_color)
      head_angle = 2.6
      while head_angle > -3.0
        @screen_sprite.line(
          8 + arrow_half_x, 19 + arrow_half_y,
          8 + arrow_half_x + (Math.sin(wind_angle + head_angle) * 4.0).to_i,
          19 + arrow_half_y - (Math.cos(wind_angle + head_angle) * 3.0).to_i,
          @selected_color
        )
        head_angle -= 5.2
      end
    end
    @screen_sprite.text(17, 13, "#{format_one_decimal(wind_speed)}m/s", @text_color)
    @screen_sprite.text(58, 13, "#{format_one_decimal(@setup[:distance])}m", @emphasis_color)
  end

  def draw_settings_panel
    left_screen_x = @screen_width - SETTINGS_PANEL_WIDTH + @panel_offset_x
    return if left_screen_x >= @screen_width
    settings = @settings
    panel_height = @screen_height - 13
    @screen_sprite.fill_rect(left_screen_x, 13, SETTINGS_PANEL_WIDTH, panel_height, @box_color)
    @screen_sprite.rect(left_screen_x, 13, SETTINGS_PANEL_WIDTH, panel_height, @border_color)
    values = [
      FOOT_NAMES[settings[:foot]],
      "",
      (settings[:aim] > 0.0 ? "R" : (settings[:aim] < 0.0 ? "L" : "")) + format_one_decimal(settings[:aim].abs),
      format_one_decimal(settings[:lift]),
      settings[:power].to_s,
      settings[:run].to_s,
      BOOT_NAMES[settings[:boot]]
    ]
    row_index = 0
    while row_index < 7
      row_screen_y = SETTINGS_ROW_SCREEN_Y[row_index]
      is_selected = row_index == @selected_row_index
      # The foot and the boot rows have their value on a line of its own.
      row_height = row_index == 0 || row_index == 6 ? 24 : 12
      @screen_sprite.fill_rect(left_screen_x + 1, row_screen_y, SETTINGS_PANEL_WIDTH - 2, row_height, @selected_color) if is_selected
      @screen_sprite.text(
        left_screen_x + 6, row_screen_y, ROW_NAMES[row_index], is_selected ? @ink_color : @text_color
      )
      value_color = is_selected ? @ink_color : @emphasis_color
      if row_index == 0 || row_index == 6
        @screen_sprite.text(left_screen_x + 3, row_screen_y + 12, values[row_index], value_color)
      else
        draw_right_aligned_text(left_screen_x + 73, row_screen_y, values[row_index], value_color)
      end
      row_index += 1
    end
    spot_center_screen_x = left_screen_x + 56
    @screen_sprite.fill_circle(spot_center_screen_x, 48, 9, WHITE_COLOR)
    @screen_sprite.circle(spot_center_screen_x, 48, 9, @selected_row_index == 1 ? @selected_color : @emphasis_color)
    @screen_sprite.circle(spot_center_screen_x, 48, 10, @selected_color) if @is_moving_spot
    @screen_sprite.line(spot_center_screen_x - 8, 48, spot_center_screen_x + 8, 48, STAND_COLOR)
    @screen_sprite.line(spot_center_screen_x, 40, spot_center_screen_x, 56, STAND_COLOR)
    @screen_sprite.fill_rect(
      spot_center_screen_x + settings[:spot_x] * 2 - 1, 47 - settings[:spot_y] * 2, 3, 3,
      @is_moving_spot ? RED_COLOR : BLACK_COLOR
    )
  end

  def draw_bottom_left_plate(text)
    plate_width = measure_text_width(text) + 4
    @screen_sprite.fill_rect(0, @screen_height - 13, plate_width, 13, @background_color)
    @screen_sprite.line(0, @screen_height - 14, plate_width - 1, @screen_height - 14, @border_color)
    @screen_sprite.text(2, @screen_height - 12, text, @text_color)
  end

  def draw_setup_keys
    draw_bottom_left_plate(
      @is_moving_spot ? "hjkl 点  ENTER もどる" :
        (@selected_row_index == 1 ? "jk 行 ENTER 点 SPC キック" : "jk 行 hl 値 SPC キック")
    )
  end

  def draw_caption
    # The next stage banner takes its place at the end of a goal.
    return unless @is_ball_flying &&
      !(@is_result_shown && @result_shown_time > 0.8 && @result == :goal && !@is_practice)
    draw_bottom_left_plate(@caption)
  end
end
