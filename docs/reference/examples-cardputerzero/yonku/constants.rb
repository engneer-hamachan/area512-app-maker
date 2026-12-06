require 'machine'
require 'io/console'
require 'area512-zero-sprite'
require 'area512-zero-data'

SCREEN_WIDTH = Display.width
SCREEN_HEIGHT = Display.height
# The Cardputer's layout grown to the screen: 4/3 across and 170/135 down. Its 12 pixel font, 6
# pixels to a half-width character, grows to the 16 pixel one, 8 pixels to a character, so a line
# holds the same 40 characters.
FONT_SIZE = 16
CHARACTER_WIDTH = 8

# The compositor's colors, for text, frames and menus.
BACKGROUND_COLOR = Theme.background_color
TEXT_COLOR = Theme.text_color
EMPHASIS_COLOR = Theme.title_color
BORDER_COLOR = Theme.border_color
SELECTED_COLOR = Theme.select_color
BOX_COLOR = Theme.outside_color
# What is under the cursor is filled with SELECTED_COLOR and written in INK_COLOR, as the
# compositor's launcher shows its selected row.
INK_COLOR = Theme.ink_color
DIM_COLOR = Theme.dim_color

# The fixed colors of the machines and the track.
RED_COLOR = 0xe53935
BLUE_COLOR = 0x2f6fe0
YELLOW_COLOR = 0xf5c518
SKY_COLOR = 0x7ec8f8
SILVER_COLOR = 0xc8d0d8
GRAY_COLOR = 0x6b7179
DARK_COLOR = 0x2a2d33
GREEN_COLOR = 0x3dae4a
GOLD_COLOR = 0xe8a030
BRONZE_COLOR = 0xb06a3a
