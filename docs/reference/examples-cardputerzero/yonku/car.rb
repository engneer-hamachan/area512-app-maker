class YonkuCar
  LAP_COUNT = 3
  STEP_SECONDS = 0.005
  EVENT_SUBSTEP_COUNT = 10
  GRAVITY = 9.8
  # Half the density of air, kg/m3, for drag and downforce: 0.5 * rho * area * v^2.
  HALF_AIR_DENSITY = 0.6
  # Rollers stay on the 50 mm fence while the car is less than this high above the track.
  FENCE_CLEARANCE = 0.035
  SETTLE_SPEED = 0.25
  LANDING_SPEED_LOSS = 0.12
  STUCK_SECONDS = 2.0

  attr_reader :segment_index, :distance, :lane, :lap, :speed, :height, :vertical_speed, :is_airborne,
              :time, :retire_reason, :is_finished, :lap_times

  # part_numbers_by_slot: the numbers of the part in each slot, as in PART_NUMBERS.
  def initialize(part_numbers_by_slot)
    set_spec(part_numbers_by_slot)
    @line_offset = (YonkuCourse::LANE_INNER_WIDTH - @stay_width / 1000.0) / 2.0
    @segment_index = 0
    @distance = 0.0
    @lane = 0
    @lap = 0
    @speed = 0.0
    @height = 0.0
    @vertical_speed = 0.0
    @rear_lift = 0.0
    @rear_lift_speed = 0.0
    @pitch_rate = 0.0
    @is_airborne = false
    @time = 0.0
    @stuck_time = 0.0
    @retire_reason = nil
    @is_finished = false
    @lap_times = []
  end

  # Corners are run on the car's own line, @line_offset outside the lane's; straights and lane
  # changes on the lane.
  def measure_path_length(course, segment_index)
    lane_length = course.measure_lane_length(segment_index, @lane)
    return lane_length unless course.read_segment_kind(segment_index) == YonkuCourse::CORNER

    lane_length * (1.0 + @line_offset / course.measure_lane_radius(segment_index, @lane))
  end

  def finish_time
    @lap_times[LAP_COUNT - 1]
  end

  # Meters run since the start, along the middle lane.
  def measure_progress(course)
    @lap * course.lap_length + course.read_start_distance(@segment_index) + @distance
  end
end
