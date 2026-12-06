require 'rng'
require 'machine'
require 'io/console'
require 'area512-zero-sprite'
require 'area512-zero-data'

class SolitairGame
  # A card in a pile is its card number, suit index * RANK_COUNT + rank index,
  # when face up, and -1 - card number when face down.
  CARD_COUNT = 52
  SUIT_COUNT = 4
  RANK_COUNT = 13
  KING_RANK_INDEX = 12
  HEART_SUIT_INDEX = 1
  DIAMOND_SUIT_INDEX = 2
  RANK_MARKS = ["A", "2", "3", "4", "5", "6", "7", "8", "9", "T", "J", "Q", "K"]
  SUIT_MARKS = ["S", "H", "D", "C"]
  TABLEAU_COLUMN_COUNT = 7
  CARD_COUNT_PER_DEAL = 3

  # The piles in the order the cursor moves through them.
  STOCK_PILE_INDEX = 0
  WASTE_PILE_INDEX = 1
  FIRST_FOUNDATION_PILE_INDEX = 2
  LAST_FOUNDATION_PILE_INDEX = FIRST_FOUNDATION_PILE_INDEX + SUIT_COUNT - 1
  FOUNDATION_PILE_INDEX_RANGE = FIRST_FOUNDATION_PILE_INDEX..LAST_FOUNDATION_PILE_INDEX
  FIRST_TABLEAU_PILE_INDEX = LAST_FOUNDATION_PILE_INDEX + 1
  LAST_TABLEAU_PILE_INDEX = FIRST_TABLEAU_PILE_INDEX + TABLEAU_COLUMN_COUNT - 1
  TABLEAU_PILE_INDEX_RANGE = FIRST_TABLEAU_PILE_INDEX..LAST_TABLEAU_PILE_INDEX
  NO_PILE_INDEX = -1

  # The board of the Cardputer's 240 x 135 screen, centered on the screen.
  COLUMN_WIDTH = 30
  BOARD_WIDTH = TABLEAU_COLUMN_COUNT * COLUMN_WIDTH
  BOARD_HEIGHT = 135
  FONT_SIZE = 12
  CHARACTER_HEIGHT = 10
  # A half-width character of efontJA 12.
  CHARACTER_WIDTH = 6
  CARD_WIDTH = 25
  CARD_HEIGHT = 25
  CARD_BORDER_WIDTH = 1
  CARD_SHADOW_OFFSET = 2
  RANK_MARK_LEFT_IN_CARD = 3
  RANK_MARK_TOP_IN_CARD = 2
  SUIT_MARK_LEFT_IN_CARD = 10
  SUIT_MARK_TOP_IN_CARD = 11
  SELECTION_FRAME_MARGIN = 1
  SELECTION_FRAME_THICKNESS = 2
  PILE_LABEL_LEFT_IN_SLOT = 5
  WASTE_SLOT_LEFT_IN_BOARD = COLUMN_WIDTH
  FIRST_FOUNDATION_SLOT_LEFT_IN_BOARD = 3 * COLUMN_WIDTH
  WASTE_CARD_STEP_WIDTH = 8
  VISIBLE_WASTE_CARD_COUNT = 3
  TOP_ROW_CARD_TOP_IN_BOARD = 12
  TABLEAU_TOP_IN_BOARD = 53
  TOP_PANEL_LEFT_IN_BOARD = -5
  TOP_PANEL_WIDTH = BOARD_WIDTH + 5
  TOP_PANEL_HEIGHT = TABLEAU_TOP_IN_BOARD - 8
  COLUMN_LABEL_TOP_IN_BOARD = TABLEAU_TOP_IN_BOARD - CHARACTER_HEIGHT - 4
  COLUMN_LABEL_CHARACTER_WIDTH = 5
  STACKED_CARD_STEP_HEIGHT = 10
  # A longer column shows its first and last cards and scrolls the cards
  # between them through the rows between.
  VISIBLE_CARD_COUNT_PER_COLUMN = 6
  LAST_ROW_INDEX = VISIBLE_CARD_COUNT_PER_COLUMN - 1
  MIDDLE_ROW_COUNT = VISIBLE_CARD_COUNT_PER_COLUMN - 2
  SCROLL_BAR_LEFT_IN_COLUMN = CARD_WIDTH + 1
  SCROLL_BAR_HEIGHT = CARD_HEIGHT + LAST_ROW_INDEX * STACKED_CARD_STEP_HEIGHT
  SCROLL_MARK_LEFT_IN_COLUMN = SCROLL_BAR_LEFT_IN_COLUMN - 2
  UP_SCROLL_MARK_TOP_IN_TABLEAU = -1
  DOWN_SCROLL_MARK_TOP_IN_TABLEAU = SCROLL_BAR_HEIGHT - 6
  END_SCREEN_CHARACTER_WIDTH = 6
  END_SCREEN_LINE_HEIGHT = CHARACTER_HEIGHT + 4

  HIGH_SCORE_DATA_NAME = "high_score"
  SCORE_FOR_ONE_SECOND = 360000
  MICROSECONDS_PER_SECOND = 1000000
  SECONDS_PER_MINUTE = 60

  SCREEN_COLOR = Theme.background_color
  TOP_PANEL_COLOR = Theme.background_color
  LABEL_COLOR = Theme.text_color
  # The pile under the cursor, as the compositor's launcher shows the selected row.
  CURSOR_LABEL_COLOR = Theme.ink_color
  CURSOR_LABEL_BACKGROUND_COLOR = Theme.select_color
  BLACK_CARD_INSIDE_COLOR = Theme.lit_line_color
  BLACK_CARD_EDGE_COLOR = Theme.ink_color
  BLACK_CARD_MARK_COLOR = Theme.ink_color
  # The theme has no red, and red and black marks on the same card face cannot
  # be told apart in every theme: a red card swaps the black card's colors.
  RED_CARD_INSIDE_COLOR = Theme.ink_color
  # ink_color, the inside, is as dark as the board in some themes.
  RED_CARD_EDGE_COLOR = Theme.lit_line_color
  RED_CARD_MARK_COLOR = Theme.lit_line_color
  CARD_BACK_COLOR = Theme.select_color
  CARD_BACK_EDGE_COLOR = Theme.ink_color
  CARD_SHADOW_COLOR = Theme.background_color
  EMPTY_SLOT_COLOR = Theme.background_color
  EMPTY_SLOT_EDGE_COLOR = Theme.text_color
  # Brighter than the card backs, which are select_color.
  SELECTION_FRAME_COLOR = Theme.lit_line_color
  SCROLL_BAR_COLOR = Theme.text_color
  SCROLLABLE_MARK_COLOR = Theme.title_color
  UNSCROLLABLE_MARK_COLOR = Theme.text_color
  END_SCREEN_TITLE_COLOR = Theme.select_color
  END_SCREEN_TEXT_COLOR = Theme.text_color
  END_SCREEN_DETAIL_COLOR = Theme.text_color
end
