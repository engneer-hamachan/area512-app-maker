# The title: FREEKICK, the high score and PLAY / 練習 (with its league) /
# QUIT, in front of the stadium of the chosen league; and GAME OVER after
# the third miss.
class FreeKickGame
  TITLE_MENU_BOX_WIDTH = 128
  TITLE_MENU_BOX_HEIGHT = 48
  GAME_OVER_BOX_WIDTH = 180
  GAME_OVER_BOX_HEIGHT = 82

  def show_title(menu_index, practice_league_index)
    @menu_index = menu_index
    @practice_league_index = practice_league_index
    prepare_title_scene
    @screen = :title
  end

  def show_game_over
    @game_over_score = @score
    @is_game_over_record_beaten = @is_record_beaten
    @game_over_stage = @stage
    @menu_index = 0
    @practice_league_index = 0
    prepare_title_scene
    @shown_stage = @game_over_stage
    @screen = :game_over
  end

  # A new game behind the title, with the ball on its spot; the kicker would
  # stand in front of the goal, so he is not drawn.
  def prepare_title_scene
    start_game(RNG.random_int)
    @is_ball_flying = false
    reset_camera
    plan_run_up
    pose_kicker(nil)
    @is_kicker_hidden = true
    show_stadium_of_menu
  end

  def show_stadium_of_menu
    @shown_stage = @menu_index == 1 ? FIRST_STAGE_OF_LEAGUES[@practice_league_index] : 1
  end

  def press_key_on_game_over(key)
    return unless key == " " || key == "e" || key == "q"
    @shown_stage = 1
    @screen = :title
  end

  def press_key_on_title(key)
    @menu_index = (@menu_index + (key == "k" ? 2 : 1)) % 3 if key == "j" || key == "k"
    @practice_league_index = (@practice_league_index + (key == "h" ? 3 : 1)) % 4 if key == "h" || key == "l"
    key = " " if key == "e"
    @is_quitting = true if key == "q" || (key == " " && @menu_index == 2)
    if key == " " && @menu_index < 2
      if @menu_index == 1
        start_practice(@practice_league_index, RNG.random_int)
      else
        start_game(RNG.random_int)
      end
      prepare_setup_screen
      return
    end
    show_stadium_of_menu
  end

  def draw_game_over
    # On a plain dark screen, so no part of the stadium or the kicker shows
    # around the box.
    @screen_sprite.fill(@background_color)
    box_left_screen_x = (@screen_width - GAME_OVER_BOX_WIDTH) / 2
    box_top_screen_y = (@screen_height - GAME_OVER_BOX_HEIGHT) / 2
    @screen_sprite.fill_rect(
      box_left_screen_x, box_top_screen_y, GAME_OVER_BOX_WIDTH, GAME_OVER_BOX_HEIGHT, @background_color
    )
    @screen_sprite.rect(box_left_screen_x, box_top_screen_y, GAME_OVER_BOX_WIDTH, GAME_OVER_BOX_HEIGHT, @border_color)
    draw_big_text("GAME OVER", box_top_screen_y + 6, 3, @selected_color)
    @screen_sprite.text(box_left_screen_x + 54, box_top_screen_y + 34, "SCORE #{@game_over_score}", @text_color)
    @screen_sprite.text(box_left_screen_x + 54, box_top_screen_y + 48, "HI #{@high_score}", @emphasis_color)
    if @is_game_over_record_beaten
      @screen_sprite.text(box_left_screen_x + 57, box_top_screen_y + 63, "NEW RECORD!", @selected_color)
    end
    draw_label("SPACE タイトルへ", @screen_height - 13, @text_color, nil)
  end

  def draw_title
    draw_scene
    draw_big_text("FREEKICK", 16, 3, @selected_color)
    high_score_text = "HI #{@high_score}"
    @screen_sprite.text(@screen_width - 3 - high_score_text.length * 6, 1, high_score_text, @text_color)
    menu_left_screen_x = (@screen_width - TITLE_MENU_BOX_WIDTH) / 2
    # 15 below the middle, as at y 58 on the Cardputer's 135 rows.
    menu_top_screen_y = (@screen_height - TITLE_MENU_BOX_HEIGHT) / 2 + 15
    @screen_sprite.fill_rect(
      menu_left_screen_x, menu_top_screen_y, TITLE_MENU_BOX_WIDTH, TITLE_MENU_BOX_HEIGHT, @background_color
    )
    @screen_sprite.rect(menu_left_screen_x, menu_top_screen_y, TITLE_MENU_BOX_WIDTH, TITLE_MENU_BOX_HEIGHT, @border_color)
    menu_texts = ["PLAY", "練習 <#{LEAGUE_NAMES[@practice_league_index]}>", "QUIT"]
    menu_texts.each_with_index do |menu_text, menu_index|
      item_screen_y = menu_top_screen_y + 3 + menu_index * 15
      is_selected = menu_index == @menu_index
      if is_selected
        @screen_sprite.fill_rect(menu_left_screen_x + 2, item_screen_y - 1, TITLE_MENU_BOX_WIDTH - 4, 14, @selected_color)
        @screen_sprite.text(menu_left_screen_x + 6, item_screen_y, ">", @ink_color)
      end
      @screen_sprite.text(menu_left_screen_x + 14, item_screen_y, menu_text, is_selected ? @ink_color : @text_color)
    end
    draw_label("j/k えらぶ  h/l リーグ  SPACE 決定", @screen_height - 13, @text_color, nil)
  end
end
