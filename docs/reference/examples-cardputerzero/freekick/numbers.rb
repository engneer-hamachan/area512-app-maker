# The game's own seeded generator, so that a seed always gives the same game.
class FreeKickGame
  def seed_random(seed)
    @random_state = seed.to_i & 0x7fffffff
    @random_state = 12345 if @random_state == 0
  end

  def next_random_bits
    @random_state = (@random_state * 1103515245 + 12345) & 0x7fffffff
    (@random_state >> 7) & 0xffffff
  end

  # In [0, 1).
  def next_random_fraction
    next_random_bits / 16777216.0
  end

  # Mean 0 and standard deviation 1, near enough to a normal distribution.
  def next_random_normal
    (next_random_fraction + next_random_fraction + next_random_fraction +
      next_random_fraction - 2.0) * 1.7320508
  end

  def clamp(value, low, high)
    value < low ? low : (value > high ? high : value)
  end

  def format_one_decimal(value)
    sprintf("%.1f", value)
  end

  # In the 12 px font an ASCII letter is 6 px wide and any other 12 px.
  def measure_text_width(text)
    width = 0
    i = 0
    while i < text.length
      byte = text.getbyte(i)
      width += byte < 0x80 ? 6 : (byte >= 0xc0 ? 12 : 0)
      i += 1
    end
    width
  end
end
