# Loaded after prelude.rb with --cardputerzero. The CardputerZero's screen is
# always 320x170 (cardputer_zero_screen.h of area512-zero-app), and apps size
# their tables by it.
class Display < LogicTestStandIn
  def self.width
    320
  end

  def self.height
    170
  end
end
