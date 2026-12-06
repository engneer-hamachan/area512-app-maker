class YonkuCourse
  # Distance between the middle lines of two lanes in a corner.
  LANE_WIDTH = 0.118
  # Room between the two fences of one lane: Tamiya's 11.5 cm.
  LANE_INNER_WIDTH = 0.115
  LANE_COUNT = 3
  LANE_CHANGE_RADIUS = 1.2
  # The lane that climbs a lane change bridge: it crosses over the other two to the far side.
  BRIDGE_LANE = 2
  # Tamiya's bank section, 20 degrees.
  BANK_ANGLE = 20.0 * Math::PI / 180.0
  STRAIGHT = 0
  CORNER = 1
  LANE_CHANGE = 2
  # Points of the small map per corner.
  ARC_DIVISION_COUNT = 6
  # A washboard bump, in meters.
  WASHBOARD_BUMP_LENGTH = 0.055
  WASHBOARD_BUMP_HEIGHT = 0.010

  attr_reader :name, :segment_count, :lap_length, :pose_x, :pose_y

  def initialize(name, segment_lines)
    @name = name
    @segment_count = segment_lines.length
    @segment_kinds = []
    @is_banked_segments = []
    @is_washboard_segments = []
    @is_bridge_segments = []
    @bridge_climbing_lanes = []
    @segment_sizes = []
    @segment_angle_degrees = []
    @start_heights = []
    @end_heights = []
    @ground_heights = []
    segment_lines.each { |segment_line| read_segment(segment_line.split(",")) }

    # Where each segment starts along the middle lane, and the length of a lap.
    @start_distances = []
    @lap_length = 0.0
    segment_index = 0

    while segment_index < @segment_count
      @start_distances.push(@lap_length)
      @lap_length += measure_lane_length(segment_index, 1)
      segment_index += 1
    end
  end

  # Each segment line is one of these, lengths and heights in mm:
  #   S,length,start height,end height
  #   C,radius of the middle lane,angle in degrees (+ left),height
  #   B,length,start height,end height   (ramp up to or down from a lane change bridge)
  #   X,length,height   (lane change: the car moves to the next lane by the end)
  #   W,length,height   (washboard: a straight of small bumps)
  # A corner may end with ",bank": it is banked at BANK_ANGLE.
  # At a lane change only BRIDGE_LANE climbs the ramp and crosses over the other two lanes, and comes
  # down the far ramp as the lane it moved to. The other lanes run on the ground under the bridge.
  def read_segment(segment_fields)
    kind_letter = segment_fields[0]
    is_corner = kind_letter == "C"

    if kind_letter == "B" && segment_fields[3].to_i > segment_fields[2].to_i
      @bridge_climbing_lane = BRIDGE_LANE
      @bridge_ground_height = segment_fields[2].to_i / 1000.0
    end

    is_bridge = (kind_letter == "B" || kind_letter == "X") && !@bridge_climbing_lane.nil?
    segment_kind = STRAIGHT
    segment_kind = CORNER if is_corner
    segment_kind = LANE_CHANGE if kind_letter == "X"
    @segment_kinds.push(segment_kind)
    @is_banked_segments.push(is_corner && segment_fields.length > 4)
    @is_washboard_segments.push(kind_letter == "W")
    @is_bridge_segments.push(is_bridge)
    @bridge_climbing_lanes.push(is_bridge ? @bridge_climbing_lane : 0)
    @segment_sizes.push(segment_fields[1].to_i / 1000.0)

    if is_corner
      @segment_angle_degrees.push(segment_fields[2].to_i)
      @start_heights.push(segment_fields[3].to_i / 1000.0)
      @end_heights.push(segment_fields[3].to_i / 1000.0)
    else
      @segment_angle_degrees.push(0)
      @start_heights.push(segment_fields[2].to_i / 1000.0)
      @end_heights.push(segment_fields[kind_letter == "S" || kind_letter == "B" ? 3 : 2].to_i / 1000.0)
    end

    @ground_heights.push(is_bridge ? @bridge_ground_height : 0.0)
    @bridge_climbing_lane = (BRIDGE_LANE + 1) % LANE_COUNT if kind_letter == "X"
  end

  # True on a lane change bridge segment for a lane that runs on the ground under it.
  def is_under_bridge(segment_index, lane)
    @is_bridge_segments[segment_index] && @bridge_climbing_lanes[segment_index] != lane
  end

  def read_segment_kind(segment_index)
    @segment_kinds[segment_index]
  end

  # Tilt of the track across a corner, in radians.
  def read_bank_angle(segment_index)
    @is_banked_segments[segment_index] ? BANK_ANGLE : 0.0
  end

  # Radius of the lane's path; 0.0 on a straight. Lane 0 is on the left.
  def measure_lane_radius(segment_index, lane)
    segment_kind = read_segment_kind(segment_index)
    return 0.0 if segment_kind == STRAIGHT
    return LANE_CHANGE_RADIUS if segment_kind == LANE_CHANGE

    lane_offset = (lane - 1) * LANE_WIDTH
    middle_radius = @segment_sizes[segment_index]
    @segment_angle_degrees[segment_index] > 0 ? middle_radius + lane_offset : middle_radius - lane_offset
  end

  def measure_lane_length(segment_index, lane)
    return @segment_sizes[segment_index] unless read_segment_kind(segment_index) == CORNER

    measure_lane_radius(segment_index, lane) * (@segment_angle_degrees[segment_index] * Math::PI / 180.0).abs
  end

  # On a washboard, the bumps rise and fall in a row of triangles.
  def measure_track_height(segment_index, segment_fraction, lane)
    return @ground_heights[segment_index] if is_under_bridge(segment_index, lane)

    segment_start_height = @start_heights[segment_index]

    if @is_washboard_segments[segment_index]
      bump_position = segment_fraction * @segment_sizes[segment_index] / WASHBOARD_BUMP_LENGTH
      bump_position -= bump_position.to_i
      return segment_start_height + WASHBOARD_BUMP_HEIGHT * (1.0 - (bump_position * 2.0 - 1.0).abs)
    end

    segment_start_height + (@end_heights[segment_index] - segment_start_height) * segment_fraction
  end

  def read_lane_start_height(segment_index, lane)
    is_under_bridge(segment_index, lane) ? @ground_heights[segment_index] : @start_heights[segment_index]
  end

  # Rise per meter along the lane.
  def measure_slope(segment_index, lane)
    return 0.0 if is_under_bridge(segment_index, lane)

    (@end_heights[segment_index] - @start_heights[segment_index]) / measure_lane_length(segment_index, lane)
  end

  def read_start_distance(segment_index)
    @start_distances[segment_index]
  end

  # Points of the small map per segment: corners are drawn in ARC_DIVISION_COUNT pieces.
  def count_map_divisions(segment_index)
    read_segment_kind(segment_index) == CORNER ? ARC_DIVISION_COUNT : 1
  end

  # Start position and heading of every segment along the middle lane, in meters, for the map.
  def measure_poses
    @start_pose_xs = []
    @start_pose_ys = []
    @start_headings = []
    @pose_x = 0.0
    @pose_y = 0.0
    pose_heading = 0.0
    segment_index = 0

    while segment_index < @segment_count
      @start_pose_xs.push(@pose_x)
      @start_pose_ys.push(@pose_y)
      @start_headings.push(pose_heading)
      move_pose_to(segment_index, 1.0)
      pose_heading += @segment_angle_degrees[segment_index] * Math::PI / 180.0
      segment_index += 1
    end
  end

  # Sets pose_x and pose_y to the point on the middle lane at segment_fraction of the segment.
  def move_pose_to(segment_index, segment_fraction)
    start_pose_x = @start_pose_xs[segment_index]
    start_pose_y = @start_pose_ys[segment_index]
    start_heading = @start_headings[segment_index]
    turn_angle = @segment_angle_degrees[segment_index] * Math::PI / 180.0

    if turn_angle == 0.0
      distance_along_segment = @segment_sizes[segment_index] * segment_fraction
      @pose_x = start_pose_x + Math.cos(start_heading) * distance_along_segment
      @pose_y = start_pose_y + Math.sin(start_heading) * distance_along_segment
      return
    end

    turn_sign = turn_angle > 0 ? 1.0 : -1.0
    turn_radius = @segment_sizes[segment_index]
    turn_center_pose_x = start_pose_x - turn_sign * turn_radius * Math.sin(start_heading)
    turn_center_pose_y = start_pose_y + turn_sign * turn_radius * Math.cos(start_heading)
    turned_heading = start_heading + turn_angle * segment_fraction
    signed_turn_radius = turn_sign * turn_radius
    @pose_x = turn_center_pose_x + signed_turn_radius * Math.sin(turned_heading)
    @pose_y = turn_center_pose_y - signed_turn_radius * Math.cos(turned_heading)
  end
end
