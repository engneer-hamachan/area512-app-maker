class YonkuGame
  def load_car
    @part_indices = []
    SLOT_COUNT.times { @part_indices.push(0) }
    saved_car_text = Area512Data.load(CAR_DATA_NAME)
    put_on_parts_and_refit(saved_car_text ? parse_part_indices(saved_car_text.split("\n")[0]) : [])
  end

  # "index,index,..." into part indices.
  def parse_part_indices(part_indices_text)
    part_indices = []
    part_indices_text.split(",").each { |part_index_text| part_indices.push(part_index_text.to_i) }
    part_indices
  end

  # Puts on the parts slot by slot; a slot past the end of part_indices keeps its part. Returns the
  # names of the drive parts refit_drive_parts put on.
  def put_on_parts_and_refit(part_indices)
    part_indices.each_index { |slot_index| @part_indices[slot_index] = part_indices[slot_index] if slot_index < SLOT_COUNT }
    refit_drive_parts
  end

  def put_on_part_and_save_car(slot_index, part_index)
    @part_indices[slot_index] = part_index
    Area512Data.save(CAR_DATA_NAME, @part_indices.join(",") + "\n")
  end

  def self.collect_part_numbers_by_slot(part_indices)
    part_numbers_by_slot = []
    part_indices.each_index { |slot_index| part_numbers_by_slot.push(PART_NUMBERS[slot_index][part_indices[slot_index]]) }
    part_numbers_by_slot
  end

  def self.find_body_shape(part_indices)
    BODY_SHAPES[PART_NUMBERS[1][part_indices[1]][5] / 10]
  end

  def read_chosen_part_number(slot_index, number_index)
    PART_NUMBERS[slot_index][@part_indices[slot_index]][number_index]
  end

  def make_total_mass_text
    mass = 0
    @part_indices.each_index { |slot_index| mass += read_chosen_part_number(slot_index, 0) }
    "#{mass / 10}.#{mass % 10}g"
  end

  # Speed with no load: motor rpm scaled by battery voltage, through the gears to the tire.
  def make_top_speed_text
    revolutions_per_minute = read_chosen_part_number(MOTOR_SLOT_INDEX, 1) * read_chosen_part_number(12, 1) / 3000.0
    meters_per_second = revolutions_per_minute / 60.0 / (read_chosen_part_number(GEAR_SLOT_INDEX, 3) / 1000.0) *
                        Math::PI * read_chosen_part_number(4, 1) / 10000.0
    "#{(meters_per_second * 3.6).to_i}km/h"
  end

  # Single-shaft motors and gears go on single-shaft chassis, double-shaft (PRO) on MS, MA and ME,
  # and a gear ratio below what the chassis takes does not fit.
  def part_fits_chassis(slot_index, part_index)
    return true unless slot_index == MOTOR_SLOT_INDEX || slot_index == GEAR_SLOT_INDEX

    chassis_fit = read_chosen_part_number(0, 6)
    part_numbers = PART_NUMBERS[slot_index][part_index]
    return false unless part_numbers[6] == chassis_fit % 10
    return true if slot_index == MOTOR_SLOT_INDEX

    part_numbers[1] >= chassis_fit / 10
  end

  # After a chassis change, swaps a motor or gear that no longer fits for the fitting one nearest in
  # rpm or ratio. Returns the names of the slots whose parts it put on.
  def refit_drive_parts
    refitted_slot_names = []

    [MOTOR_SLOT_INDEX, GEAR_SLOT_INDEX].each do |slot_index|
      next if part_fits_chassis(slot_index, @part_indices[slot_index])

      put_on_part_and_save_car(slot_index, find_nearest_fitting_part_index(slot_index))
      refitted_slot_names.push(SLOT_NAMES[slot_index].downcase)
    end

    refitted_slot_names
  end

  def find_nearest_fitting_part_index(slot_index)
    target_number = read_chosen_part_number(slot_index, 1)
    nearest_part_index = 0
    nearest_gap = nil
    part_index = 0

    PART_NUMBERS[slot_index].each do |part_numbers|
      if part_fits_chassis(slot_index, part_index)
        number_gap = (part_numbers[1] - target_number).abs

        if nearest_gap.nil? || number_gap < nearest_gap
          nearest_gap = number_gap
          nearest_part_index = part_index
        end
      end

      part_index += 1
    end

    nearest_part_index
  end
end
