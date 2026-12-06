# Big words drawn from 7-row dot letters, the whole scene in depth order,
# and the labels on dark plates.
class FreeKickGame
  # Each letter is 16 hex digits: its width, then 7 rows of bits. g, - and r
  # stand for ゴ, ー and ル.
  GLYPH_KEYS = "ABCDEFGHIKLMOPRSTVW! g-r"
  GLYPH_BITS = "050e11111f111111051e11111e11111e050e11101010110e051e11111111111e051f10101e10101f" \
               "051f10101e101010050e11101711110f051111111f11111103070202020202070511121418141211" \
               "051010101010101f05111b1515111111050e11111111110e051e11111e101010051e11111e141211" \
               "050f10100e01011e051f0404040404040511111111110a04051111111515150a0101010101010001" \
               "03000000000000000805f808080808f8070000007f0000000724242424254644"

  # The offsets in GLYPH_BITS of each letter of a text.
  def find_glyph_offsets(text)
    glyph_offsets = []
    i = 0
    while i < text.length
      glyph_key = text[i..i]
      if text.getbyte(i) >= 0x80
        wide_character = text[i..(i + 2)]
        glyph_key = wide_character == "ゴ" ? "g" : (wide_character == "ー" ? "-" : "r")
        i += 2
      end
      glyph_offsets.push((GLYPH_KEYS.index(glyph_key) || 20) * 16)
      i += 1
    end
    glyph_offsets
  end

  # Centred on the screen on a dark plate, with a dark shadow one dot down
  # and right.
  def draw_big_text(text, top_screen_y, dot_size, color)
    glyph_offsets = find_glyph_offsets(text)
    text_width = -dot_size
    glyph_offsets.each do |glyph_offset|
      text_width += (GLYPH_BITS[glyph_offset..(glyph_offset + 1)].to_i(16) + 1) * dot_size
    end
    left_screen_x = @screen_width / 2 - text_width / 2
    # On a dark plate of its own, so nothing behind shows between the strokes.
    @screen_sprite.fill_rect(left_screen_x - 4, top_screen_y - 3, text_width + 9, 7 * dot_size + 7, @background_color)
    @screen_sprite.fill_rect(left_screen_x - 4, top_screen_y + 7 * dot_size + 4, text_width + 9, 1, @border_color)
    shadow_offset = 1
    while shadow_offset >= 0
      glyph_screen_x = left_screen_x + shadow_offset
      glyph_offsets.each do |glyph_offset|
        glyph_width = GLYPH_BITS[glyph_offset..(glyph_offset + 1)].to_i(16)
        row = 0
        while row < 7
          row_bits = GLYPH_BITS[(glyph_offset + 2 + row * 2)..(glyph_offset + 3 + row * 2)].to_i(16)
          column = 0
          while column < glyph_width
            if (row_bits >> (glyph_width - 1 - column)) & 1 == 1
              @screen_sprite.fill_rect(
                glyph_screen_x + column * dot_size, top_screen_y + shadow_offset + row * dot_size,
                dot_size, dot_size, shadow_offset == 1 ? @background_color : color
              )
            end
            column += 1
          end
          row += 1
        end
        glyph_screen_x += (glyph_width + 1) * dot_size
      end
      shadow_offset -= 1
    end
  end

  # Centred on the screen, or ending at right_screen_x.
  def draw_label(text, screen_y, color, right_screen_x)
    plate_width = measure_text_width(text) + 12
    left_screen_x = right_screen_x ? right_screen_x - plate_width : @screen_width / 2 - plate_width / 2
    @screen_sprite.fill_rect(left_screen_x, screen_y - 2, plate_width, 15, @background_color)
    @screen_sprite.rect(left_screen_x, screen_y - 2, plate_width, 15, @border_color)
    @screen_sprite.text(left_screen_x + 6, screen_y, text, color)
  end

  def draw_scene
    if @stadium_stage != @shown_stage
      @stadium = stadium_of(@shown_stage)
      @stadium_stage = @shown_stage
      @sky_color = SKY_COLORS[league_index_of(@shown_stage)]
    end
    @screen_sprite.fill(@sky_color)
    draw_stands
    draw_space if @stadium[:has_stars]
    draw_crowd
    # The lamps after the crowd, so a full stand never hides them.
    draw_lights_and_flags
    draw_markings
    @trail_drawn_depth = 999.0
    # Far to near: net, frame, keeper, wall, kicker; the ball and its trail
    # wherever their depth places them. Once struck, the ball has left his
    # foot and rises past his side, so it is drawn after him.
    ball_depth = measure_depth(@ball_x, @ball_z)
    layer_depths = [
      measure_depth(0.0, @goal_line_z + 2.0),
      measure_depth(0.0, @goal_line_z),
      measure_depth(@keeper_x, @goal_line_z - KEEPER_DISTANCE_FROM_GOAL_LINE),
      measure_depth(@setup[:wall_x], @wall_z),
      @is_ball_flying ? 999.0 : measure_depth(@kicker_body_x, @kicker_body_z)
    ]
    layer_index = 0
    while layer_index < 5
      layer_depth = layer_depths[layer_index]
      draw_trail_down_to(layer_depth)
      if ball_depth > layer_depth
        draw_ball
        ball_depth = -9.0
      end
      case layer_index
      when 0 then draw_net
      when 1 then draw_goal_frame
      when 2 then draw_keeper
      when 3 then draw_wall
      else draw_kicker unless @is_kicker_hidden
      end
      layer_index += 1
    end
    draw_trail_down_to(-1.0)
    draw_ball if ball_depth > -9.0
  end
end
