# What the race needs to know of the car, worked out from its parts. The garage shows these numbers
# too.
class YonkuCar
  MOTOR_RATED_VOLTAGE = 3.0
  # Tire scrub in a corner, per meter of wheelbase: set so that on the Japan Cup Junior Circuit an MA
  # with a normal motor runs 4% faster on super hard tires than on normal ones.
  SCRUB_FACTOR = 1.0
  # N m the drive train takes at the motor shaft even with no load: an MS chassis with a 4.05 gear
  # spun with its wheels off the ground turns 4.1% slower than its motor alone at 3 V.
  DRIVE_TRAIN_LOSS_TORQUE = 0.000283
  # Rolling resistance of the shafts, axles and bearings, on top of the tire's own: a whole car
  # coasts at 0.032 on normal tires.
  AXLE_ROLLING_RESISTANCE = 0.017
  # Sideways acceleration in a corner, m/s2, that rolls the car over the fence, per m/s of landing limit.
  CORNER_LIMIT_SCALE = 45.0

  attr_reader :voltage, :resistance, :no_load_current, :force_per_ampere, :effective_mass,
              :grip_coefficient, :rolling_resistance, :corner_scrub, :roller_friction, :brake_friction,
              :bounce_factor, :landing_limit, :corner_limit

  # part_numbers_by_slot: the numbers of the part in each slot, as in PART_NUMBERS.
  def set_spec(part_numbers_by_slot)
    @mass = 0.0
    part_numbers_by_slot.each { |part_numbers| @mass += part_numbers[0] / 10000.0 }

    # A DC motor: current = (voltage - back EMF) / resistance, torque = constant * (current - no-load
    # current). The motor's own loss is worked out from its no-load current at the rated voltage; the
    # drive train adds DRIVE_TRAIN_LOSS_TORQUE at the motor shaft.
    motor_numbers = part_numbers_by_slot[2]
    battery_numbers = part_numbers_by_slot[12]
    free_speed = motor_numbers[1] * Math::PI / 30.0
    stall_torque = motor_numbers[2] / 100000.0
    motor_loss_torque = MOTOR_RATED_VOLTAGE * motor_numbers[3] / 1000.0 * stall_torque / free_speed
    motor_loss_torque = (Math.sqrt(stall_torque * stall_torque + 4.0 * motor_loss_torque) - stall_torque) / 2.0
    @motor_constant = MOTOR_RATED_VOLTAGE * stall_torque / free_speed / (stall_torque + motor_loss_torque)
    @resistance = MOTOR_RATED_VOLTAGE * @motor_constant / (stall_torque + motor_loss_torque) +
                  battery_numbers[2] / 1000.0 + part_numbers_by_slot[15][1] / 1000.0
    @no_load_current = (motor_loss_torque + DRIVE_TRAIN_LOSS_TORQUE) / @motor_constant
    @voltage = battery_numbers[1] / 1000.0
    @tire_radius = part_numbers_by_slot[4][1] / 20000.0
    gear_ratio = part_numbers_by_slot[3][3] / 1000.0
    drive_train_efficiency = part_numbers_by_slot[0][2] * part_numbers_by_slot[3][2] * part_numbers_by_slot[5][2] *
                 part_numbers_by_slot[13][1] * part_numbers_by_slot[14][1] / 1000000000000000.0
    @motor_speed_per_speed = gear_ratio / @tire_radius
    @force_per_ampere = @motor_constant * gear_ratio * drive_train_efficiency / @tire_radius

    tire_numbers = part_numbers_by_slot[4]
    wheels_and_tires_mass = (tire_numbers[0] + part_numbers_by_slot[5][0]) / 10000.0
    @effective_mass = @mass + wheels_and_tires_mass * 0.5
    @wheelbase = part_numbers_by_slot[0][1] / 1000.0
    @grip_coefficient = tire_numbers[2] / 1000.0
    @rolling_resistance = tire_numbers[3] / 10000.0 + AXLE_ROLLING_RESISTANCE
    @corner_scrub = @grip_coefficient * part_numbers_by_slot[5][1] / 1000.0 * @wheelbase * SCRUB_FACTOR
    @drag_area = part_numbers_by_slot[1][1] / 100000.0
    @downforce_area = part_numbers_by_slot[1][2] / 100000.0
    # Slide dampers take the knock of the fence and lose less speed to it.
    @roller_friction = (part_numbers_by_slot[6][1] + part_numbers_by_slot[7][1]) / 20000.0 *
                       (1.0 - (part_numbers_by_slot[8][2] + part_numbers_by_slot[9][2]) / 2000.0)
    # Pad friction times the length it rubs at the foot of a slope.
    @brake_friction = part_numbers_by_slot[11][1] / 1000.0

    # How hard a landing the car takes without flipping, how much it bounces back, and how hard it can
    # be pushed round a corner before it rolls over the fence.
    chassis_numbers = part_numbers_by_slot[0]
    damper_numbers = part_numbers_by_slot[10]
    stay_width = (part_numbers_by_slot[8][1] + part_numbers_by_slot[9][1]) / 2.0
    @stay_width = stay_width
    damper_absorption = damper_numbers[1] / 1000.0
    @bounce_factor = part_numbers_by_slot[4][4] / 1000.0 * chassis_numbers[4] / 1000.0 * (1.0 - damper_absorption)
    stability = (part_numbers_by_slot[6][2] + part_numbers_by_slot[7][2] + damper_numbers[2]) / 1000.0
    # Heavy wheels keep the car straight in the air, like a gyroscope.
    wheel_mass = part_numbers_by_slot[5][0] / 40.0
    @landing_limit = 2.4 + (stay_width - 86.0) * 0.012 + stability * 0.5 + (14.0 - chassis_numbers[3] / 10.0) * 0.05 +
                     (chassis_numbers[1] - 80) * 0.01 + (wheel_mass - 1.3) * 0.03
    @corner_limit = @landing_limit * CORNER_LIMIT_SCALE
  end
end
