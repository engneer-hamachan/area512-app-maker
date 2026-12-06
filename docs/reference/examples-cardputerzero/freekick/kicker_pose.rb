# The right-footed kicker, seen from behind: run-up strides (0.26 s each),
# plant, back-swing, strike and follow-through, from joint angles in 3D.
class FreeKickGame
  # Times after the last stride, and [left thigh, left knee, right thigh,
  # right knee] at each: plant, foot raised behind, contact, follow-through,
  # landing.
  KICK_POSE_TIMES = [0.0, 0.15, 0.25, 0.6, 1.0, 9.0]
  KICK_POSE_ANGLES = [
    0.5, 0.25, -0.5, 0.25,
    0.42, 0.1, -0.8, 1.8,
    0.42, 0.1, 0.35, 0.15,
    0.0, 0.1, 1.2, 0.35,
    -0.1, 0.1, 0.15, 0.25,
    -0.1, 0.1, 0.15, 0.25
  ]

  # The contact spot beside the ball, and the start of the run-up (a longer
  # RUN starts farther out to the side and back).
  def plan_run_up
    yaw = aim_yaw
    @kicker_contact_yaw = yaw + 0.3
    contact_forward_x = Math.sin(@kicker_contact_yaw)
    contact_forward_z = Math.cos(@kicker_contact_yaw)
    @kicker_contact_x = @ball_start_x - contact_forward_x * 0.40 - contact_forward_z * 0.11
    @kicker_contact_z = contact_forward_x * 0.11 - contact_forward_z * 0.40
    run_up_length = 0.25 + 0.19 * @settings[:run]
    @kicker_start_x = @kicker_contact_x - run_up_length * (0.94 * Math.cos(yaw) + 0.34 * Math.sin(yaw))
    @kicker_start_z = @kicker_contact_z + run_up_length * (0.94 * Math.sin(yaw) - 0.34 * Math.cos(yaw))
    @kicker_run_yaw = Math.atan2(@kicker_contact_x - @kicker_start_x, @kicker_contact_z - @kicker_start_z)
    @run_up_duration = @settings[:run] * 0.26
    @contact_time = @run_up_duration + 0.25
  end

  def interpolate(from, to, fraction)
    from + (to - from) * fraction
  end

  # The joint angles and the body's place at kick_time after space; standing
  # when kick_time is nil.
  def pose_kicker(kick_time)
    @arm_outward = 0.0
    @left_arm_swing = @right_arm_swing = 0.1
    if kick_time.nil?
      @kicker_body_x = @kicker_start_x
      @kicker_body_z = @kicker_start_z
      @kicker_yaw = @kicker_run_yaw
      @left_thigh_angle = 0.06
      @right_thigh_angle = -0.06
      @left_knee_bend = @right_knee_bend = 0.12
      return
    end
    run_up_fraction = clamp(kick_time / @contact_time, 0.0, 1.0)
    @kicker_body_x = interpolate(@kicker_start_x, @kicker_contact_x, run_up_fraction)
    @kicker_body_z = interpolate(@kicker_start_z, @kicker_contact_z, run_up_fraction)
    @kicker_yaw = interpolate(
      @kicker_run_yaw,
      @kicker_contact_yaw,
      clamp((kick_time - @run_up_duration + 0.26) / 0.51, 0.0, 1.0)
    )
    if kick_time < @run_up_duration
      stride_phase = PI * ((kick_time - @run_up_duration) / 0.26 + 0.5)
      stride_cosine = Math.cos(stride_phase)
      @left_thigh_angle = 0.5 * Math.sin(stride_phase)
      @right_thigh_angle = -@left_thigh_angle
      @left_knee_bend = 0.25 + (stride_cosine > 0.0 ? 0.9 * stride_cosine : 0.0)
      @right_knee_bend = 0.25 - (stride_cosine < 0.0 ? 0.9 * stride_cosine : 0.0)
      @left_arm_swing = -1.2 * @left_thigh_angle
      @right_arm_swing = -@left_arm_swing
      return
    end
    time_after_run_up = kick_time - @run_up_duration
    pose_index = 0
    pose_index += 1 while time_after_run_up >= KICK_POSE_TIMES[pose_index + 1]
    fraction = clamp(
      (time_after_run_up - KICK_POSE_TIMES[pose_index]) /
        (KICK_POSE_TIMES[pose_index + 1] - KICK_POSE_TIMES[pose_index]),
      0.0,
      1.0
    )
    angle_offset = pose_index < 4 ? pose_index * 4 : 16
    @left_thigh_angle = interpolate(KICK_POSE_ANGLES[angle_offset], KICK_POSE_ANGLES[angle_offset + 4], fraction)
    @left_knee_bend = interpolate(KICK_POSE_ANGLES[angle_offset + 1], KICK_POSE_ANGLES[angle_offset + 5], fraction)
    @right_thigh_angle = interpolate(KICK_POSE_ANGLES[angle_offset + 2], KICK_POSE_ANGLES[angle_offset + 6], fraction)
    @right_knee_bend = interpolate(KICK_POSE_ANGLES[angle_offset + 3], KICK_POSE_ANGLES[angle_offset + 7], fraction)
    @arm_outward = time_after_run_up < 0.6 ? clamp(time_after_run_up / 0.15, 0.0, 1.0) :
      clamp(2.5 - time_after_run_up * 2.5, 0.0, 1.0)
    follow_through = clamp((time_after_run_up - 0.25) / 0.6, 0.0, 1.0) * 0.35
    @kicker_body_x += Math.sin(@kicker_contact_yaw) * follow_through * (2.0 - follow_through / 0.35)
    @kicker_body_z += Math.cos(@kicker_contact_yaw) * follow_through * (2.0 - follow_through / 0.35)
  end
end
