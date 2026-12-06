require 'rng'
require 'machine'
require 'io/console'
require 'area512-zero-sprite'
require 'area512-zero-data'

class FreeKickGame
  PI = 3.14159265
  TWO_PI = 6.2831853
  RADIANS_PER_DEGREE = 0.017453293
  STEP_SECONDS = 0.005
  BALL_RADIUS = 0.11
  # 0.5 * air density * ball area / ball mass
  AIR_DRAG_FACTOR = 0.05305
  GOAL_HALF_WIDTH = 3.66
  CROSSBAR_HEIGHT = 2.44
  POST_RADIUS = 0.06
  WALL_PLAYER_WIDTH = 0.475
  WALL_HEIGHT = 1.85
  KEEPER_DISTANCE_FROM_GOAL_LINE = 0.4
  # [inside, instep, outside] and [パワー, コントロール, グリップ]
  FOOT_SPEED_FACTORS = [0.88, 1.0, 0.92]
  FOOT_SPIN_FACTORS = [1.3, 0.8, 1.0]
  FOOT_CURL_SPINS = [2.5, 0.0, -2.0]
  FOOT_ERROR_FACTORS = [0.7, 1.0, 1.3]
  BOOT_SPEED_FACTORS = [1.08, 1.0, 0.92]
  BOOT_SPIN_FACTORS = [0.92, 1.0, 1.35]
  BOOT_ERROR_FACTORS = [1.02, 0.88, 0.95]
  FOOT_NAMES = ["インサイド", "インステップ", "アウトサイド"]
  BOOT_NAMES = ["パワー", "コントロール", "グリップ"]
  LEAGUE_NAMES = ["地域リーグ", "プロリーグ", "世界リーグ", "宇宙リーグ"]
  ROW_NAMES = ["FOOT", "SPOT", "AIM", "LIFT", "POWER", "RUN", "BOOT"]
  FIRST_STAGE_OF_LEAGUES = [1, 4, 7, 10]
  HIGH_SCORE_DATA_NAME = "high_score"
  KICK_FRAMES_PER_SECOND = 30.0
  TRAIL_POINT_LIMIT = 80
  CAMERA_DISTANCE_BEHIND_BALL = 10.0
  CAMERA_HEIGHT = 6.0
  # 125, 30, 100 and 54 on the Cardputer's 240 x 135 screen, scaled to 320 x
  # 170 so that the view shows the scene as high as there and the screen's
  # extra width shows more of the stadium beside it.
  FOCAL_LENGTH = 157.4
  HORIZON_SCREEN_Y = 37.8
  VIEW_CENTER_SCREEN_X = 133.3
  ZOOMED_GOAL_MIDDLE_SCREEN_Y = 68.0

  SKY_COLORS = [0x7CC0F0, 0x5A64B0, 0x0C1838, 0x020308]
  DARK_GRASS_COLOR = 0x2C7A34
  LIGHT_GRASS_COLOR = 0x3E9A40
  WHITE_COLOR = 0xF4F4EC
  STAND_COLOR = 0x485064
  SKIN_COLOR = 0xE8B48C
  RED_COLOR = 0xD83A30
  BLUE_COLOR = 0x2C5CD0
  YELLOW_COLOR = 0xF4CC30
  BLACK_COLOR = 0x16181C
  BOARD_COLORS = [RED_COLOR, BLUE_COLOR, WHITE_COLOR, YELLOW_COLOR]
  CROWD_COLORS = [
    RED_COLOR, BLUE_COLOR, YELLOW_COLOR, WHITE_COLOR,
    SKIN_COLOR, RED_COLOR, BLUE_COLOR, SKIN_COLOR
  ]
end
