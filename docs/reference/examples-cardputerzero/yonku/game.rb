# The menu, the course list, the garage, the race and its result.
class YonkuGame
  SLOT_COUNT = 16
  MOTOR_SLOT_INDEX = 2
  GEAR_SLOT_INDEX = 3
  # Slots whose parts sit under the body: the body is drawn see-through while one is chosen.
  INSIDE_SLOT_INDICES = [0, 2, 3, 12, 13, 14, 15]

  # The saved data: the part index of each slot of the car built in the garage, "index,index,...",
  # and the index of the course raced last. A course's best is its time in ms, then the part indices
  # of the car that set it.
  CAR_DATA_NAME = "car"
  SELECTED_COURSE_DATA_NAME = "course"
  BEST_DATA_NAME_PREFIX = "best_"

  TITLE_BAR_HEIGHT = 17
  LINE_HEIGHT = 16
  LIST_TOP = 19
  LIST_LEFT = 165
  # The footer is the last two lines of the screen.
  FOOTER_TOP = SCREEN_HEIGHT - 34
  LIST_ROW_COUNT = (FOOTER_TOP - LIST_TOP) / LINE_HEIGHT
  COURSE_ROW_TOP = 24
  COURSE_ROW_HEIGHT = 23
  COURSE_ROW_COUNT = (FOOTER_TOP - COURSE_ROW_TOP + 3) / COURSE_ROW_HEIGHT
  MACHINE_CENTER_SCREEN_X = 80
  TOP_VIEW_CENTER_SCREEN_Y = 57
  SIDE_VIEW_GROUND_SCREEN_Y = 132
  MACHINE_PIXELS_PER_MILLIMETER = 0.69
  # "MINI 4WD" in the 16 pixel font drawn twice as large, as 4/3 of the Cardputer's 24 pixel title.
  TITLE_LOGO_WIDTH = 144
  TITLE_LOGO_HEIGHT = 33
  TITLE_LOGO_LEFT = 8
  TITLE_LOGO_TOP = 3
  TITLE_LOGO_TEXT_SCALE = 2
  LOAD_BEST_TEXT = "LOAD BEST"
  # What the keys do, where a screen says so: the course list, the result, and the title notes of the
  # garage, by spec page and by part view.
  COURSE_START_GUIDE = "ENTER start   Q back"
  LOAD_BEST_GUIDE = "ENTER load its car   Q back"
  RESULT_GUIDES = ["ENTER race again", "Q back to the menu"]
  SLOT_HINTS = ["TAB spec  ", "TAB page 2  ", "TAB car  "]
  PART_HINTS = ["TAB car ", "TAB graph "]

  def run
    load_car
    @screen_sprite = Sprite.new(SCREEN_WIDTH, SCREEN_HEIGHT, FONT_SIZE)
    @title_sprite = Sprite.new(TITLE_LOGO_WIDTH, TITLE_LOGO_HEIGHT, FONT_SIZE, TITLE_LOGO_TEXT_SCALE)
    @graph_sprite = Sprite.new(GRAPH_WIDTH, GRAPH_HEIGHT, GRAPH_FONT_SIZE)
    @key_input = YonkuKeyInput.new
    STDIN.raw!

    begin
      run_menu
    ensure
      STDIN.cooked!
      @screen_sprite.delete
      @title_sprite.delete
      @graph_sprite.delete
    end
  end

  def run_menu
    loop do
      case show_menu
      when :quit
        return
      when :garage
        show_garage
      when :race
        course_index = choose_course
        race_until_back_to_menu(course_index) if course_index
      end
    end
  end

  # Races the course, and again for as long as the result screen is left with ENTER.
  def race_until_back_to_menu(course_index)
    Area512Data.save(SELECTED_COURSE_DATA_NAME, "#{course_index}\n")

    loop do
      race = YonkuRace.new(
        @screen_sprite, @key_input, course_index, @part_indices,
        read_best_milliseconds(course_index), read_best_part_indices(course_index)
      )
      return unless race.run_race

      save_best(course_index, (race.car.finish_time * 1000).to_i) if race.is_new_best
      race.play_ending
      return unless show_race_result(race)
    end
  end
end
