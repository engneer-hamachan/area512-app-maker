class YonkuGame
  # A time within RANK_S_MARGIN ms of the course's fastest time is rank S, within RANK_A_MARGIN ms is
  # rank A, and any other finish is rank B.
  RANK_S_MARGIN = 0
  RANK_A_MARGIN = 500
  RANK_LETTERS = ["S", "A", "B"]
  RANK_COLORS = [GOLD_COLOR, SILVER_COLOR, BRONZE_COLOR]

  # 0 for S, 1 for A, 2 for B.
  def find_rank_index(milliseconds, fastest_milliseconds)
    return 0 if milliseconds <= fastest_milliseconds + RANK_S_MARGIN
    return 1 if milliseconds <= fastest_milliseconds + RANK_A_MARGIN

    2
  end

  def make_milliseconds_text(milliseconds)
    "#{milliseconds / 1000}.#{(milliseconds % 1000).to_s.rjust(3, "0")}"
  end

  def make_best_data_name(course_index)
    "#{BEST_DATA_NAME_PREFIX}#{course_index}"
  end

  # The course's best time in ms, or nil before its first finish.
  def read_best_milliseconds(course_index)
    best_text = Area512Data.load(make_best_data_name(course_index))
    best_text ? best_text.split("\n")[0].to_i : nil
  end

  # The part indices of the car that set the course's best, or nil before its first finish.
  def read_best_part_indices(course_index)
    best_text = Area512Data.load(make_best_data_name(course_index))
    best_text ? parse_part_indices(best_text.split("\n")[1]) : nil
  end

  def save_best(course_index, milliseconds)
    Area512Data.save(make_best_data_name(course_index), "#{milliseconds}\n#{@part_indices.join(",")}\n")
  end
end
