{ Unit 0791: the match and its screens. }
{$V-}
unit u0791;
interface
uses crt, dos, u214b, globals;

type
  point = record                               { a place on the pitch, from its centre }
    x, y: shortint;                            { across the pitch, down the screen; along the pitch }
  end;
  word_pair = array[0..1] of word;
  char_set = set of char;
  bench_row = array[0..7] of byte;
  bench_table = array[0..13] of bench_row;
  taker_table = array[0..1, 1..5] of word;
  morale_table = array[0..1, 1..20] of byte;
  pitch_picture = array[-14..10, -39..40] of cell;        { a screen, seen from the centre of the pitch }
  cell_list = array[1..2000] of cell;
  word_list = array[1..2000] of word;
  state_block = array[1..2043] of byte;
  line_record = record                         { of the commentary }
    text: shortint;                            { -1: none }
    who, whom: word;                           { player numbers }
    side: shortint;
  end;
  screen_holder = record                       { a screen variable, opened with "with" }
    pointer_: screen_ptr;
  end;
  sprite = object                              { anything drawn on the pitch }
    at, was: point;
    look: cell;
    procedure move;
    procedure hide;
    procedure place_flag(pC: word; pA: point);
    procedure reset;
  end;
  footballer = object(sprite)
    slot: byte;                                { 1..11: side 1, 12..22: side 0; 1 and 12 keep goal }
    target, post, offset: point;               { where to run; the place in the formation, and the distance from it }
    player: word;
    direction, timer: byte;
    extra: byte;                               { from the manager's and the captain's skill }
    state: byte;
    misplaced: byte;                           { plays out of position }
    activity: word;
    function tactic(pA: word): boolean;
    function skill(pA: word): word;
    function succeeds(pA: word): boolean;
    function unavailable: boolean;
    function side: boolean;
    procedure comment(pA: byte);
    function on_ball_side: boolean;
    function energy_chance: boolean;
    function number: byte;
    function direction_of_play: shortint;
    function idle: boolean;
    function in_own_half: boolean;
    function mirrored(pA: point): word;
    function at_target: boolean;
    function at_ball: boolean;
    function ball_ahead_by(pA: word): boolean;
    function ahead_of_ball_by(pA: word): boolean;
    function in_own_goal_area(pA: point): boolean;
    function in_own_goal_strip(pA: point): boolean;
    function in_other_goal_strip(pA: point): boolean;
    function in_attack_zone: boolean;
    function slot_of_mate(pA: word): word;
    function pass_target: word;
    procedure pass;
    procedure launch_ball(pC: word; pA: word);
    procedure move_ball_to(pA: word);
    procedure long_ball;
    procedure throw_to(pA: word);
    procedure pass_or_long_ball;
    procedure shoot(pC: byte; pA: word);
    procedure cross;
    procedure take_shot(pA: byte);
    procedure take_header;
    procedure long_kick(pA: word);
    procedure clear_ball(pA: word);
    procedure choose_clearance;
    function line: word;
    procedure go_to_post;
    function near_post(pA: point): boolean;
    function near_player(pA: point): boolean;
    procedure adjust_depth;
    procedure follow_opponent;
    procedure choose_destination;
    procedure begin_chase;
    function would_foul: boolean;
    procedure play;
    procedure chase;
    procedure duel;
    procedure deflect;
    procedure loose_ball;
    procedure meet_ball;
    procedure wait_for_kick_off;
    procedure line_up_for_kick_off;
    procedure kick_off;
    procedure walk_off;
    procedure throw_in;
    procedure take_corner;
    procedure take_goal_kick;
    procedure take_penalty;
    procedure take_free_kick;
    procedure book;
    procedure send_off;
    procedure change_form(pC: integer; pA: byte);
    procedure injure;
    procedure advance;
    procedure take_possession;
    procedure update;
    procedure bind(pA: word);
    procedure enter(pA: word);
  end;
  match_ball = object(sprite)
    dx, dy: integer;                           { a step }
    timer: word;                               { steps to go }
    dead: byte;
    flying: shortint;
    function travel: word;
    procedure roll;
    procedure draw;
    procedure reset;
  end;
  referee_sprite = object(sprite)
    target: point;
    procedure follow(pA: byte);
  end;
const
  line_text: array[0..66] of string[20] = (#1'on for'#2, 'pass by'#1, #1'makes a pass', #1'throws the ball',
    'kick by'#1, 'long kick from'#1, #1'makes a run', 'poor touch from'#1, 'good ball for'#2,
    'long ball towards'#2, 'high ball towards'#2, 'tackle by'#1, 'dodged by'#1, #1'dives', #1'wins the ball',
    'cross from'#1, 'cross from'#1, 'shot from'#1, 'volley from'#1, 'snap-shot from'#1, 'header from'#1,
    'cleared by'#1, 'headed clear by'#1, 'punted away by'#1, 'headed away by'#1, #1'on the ball',
    #1'hits the post', #1'hits the bar', #1'has the ball', 'saved by'#1, 'blocked by'#1, 'deflected by'#1,
    'headed on by'#1, 'knocked on by'#1, #1'intercepts', #1'collects', #1'beaten', #1'has no chance',
    '**** GOAL **** by'#1, '** OWN GOAL ** by'#1, 'over the bar', 'just wide of post', #1'to take throw in',
    '*** THROW IN ***', #1'to take corner', '*** CORNER ***', #1'to take goal kick', #1'to take penalty',
    #1'to take free kick', #1'to take kick off', #1'BOOKED', #1'SENT OFF', #1'INJURED', 'FOUL by'#1,
    #1'is OFFSIDE', #1'is brought down', '*** GOAL KICK ***', '*** PENALTY ***', '*** FREE KICK ***',
    #1'wins the toss', #1'to shoot', '---- PENALTIES ----', '---- EXTRA TIME ----', '---- FULL TIME ----',
    '---- HALF TIME ----', 'challenge by'#1, '** LINESMAN FLAGS **');
const
  no_offset: point = (x: 0; y: 0);
  off_pitch: point = (x: 11; y: 0);
  tunnel: point = (x: -8; y: 0);
  touchline: point = (x: -9; y: 0);
  goal_mouth: point = (x: 0; y: 38);
  line_letters: char_set = [#1..#2, #16..#17, #36, #48..#57, #65..#90, #128, #155];
  side_base: array[0..1] of byte = (11, 0);
  glyph_mode: byte = 1;
  substitutes_allowed: array[0..1] of byte = (5, 2);
  half_time_file: boolean = false;
  name_column: array[0..1] of byte = (45, 22);
  scorer_column: array[0..1] of byte = (61, 2);
  statistic_column: array[0..1] of byte = (57, 37);
  statistic_colour: array[0..8] of byte = (2, 2, 2, 7, 7, 7, 4, 4, 4);
const
  digit_segment: array[1..7, '0'..'9'] of byte = ((1, 0, 1, 1, 0, 1, 0, 1, 1, 1), (0, 0, 1, 1, 1, 1, 1, 0, 1, 1),
    (1, 0, 1, 1, 0, 1, 1, 0, 1, 0), (1, 0, 0, 0, 1, 1, 1, 0, 1, 1), (1, 0, 1, 0, 0, 0, 1, 0, 1, 0),
    (1, 1, 1, 1, 1, 0, 0, 1, 1, 1), (1, 1, 0, 1, 1, 1, 1, 1, 1, 1));
  segment_place: array[1..7] of word = (0, 160, 320, 0, 160, 4, 164);
  side_letter: array[0..1] of char = 'AH';
  side_arrow: array[0..1] of char = #17#16;
  file_type: array[boolean] of string[4] = ('.HIL', '.SUM');
  packed_06E0: array[0..57] of char = #129#7#1'P'#255#3'Please enter name of file '#0#6':'#255#2' '#0#10#255 +
    #5'. '#0#2#255#2' '#0#3#255#3' '#254#0#26#0;
  lines_to_scroll: array[0..1] of byte = (1, 17);
  line_list_place: array[0..1] of word = (401, 444);
  line_performance: array[0..66] of shortint = (0, -10, -10, 0, 0, -1, 0, -10, 10, 10, 10, -10, 20, 0, 20, 20, 0,
    0, 0, 0, 0, 2, 16, 2, 16, 1, 8, 8, 1, 20, 10, 0, 0, 0, 4, 1, 0, 0, 40, -50, -10, -10, 0, 0, 0, 0, 0, -20, 0, 0,
    -20, -100, 0, 0, -2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, -10, 0);
const
  without_keeper: array[0..1] of byte = (1, 0);
  taker_skill: array[2..5] of byte = (7, 12, 12, 2);
  keeper_skill: array[1..12] of byte = (0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1);
  cross_depth: array[0..1] of byte = (2, 4);
  pass_distance: array[0..1] of byte = (2, 24);
  event_skill: array[1..12] of byte = (11, 4, 12, 12, 7, 6, 6, 1, 2, 2, 4, 0);
  pass_line: array[0..1] of byte = (2, 1);
  long_pass_line: array[0..1] of byte = (7, 6);
  cross_line: array[0..1] of byte = (5, 4);
  half_event: array[0..1] of byte = (6, 8);
  shot_skill: array[0..1] of byte = (11, 4);
  cross_place: array[0..1] of point = ((x: -3; y: 38), (x: 3; y: 38));
  clearance_line: array[0..1] of byte = (15, 16);
  kick_skill: array[0..1] of byte = (4, 2);
  kick_divisor: array[0..1] of byte = (6, 4);
  kick_event: array[0..1] of byte = (11, 10);
  kick_length: array[0..1] of byte = (20, 30);
  start_post: array[0..13] of point = ((x: 0; y: -37), (x: 0; y: -36), (x: 0; y: -35), (x: -6; y: -33),
    (x: 6; y: -33), (x: 0; y: -31), (x: 0; y: -28), (x: -5; y: -27), (x: 5; y: -27), (x: 0; y: -24),
    (x: -7; y: -22), (x: 7; y: -22), (x: 0; y: -21), (x: 0; y: -18));
  group_of_line: array[0..1, 0..1] of byte = ((3, 2), (2, 1));
  near_post_depth: array[0..13] of byte = (0, 5, 7, 5, 5, 14, 16, 15, 15, 17, 18, 18, 19, 14);
  defence_depth: array[0..1, 0..1, 1..4] of byte = (((0, 0, 0, 0), (15, 10, 2, 0)), ((10, 5, 0, 0),
    (45, 25, 5, 0)));
  attack_depth: array[0..1, 1..4] of byte = ((60, 45, 25, 0), (60, 50, 35, 0));
  striker_shot_chance: array[0..1] of byte = (4, 3);
  shot_chance: array[1..13] of byte = (2, 1, 2, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3);
const
  control_skill: array[0..1] of byte = (3, 4);
  hold_skill: array[0..1] of byte = (10, 4);
  control_factor: array[0..1] of byte = (4, 1);
  woodwork_line: array[0..1] of byte = (26, 27);
  woodwork_chance: array[0..1] of byte = (12, 24);
  save_skill_1: array[0..1] of byte = (1, 1);
  save_skill_2: array[0..1] of byte = (12, 12);
  bounce_range: array[0..1] of byte = (4, 8);
  volley_skill: array[0..1] of byte = (3, 9);
  volley_event: array[0..1] of byte = (19, 18);
  volley_chance: array[0..1] of byte = (4, 2);
  save_line: array[0..1] of byte = (31, 33);
  saving_skill: array[0..4] of byte = (10, 11, 4, 12, 12);
const
  kick_off_depth: array[0..13] of byte = (0, 5, 7, 10, 10, 14, 16, 15, 15, 17, 18, 18, 19, 14);
  kick_off_place_1: point = (x: 0; y: -1);
  kick_off_place_2: point = (x: -2; y: -1);
  kick_off_pass: point = (x: -2; y: 0);
  corner_place: array[0..1, 2..11] of point = (((x: -5; y: 32), (x: 5; y: 31), (x: -5; y: 30), (x: 5; y: 29),
    (x: -5; y: 29), (x: 5; y: 26), (x: -4; y: 25), (x: 4; y: 25), (x: -1; y: 25), (x: -2; y: 25)), ((x: -3; y: 9),
    (x: 3; y: 9), (x: -1; y: 15), (x: 2; y: 14), (x: -5; y: 26), (x: 5; y: 28), (x: -3; y: 25), (x: 3; y: 25),
    (x: -5; y: 31), (x: 5; y: 30)));
  penalty_place: point = (x: 0; y: -36);
  penalty_wait: array[1..22] of point = ((x: 2; y: 1), (x: 1; y: 0), (x: 1; y: -1), (x: 2; y: -2), (x: 2; y: -3),
    (x: 1; y: 2), (x: 2; y: 3), (x: 3; y: 0), (x: 3; y: 2), (x: 3; y: -1), (x: 2; y: 2), (x: -2; y: 1),
    (x: -1; y: 0), (x: -1; y: -1), (x: -2; y: -2), (x: -2; y: -3), (x: -1; y: 2), (x: -2; y: 3), (x: -3; y: 0),
    (x: -3; y: 2), (x: -3; y: -1), (x: -2; y: 2));
  notice_time: array[0..1] of word = (400, 1000);
  ball_glyph: array[0..1] of byte = (7, 9);
  pace_glyph: array[0..1] of char = #0#175;
  moving_order: array[1..22] of byte = (22, 11, 1, 12, 6, 17, 2, 13, 21, 10, 18, 7, 3, 20, 9, 14, 5, 16, 4, 15, 8,
    19);
  waiting_time: array[0..1, 1..22] of byte = ((1, 90, 90, 90, 10, 90, 90, 90, 20, 90, 90, 4, 90, 90, 15, 90, 90,
    90, 7, 90, 90, 90), (1, 90, 90, 90, 20, 90, 90, 90, 40, 90, 90, 6, 90, 90, 30, 90, 90, 90, 12, 90, 90, 90));
  line_up_column: array[0..1] of byte = (56, 11);
  line_up_player_column: array[0..1] of byte = (66, 3);
  line_up_formation_column: array[0..1] of byte = (75, 12);
  line_up_name_row: array[0..1] of byte = (4, 2);
  defenders_first: array[0..7] of char = #6#3#7#10#4#8#11#14;
  position_choice: array[0..13, 1..14] of byte = ((11, 13, 12, 12, 9, 8, 7, 6, 5, 4, 4, 3, 2, 2),
    (14, 13, 11, 11, 12, 10, 9, 9, 6, 5, 4, 3, 3, 2), (13, 14, 11, 11, 12, 10, 9, 9, 6, 5, 4, 3, 3, 2),
    (13, 12, 14, 14, 11, 10, 9, 4, 6, 8, 3, 3, 3, 2), (13, 12, 14, 14, 11, 10, 4, 9, 6, 3, 8, 3, 3, 2),
    (9, 8, 10, 10, 14, 13, 12, 12, 7, 4, 4, 3, 3, 2), (9, 8, 10, 10, 13, 14, 12, 12, 7, 4, 4, 3, 3, 2),
    (9, 10, 11, 6, 12, 13, 14, 14, 8, 13, 2, 4, 3, 2), (9, 10, 6, 11, 12, 13, 14, 14, 8, 2, 13, 4, 3, 2),
    (7, 3, 4, 4, 8, 9, 10, 10, 14, 13, 13, 12, 11, 2), (7, 3, 10, 3, 4, 5, 13, 3, 12, 14, 14, 3, 13, 2),
    (8, 3, 3, 10, 5, 6, 3, 13, 12, 14, 14, 4, 13, 2), (8, 11, 6, 6, 3, 4, 5, 5, 13, 3, 3, 14, 13, 2),
    (4, 3, 5, 5, 6, 7, 8, 8, 13, 12, 12, 13, 14, 0));
  bench_choice: bench_table = ((1, 0, 0, 0, 0, 0, 0, 0), (2, 5, 1, 0, 0, 0, 0, 0), (1, 2, 0, 0, 0, 0, 0, 0),
    (3, 1, 4, 3, 0, 0, 0, 0), (3, 1, 3, 4, 0, 0, 0, 0), (7, 1, 3, 4, 7, 8, 6, 5), (4, 7, 8, 5, 6, 0, 0, 0),
    (7, 1, 3, 5, 6, 10, 8, 7), (7, 1, 4, 5, 6, 11, 7, 8), (4, 13, 10, 11, 9, 0, 0, 0), (6, 3, 9, 13, 7, 11, 10, 0),
    (6, 4, 9, 13, 8, 10, 11, 0), (2, 13, 12, 0, 0, 0, 0, 0), (5, 12, 10, 11, 9, 13, 0, 0));
  scoring_slot: array[1..30] of byte = (2, 3, 4, 5, 5, 6, 6, 7, 7, 8, 8, 8, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 10,
    10, 11, 11, 11, 11, 11, 11);
  forward_position: array[0..1] of byte = (13, 12);
  line_code: array[1..5] of byte = (2, 5, 6, 7, 8);
  line_least: array[1..5] of byte = (1, 0, 0, 0, 0);
  role_name: array[1..5] of string[10] = (' CAPTAIN', ' CORNER', 'PENALTY', 'FREE KICK', 'GOAL KICK');
const
  fouling_slot: array[1..30] of byte = (2, 3, 4, 5, 5, 6, 6, 7, 7, 8, 8, 8, 9, 9, 9, 9, 9, 9, 10, 10, 10, 10, 10,
    10, 11, 11, 11, 11, 11, 11);
  first_goal_chance: array[0..1] of byte = (12, 16);
  second_goal_chance: array[0..1] of byte = (90, 120);
  defence_chance: array[0..1] of byte = (33, 10);
  attack_chance: array[0..1] of byte = (60, 30);
  facing_slot: array[2..11] of byte = (11, 10, 9, 8, 7, 6, 5, 4, 3, 2);
  no_change: string[31] = 'cannot alter squad';
  squad_purpose: array[0..1] of byte = (2, 1);
  chosen_list: word = 1;
  list_title_column: array[0..1] of byte = (43, 35);
  list_first_row: array[0..1] of byte = (10, 5);
  list_step: array[0..1] of byte = (7, 2);
  on_off: array[0..1] of string[3] = ('ON', 'OFF');
  menu_row_: array[1..10] of byte = (11, 13, 16, 18, 20, 11, 13, 16, 18, 20);
  menu_column: array[1..10] of byte = (23, 26, 35, 35, 38, 45, 47, 35, 35, 38);
  menu_width_: array[1..10] of byte = (14, 9, 12, 12, 6, 14, 9, 12, 12, 6);
var
  gap_7B6A: array[1..16] of byte;
  saved_stats: stats_table;
  gap_7B92: array[1..16] of byte;
  saved_scorers: scorer_table;
  gap_7C16: array[1..16] of byte;
  picture: ^pitch_picture;
  gap_7C1A: array[1..16] of byte;
  kept_picture: ^pitch_picture;
  gap_7C1E: array[1..16] of byte;
  field: ^pitch_picture;
  gap_7C22: array[1..16] of byte;
  copied_picture: ^pitch_picture;
  gap_7C26: array[1..16] of byte;
  cells: ^cell_list;
  gap_7C2A: array[1..16] of byte;
  match: ^fixture_record;
  gap_7C2E: array[1..16] of byte;
  saved_match: fixture_record;
  gap_7C36: array[1..16] of byte;
  needs_winner: byte;
  gap_7C37: array[1..16] of byte;
  menu_wanted: byte;
  gap_7C38: array[1..16] of byte;
  asked_to_leave: byte;
  gap_7C39: array[1..16] of byte;
  own_goal: byte;
  gap_7C3A: array[1..16] of byte;
  man_of_the_match: word;
  gap_7C3C: array[1..16] of byte;
  kept_pace: byte;
  gap_7C3E: array[1..16] of byte;
  commentary: array[1..200] of line_record;
  gap_80EE: array[1..16] of byte;
  newest_line: word;
  gap_80F0: array[1..16] of byte;
  scorer_count: array[0..1] of byte;
  gap_80F2: array[1..16] of byte;
  lines_of_side: word_pair;
  gap_80F6: array[1..16] of byte;
  half_count: word_pair;
  gap_80FA: array[1..16] of byte;
  exact_pass: byte;
  gap_80FB: array[1..16] of byte;
  keeper_farther: byte;
  gap_80FC: array[1..16] of byte;
  second_is_host: byte;
  gap_80FD: array[1..16] of byte;
  watched: byte;
  gap_80FE: array[1..32] of byte;
  pitch: array[1..22] of footballer;
  gap_82E2: array[1..16] of byte;
  marker: array[0..1] of sprite;
  gap_82EE: array[1..16] of byte;
  referee: referee_sprite;
  gap_82F6: array[1..16] of byte;
  ball: match_ball;
  gap_8304: array[1..16] of byte;
  flag: sprite;
  gap_830A: array[1..16] of byte;
  thrower: byte;
  gap_830B: array[1..16] of byte;
  holder: byte;
  gap_830C: array[1..16] of byte;
  challenger: byte;
  gap_830D: array[1..16] of byte;
  nearest: byte;
  gap_830E: array[1..16] of byte;
  offside_slot: byte;
  gap_830F: array[1..16] of byte;
  nearest_behind: array[0..1] of byte;
  gap_8311: array[1..16] of byte;
  nearest_of_side: array[0..1] of byte;
  gap_8313: array[1..16] of byte;
  landing: point;
  gap_8315: array[1..16] of byte;
  restart_place: point;
  gap_8317: array[1..16] of byte;
  offside_place: point;
  gap_8319: array[1..16] of byte;
  half_length: shortint;
  gap_831A: array[1..16] of byte;
  first_kick_off: shortint;
  gap_831B: array[1..16] of byte;
  minutes_left: word;
  gap_831D: array[1..16] of byte;
  ticks: word;
  gap_831F: array[1..16] of byte;
  minute: word;
  gap_8321: array[1..16] of byte;
  added_time: word;
  gap_8323: array[1..16] of byte;
  taker_ready: byte;
  gap_8324: array[1..16] of byte;
  shootout: shortint;
  gap_8325: array[1..16] of byte;
  in_play: byte;
  gap_8326: array[1..16] of byte;
  half_over: byte;
  gap_8327: array[1..16] of byte;
  ball_event: byte;
  gap_8328: array[1..16] of byte;
  flag_up: byte;
  gap_8329: array[1..16] of byte;
  line_drawn: byte;
  gap_832A: array[1..16] of byte;
  noise: word;
  gap_832C: array[1..16] of byte;
  shootout_goals: side_bytes;
  gap_832E: array[1..16] of byte;
  shirt_colour: array[0..1] of byte;
  gap_8330: array[1..16] of byte;
  keeper_colour: array[0..1] of byte;
  gap_8332: array[1..16] of byte;
  defending: array[0..1] of byte;
  gap_8334: array[1..16] of byte;
  attacking: array[0..1] of byte;
  gap_8336: array[1..16] of byte;
  noise_seed: word;
  gap_8338: array[1..16] of byte;
  foul_draws: array[1..255] of byte;
  gap_8437: array[1..16] of byte;
  foul_draw: word;
  gap_8439: array[1..16] of byte;
  saved_state: state_block;
  gap_8C34: array[1..16] of byte;
  saved_country: array[0..1] of country_record;
  gap_8DB2: array[1..16] of byte;
  kept_country: array[0..1] of country_record;
  gap_8F30: array[1..32] of byte;
  saved_player: array[0..1, 1..20] of player_record;
  gap_9250: array[1..32] of byte;
  kept_player: array[0..1, 1..20] of player_record;
  gap_9570: array[1..16] of byte;
  saved_player_name: array[0..1, 1..20] of string[10];
  gap_9728: array[1..16] of byte;
  kept_player_name: array[0..1, 1..20] of string[10];
  gap_98E0: array[1..16] of byte;
  saved_initial: array[0..1, 1..20] of char;
  gap_9908: array[1..16] of byte;
  kept_initial: array[0..1, 1..20] of char;
  gap_9930: array[1..16] of byte;
  saved_team: array[0..1] of team_record;
  gap_9936: array[1..16] of byte;
  kept_team: array[0..1] of team_record;
  gap_993C: array[1..16] of byte;
  saved_manager_name: array[0..1] of string[12];
  gap_9956: array[1..16] of byte;
  kept_manager_name: array[0..1] of string[12];
  gap_9970: array[1..16] of byte;
  saved_manager_initial: array[0..1] of char;
  gap_9972: array[1..16] of byte;
  kept_manager_initial: array[0..1] of char;
  gap_9974: array[1..16] of byte;
  saved_seed: word;
  gap_9976: array[1..16] of byte;
  group_number: byte;
  gap_9978: array[1..16] of byte;
  taker: taker_table;
  gap_998C: array[1..16] of byte;
  saved_taker: taker_table;
  gap_99A0: array[1..16] of byte;
  file_mark: byte;
  gap_99A2: array[1..16] of byte;
  bench_role: array[0..13] of byte;
  gap_9A3C: array[1..16] of byte;
  saved_competitive: byte;
  gap_9A3D: array[1..16] of byte;
  competitive: shortint;
  gap_9A3E: array[1..16] of byte;
  quick: byte;
  gap_9A3F: array[1..16] of byte;
  result_only: byte;
  gap_9A90: array[1..16] of byte;
  saved_marking: marking_table;
  gap_9AE0: array[1..16] of byte;
  saved_morale: morale_table;
  gap_9B08: array[1..16] of byte;
  morale_before: morale_table;
  gap_9B30: array[1..16] of byte;
  saved_playing: country_pair;
  gap_9B38: array[1..16] of byte;
  saved_substitutes: side_bytes;
  gap_9B3C: array[1..16] of byte;
  goals_scored: side_bytes;
  gap_9B3E: array[1..16] of byte;
  saved_goals: side_bytes;
  gap_9B40: array[1..16] of byte;
  may_substitute: byte;
  gap_9B41: array[1..16] of byte;
  must_answer: byte;
  gap_9B42: array[1..16] of byte;
  saved_answer: byte;
  timer_count: word absolute 0:$46C;          { the clock of the BIOS }
  match_state: state_block absolute commentary;            { everything from here to foul_draw, for replays }
  defenders_text: string[7] absolute defenders_first;

procedure draw_match_summary(p6: byte);
procedure draw_score(var p6: screen_holder);
procedure view_saved_goal;
procedure choose_computer_lineup(p6: word);
procedure credit_silent_match_scorers(var p6: fixture_record);
procedure add_manager_delta(p8: word; p6: integer);
function fixture_confidence_delta(var p8: fixture_record; p6: shortint): integer;
procedure update_fixture_player_state(var p6: fixture_record);
procedure prepare_unplayed_match(var p6: fixture_record);
procedure reset_team_tactics(p6: word);
procedure update_country_match_records(var p6: fixture_record);
function second_team_is_host(var p6: fixture_record): boolean;
procedure quick_result_silent(var p6: fixture_record);
function next_fixture_is_tour(p6: word): boolean;
function on_tour(p6: word): boolean;
procedure select_team_screen(p6: word);
function ask_watch_match(var p6: fixture_record): boolean;
procedure show_updated_group_tables(p8: word; p6: byte);
procedure run_match(var p6: fixture_record);

implementation
uses u16d6, u1771;

procedure assign_start_posts; forward;
function taker_squad_index(p6: shortint; p4: word): word; forward;
procedure dead_ball_corner; forward;
procedure dead_ball_goal_kick_or_free_kick(p6: boolean; p4: byte); forward;
procedure check_substitutions; forward;
procedure watched_foul_sequence(p4: word); forward;
procedure offside; forward;
procedure speaker_noise; forward;
procedure match_tick_loop(p4: byte); forward;
procedure save_pitch_copy_and_unpack(var p4); forward;
procedure draw_setup_screen; forward;
function pitch_slot_of_player(p4: word): word; forward;
procedure update_top_scorers(p6: word; p4: word); forward;
procedure computer_tactic_change(p4: shortint); forward;
procedure update_computer_tactics(p4: boolean); forward;
procedure remove_from_pitch(var p6: squad_array; p4: word); forward;
procedure substitute_player(var pA: squad_array; p8: word; p6: shortint; p4: byte); forward;
procedure wait_or_key(p4: word); forward;
function choose_captain_or_taker(p6: shortint; p4: byte): word; forward;
procedure quick_match_engine; forward;
procedure in_match_menu(p4: byte); forward;

{ 0000 }
procedure draw_shootout_score_numbers;
begin
  if shootout_goals[1] < 255 then
  begin
    unpack_to(packed_5B10, back_screen);
    write_right_attr(7, number_to_string(shootout_goals[1]), 6, 14, back_screen);
    write_at(number_to_string(shootout_goals[0]), 6, 16, back_screen);
  end;
end;

{ 0106 }
procedure draw_match_summary(p6: byte);
var
  v2: word;
  v3: shortint;
  v4: shortint;

  { 006C }
  procedure draw_summary_statistic_bar(var q8: word_pair; q6: word);
  var
    w2: word;
  begin
    if q8[1] + q8[0] = 0 then
      exit;
    w2 := q8[1] * 24 div (q8[1] + q8[0]);
    fill_attr_bytes(back_screen^[q6, 35], shirt_colour[1], w2);
    fill_attr_bytes(back_screen^[q6, w2 + 35], shirt_colour[0], 24 - w2);
  end;
begin
  if p6 <> 0 then
    save_pitch_copy_and_unpack(g_276E)
  else
    save_pitch_copy_and_unpack(g_27A0);
  unpack_to(packed_414A, back_screen);
  draw_score(screen_holder(back_screen));
  if result_only <> 0 then
    unpack_to(packed_1B58, back_screen)
  else
  begin
    draw_shootout_score_numbers;
    if man_of_the_match <> 0 then
    begin
      unpack_to(packed_14C8, back_screen);
      write_at_attr(player_name_colour(man_of_the_match, players^[man_of_the_match].position),
          initials^[man_of_the_match], 22, 43, back_screen);
      write_at(player_names^[man_of_the_match], 22, 45, back_screen);
    end;
    for v4 := 0 to 1 do
      for v3 := 0 to 8 do
        write_right_attr(statistic_colour[v3], number_to_string(match_stats[v4, v3]), byte(v3) + 9,
            statistic_column[v4], back_screen);
    draw_summary_statistic_bar(lines_of_side, 19);
    draw_summary_statistic_bar(half_count, 20);
  end;
  for v4 := 0 to 1 do
  begin
    write_at_attr(shirt_colour[v4], country_names^[playing[v4]], 7, name_column[v4], back_screen);
    for v2 := 1 to 11 do
    begin
      with match_scorers[v4, v2] do
        if player > 0 then
        begin
          draw_player_name(player, v2 + 11, scorer_column[v4]);
          textattr := 4;
          if minute <= 128 then
            write_right(number_to_string(minute), v2 + 11, scorer_column[v4] + 18, back_screen)
          else
          begin
            if squad_slot_of_player(player, playing[v4]) <> 0 then
              write_at('P', v2 + 11, scorer_column[v4] + 14, back_screen)
            else
              write_at('og', v2 + 11, scorer_column[v4] + 13, back_screen);
            write_right(number_to_string(minute - 128), v2 + 11, scorer_column[v4] + 18, back_screen);
          end;
        end;
    end;
  end;
  screen^ := back_screen^;
  if p6 <> 0 then
    read_key;
  key := #0;
end;

{ 0425 }
procedure match_delay(p4: word);
begin
  if game_state^.pace > 0 then
    delay_ms(p4);
end;

{ 0441 }
procedure match_whistle(p4: word);
begin
  if game_state^.pace > 0 then
    play_jingle(p4);
end;

{ 045D }
function is_keeper_slot(p4: word): boolean;
begin
  is_keeper_slot := (p4 = 1) or (p4 = 12);
end;

{ 054C }
procedure draw_big_digits(number: word; colour: word);
var
  digits: string[5];
  place: ^word_list;
  unused_B: byte;

  { 0481 }
  procedure draw_large_digit_vertical_segment(q6: word);
  begin
    place^[q6] := colour + 220;
    place^[q6 + 80] := colour + 219;
  end;

  { 04C9 }
  procedure draw_large_digit_segments(q8: char; q6: word);
  var
    w2: word;
  begin
    for w2 := 1 to 7 do
      if digit_segment[w2, q8] <> 0 then
        if w2 < 4 then
          fill_words(place^[q6 + segment_place[w2] + 1], 4, colour + 223)
        else
          draw_large_digit_vertical_segment(q6 + segment_place[w2]);
  end;
begin
  place := @screen^[1, 1];
  colour := colour * 256;
  unpack_to(packed_613E, screen);
  digits := number_to_string(number);
  if length(digits) = 2 then
    draw_large_digit_segments(digits[1], 69);
  draw_large_digit_segments(digits[length(digits)], 75);
end;

{ 0691 }
procedure update_pitch_player_glyphs;
var
  v2: word;

  { 05C6 }
  function pitch_player_glyph_for_mode: char;
  begin
    case glyph_mode of
      0:
        pitch_player_glyph_for_mode := #1;
      1:
        pitch_player_glyph_for_mode := position_glyph[players^[pitch[v2].player].position];
      2:
        pitch_player_glyph_for_mode := side_arrow[shortint((v2 < 12) xor (minutes_left > half_length))];
      3:
        pitch_player_glyph_for_mode := side_letter[shortint(v2 < 12)];
      4:
        pitch_player_glyph_for_mode := chr((v2 - 1) mod 11 + 47);
    end;
  end;
begin
  for v2 := 1 to 22 do
  begin
    with pitch[v2] do
      if is_keeper_slot(v2) then
        word(look) := keeper_colour[shortint(side)] * 256 + 1
      else
        word(look) := shirt_colour[shortint(side)] * 256 + ord(pitch_player_glyph_for_mode);
  end;
end;

{ 0712 }
procedure draw_score(var p6: screen_holder);
begin
  with p6 do
  begin
    write_right_attr(112, number_to_string(goals_scored[1]), 2, 31, pointer_);
    write_right_attr(112, number_to_string(goals_scored[0]), 4, 31, pointer_);
  end;
end;

{ 07BA }
function save_or_load_goal(p4: shortint): boolean;
var
  v2: boolean;
  unused_4: word;

  { 0776 }
  procedure transfer(var data; size: word);
  begin
    if p4 <> 0 then
      read_file(data, size)
    else if v2 then
      v2 := write_file(data, size);
  end;
begin
  save_or_load_goal := true;
  v2 := true;
  draw_message_line(25, transfer_name[p4] + '...', screen);
  if p4 = 0 then
    file_mark := 254;
  transfer(file_mark, 1);
  if file_mark <> 254 then
  begin
    save_or_load_goal := false;
    dos_error := 254;
  end
  else
  begin
    transfer(half_time_file, 1);
    transfer(man_of_the_match, 2);
    transfer(saved_state[1], $7FB);
    transfer(saved_country[0], 382);
    transfer(saved_player[0, 1], 800);
    transfer(saved_player_name[0, 1], 440);
    transfer(saved_initial[0, 1], 40);
    transfer(saved_team[0], 6);
    transfer(saved_stats[0, 0], 20);
    transfer(saved_scorers[0, 1], 66);
    transfer(saved_match, 8);
    transfer(saved_competitive, 1);
    transfer(saved_marking[0, 1], 80);
    transfer(saved_morale[0, 1], 40);
    transfer(saved_playing[0], 4);
    transfer(saved_substitutes, 2);
    transfer(saved_goals, 2);
    transfer(saved_answer, 1);
    transfer(saved_seed, 2);
    transfer(saved_taker[0, 1], 20);
    transfer(saved_manager_name[0], 26);
    transfer(saved_manager_initial, 2);
    save_or_load_goal := v2;
  end;
end;

{ 0955 }
procedure prompt_goal_file_name(var p4: string80);
begin
  unpack_to(packed_06E0, back_screen);
  write_at_attr(5, file_type[half_time_file], 25, 45, back_screen);
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  edit_string(p4, 80, 36, 45, 25);
end;

{ 09C4 }
function create_or_open_goal_file(p8: byte; var p4: string80): boolean;
var
  v2: boolean;
begin
  prompt_goal_file_name(p4);
  v2 := false;
  if last_key = #27 then
    dos_error := 255
  else if p8 <> 0 then
    v2 := open_file(p4 + file_type[half_time_file])
  else
    v2 := create_file(p4 + file_type[half_time_file]);
  if v2 then
    v2 := save_or_load_goal(p8);
  create_or_open_goal_file := v2;
end;

{ 0A6B }
procedure save_goal_file;
var
  v2: word;
  v4: word;
  v6: word;
  file_name: ^string80;
begin
  with game_state^ do
  begin
    half_time_file := boolean(half_over);
    if half_time_file then
      file_name := @summary_file
    else
      file_name := @goal_file;
    v2 := pos('-', file_name^);
    if (v2 <> 0) and (length(file_name^) > v2) then
    begin
      val(copy(file_name^, v2 + 1, length(file_name^) - v2), v4, v6);
      if v6 = 0 then
        file_name^ := copy(file_name^, 1, v2) + number_to_string(v4 + 1);
    end;
    repeat
    until create_or_open_goal_file(0, file_name^) or not retry_file_error(false);
    close_file;
  end;
end;

{ 0B7C }
function ask_do_you_want(p4: string40): boolean;
begin
  ask_do_you_want := false;
  save_bottom_line;
  draw_message_line(25, 'Do you want ' + p4 + '? (Y/N)', screen);
  wait_or_key(600);
  restore_bottom_line;
  if not key_waiting then
    exit;
  read_key;
  ask_do_you_want := upcase(key) = 'Y';
end;

{ 0C0B }
procedure increase_match_delay;
begin
  with game_state^ do
  begin
    if pace < 5 then
      inc(pace);
    if pace < 2 then
      pace := 2;
  end;
end;

{ 0C65 }
procedure action_replay;
var
  v1: shortint;
  v3: word;
begin
  lineup_changed := 0;
  if (game_state^.replays = 0) or in_match and not ask_do_you_want('an action replay') then
    exit;
  if (game_state^.replays <> 0) and in_match and ask_do_you_want('to save this goal') then
    save_goal_file;
  tactics_locked := 1;
  kept_pace := game_state^.pace;
  increase_match_delay;
  match_state := saved_state;
  playing := saved_playing;
  for v1 := 0 to 1 do
  begin
    countries^[playing[v1]] := saved_country[v1];
    with countries^[playing[v1]] do
    begin
      team_table^[manager] := saved_team[v1];
      manager_names^[manager] := saved_manager_name[v1];
      manager_initials^[manager] := saved_manager_initial[v1];
    end;
    with countries^[playing[v1]] do
      for v3 := 1 to 20 do
      begin
        players^[squad[v3]] := saved_player[v1, v3];
        player_names^[squad[v3]] := saved_player_name[v1, v3];
        initials^[squad[v3]] := saved_initial[v1, v3];
      end;
  end;
  match_stats := saved_stats;
  match_scorers := saved_scorers;
  match^ := saved_match;
  competitive := saved_competitive;
  marking := saved_marking;
  morale_before := saved_morale;
  substitutes := saved_substitutes;
  goals_scored := saved_goals;
  must_answer := saved_answer;
  rng_word_ptr^ := saved_seed;
  taker := saved_taker;
  draw_setup_screen;
  picture^ := field^;
  for v3 := 1 to 22 do
  begin
    with pitch[v3] do
      if word(at) <> word(off_pitch) then
        word(picture^[at.x, at.y]) := byte((look.ch = #1) and (holder = slot)) + word(look);
  end;
  if word(referee.at) <> word(off_pitch) then
    picture^[referee.at.x, referee.at.y] := referee.look;
  for v1 := 0 to 1 do
  begin
    with marker[v1] do
      if word(at) <> word(off_pitch) then
        picture^[at.x, at.y] := look;
  end;
  unpack_to(packed_6130, screen);
  draw_big_digits(minutes_left, 3);
end;

{ 1073 }
procedure kit_colours;
begin
  if monochrome then
  begin
    shirt_colour[1] := 1;
    shirt_colour[0] := 4;
    keeper_colour[1] := 9;
    keeper_colour[0] := 12;
  end
  else
  begin
    shirt_colour[1] := strip[playing[1], 1];
    keeper_colour[1] := strip[playing[1], 3];
    shirt_colour[0] := strip[playing[0], 1];
    keeper_colour[0] := strip[playing[0], 3];
    if shirt_colour[1] = shirt_colour[0] then
      shirt_colour[0] := strip[playing[0], 2]
    else if shirt_colour[1] = keeper_colour[0] then
      keeper_colour[0] := strip[playing[0], 2];
    if shirt_colour[0] = keeper_colour[1] then
      keeper_colour[1] := strip[playing[1], 2];
  end;
end;

{ 112C }
procedure view_saved_goal;
var
  v1: shortint;
  v2: byte;
  v4: word;
  v6: word;
  file_name: ^string80;
begin
  half_time_file := key = #162;
  if half_time_file then
    file_name := @game_state^.summary_file
  else
    file_name := @game_state^.goal_file;
  while not create_or_open_goal_file(1, file_name^) do
    if not retry_file_error(false) then
      exit;
  close_file;
  viewing_file := true;
  v6 := game_state^.turn;
  v2 := game_state^.replays;
  game_state^.replays := 1;
  playing := saved_playing;
  for v1 := 0 to 1 do
  begin
    kept_country[v1] := countries^[playing[v1]];
    with saved_country[v1] do
    begin
      kept_team[v1] := team_table^[manager];
      kept_manager_name[v1] := manager_names^[manager];
      kept_manager_initial[v1] := manager_initials^[manager];
      for v4 := 1 to 20 do
      begin
        kept_player[v1, v4] := players^[squad[v4]];
        kept_player_name[v1, v4] := player_names^[squad[v4]];
        kept_initial[v1, v4] := initials^[squad[v4]];
      end;
    end;
  end;
  in_match := false;
  match := @saved_match;
  action_replay;
  with match^ do
  begin
    needs_winner := byte(kind in decider_kinds);
    own_goal := 0;
    kit_colours;
    may_substitute := 0;
    in_match := true;
    match_begun := true;
    menu_wanted := 0;
    quick := 0;
    asked_to_leave := 0;
    result_only := 0;
    in_match_menu(1);
    if not half_time_file then
    begin
      match_tick_loop(1);
      speaker_off;
      unpack_to(packed_14A6, screen);
      read_key;
    end;
  end;
  for v1 := 0 to 1 do
  begin
    countries^[playing[v1]] := kept_country[v1];
    with saved_country[v1] do
    begin
      team_table^[manager] := kept_team[v1];
      manager_names^[manager] := kept_manager_name[v1];
      manager_initials^[manager] := kept_manager_initial[v1];
      for v4 := 1 to 20 do
      begin
        players^[squad[v4]] := kept_player[v1, v4];
        player_names^[squad[v4]] := kept_player_name[v1, v4];
        initials^[squad[v4]] := kept_initial[v1, v4];
      end;
    end;
  end;
  match_begun := false;
  in_match := false;
  tactics_locked := 0;
  game_state^.turn := v6;
  game_state^.replays := v2;
  viewing_file := false;
  half_time_file := false;
end;

{ 15B9 }
procedure snapshot_match_state;
var
  v1: shortint;
  v3: word;
begin
  saved_state := match_state;
  for v1 := 0 to 1 do
  begin
    with countries^[playing[v1]] do
    begin
      saved_country[v1] := countries^[playing[v1]];
      saved_team[v1] := team_table^[manager];
      saved_manager_name[v1] := manager_names^[manager];
      saved_manager_initial[v1] := manager_initials^[manager];
      for v3 := 1 to 20 do
      begin
        saved_player[v1, v3] := players^[squad[v3]];
        saved_player_name[v1, v3] := player_names^[squad[v3]];
        saved_initial[v1, v3] := initials^[squad[v3]];
      end;
    end;
  end;
  saved_stats := match_stats;
  saved_scorers := match_scorers;
  saved_match := match^;
  saved_competitive := competitive;
  saved_marking := marking;
  saved_morale := morale_before;
  saved_playing := playing;
  saved_substitutes := substitutes;
  saved_goals := goals_scored;
  saved_answer := must_answer;
  saved_seed := rng_word_ptr^;
  saved_taker := taker;
  unpack_to(packed_6120, screen);
end;

{ 1829 }
procedure draw_commentary_ring_line(index: word; row: word; column: word);
var
  line: string[35];
begin
  with commentary[index] do
    if text <> -1 then
    begin
      line := line_text[text];
      if line <> '' then
      begin
        if line[1] = #1 then
        begin
          line[1] := ' ';
          line := player_names^[who] + line;
        end;
        if line[length(line)] = #1 then
        begin
          dec(line[0]);
          line := line + ' ' + player_names^[who];
        end;
        if line[length(line)] = #2 then
        begin
          dec(line[0]);
          line := line + ' ' + player_names^[whom];
        end;
      end;
      if length(line) < 30 then
        fill_bytes(line[length(line) + 1], 30 - length(line), 32);
      line[0] := #30;
      write_at_attr(shirt_colour[side], line, row, column, screen);
      if row <= 4 then
        write_at_attr(shirt_colour[side], line, row, column, spare_screen);
    end;
end;

{ 1A04 }
procedure commentary_screen;
var
  v2: word;
  v4: word;
  v6: word;
  column: word_ptr;
  vB: boolean;
begin
  if newest_line <> 0 then
  begin
    copied_picture^ := picture^;
    column := @g_2E8E;
    column^ := line_list_place[shortint(ball.at.y < 0)];
    v2 := newest_line;
    unpack_to(packed_2E8E, screen);
    unpack_to(packed_3B9A, screen);
    repeat
      v4 := v2;
      for v6 := 17 downto 1 do
      begin
        vB := commentary[v4].text = -1;
        if vB then
          fill_words(screen^[v6 + 6, column^ - 399], column^ - 367 - (column^ - 399) + 1, 32)
        else
        begin
          draw_commentary_ring_line(v4, v6 + 6, column^ - 399);
          add_wrapped(v4, 1, 200, -1);
        end;
      end;
      read_key;
      case key of
        #172, #173:
          if not vB then
            for v6 := 1 to lines_to_scroll[shortint(key = #173)] do
              add_wrapped(v2, 1, 200, -1);
        #177, #178:
          for v6 := 1 to lines_to_scroll[shortint(key = #178)] do
            if v2 <> newest_line then
              add_wrapped(v2, 1, 200, 1);
        #171:
        begin
          while commentary[v2].text <> -1 do
            add_wrapped(v2, 1, 200, -1);
          for v6 := 1 to 17 do
            if v2 <> newest_line then
              add_wrapped(v2, 1, 200, 1);
        end;
        #176:
          v2 := newest_line;
      end;
    until key in [#13, #27];
    picture^ := copied_picture^;
    key := #0;
  end;
end;

{ 1D4A }
function write_commentary_line(pA: shortint; p8: word; p6: word; p4: shortint): boolean;
var
  v3: word;

  { 1C78 }
  function commentary_record_is_new: boolean;
  var
    w3: word;
    w5: word;
  begin
    with commentary[newest_line] do
    begin
      with countries^[playing[pA]] do
      begin
        if p8 = 0 then
          w3 := 0
        else
          w3 := squad[p8];
        if p6 = 0 then
          w5 := 0
        else
          w5 := squad[p6];
        commentary_record_is_new := (p4 <> text) or (w3 <> who) or (w5 <> whom) or (side <> pA);
      end;
    end;
  end;
begin
  write_commentary_line := false;
  if (newest_line = 0) or commentary_record_is_new then
  begin
    inc(lines_of_side[pA]);
    add_wrapped(newest_line, 1, 200, 1);
    with commentary[newest_line] do
    begin
      with countries^[playing[pA]] do
      begin
        text := p4;
        if p8 > 0 then
          who := squad[p8]
        else
          who := 0;
        if p6 > 0 then
          whom := squad[p6]
        else
          whom := 0;
        side := pA;
        v3 := newest_line;
        add_wrapped(v3, 1, 200, 1);
        commentary[v3].text := -1;
        write_commentary_line := true;
      end;
    end;
  end;
end;

{ 1EB5 }
procedure emit_commentary(pA: shortint; p8: word; p6: word; p4: shortint);
var
  v2: integer;

  { 1E53 }
  procedure apply_perf_delta;
  begin
    with pitch[side_base[pA] + p8] do
    begin
      with players^[player] do
        inc(performance, line_performance[p4]);
    end;
  end;
begin
  apply_perf_delta;
  if write_commentary_line(pA, p8, p6, p4) then
  begin
    for v2 := newest_line downto newest_line + (-2) do
      if v2 > 0 then
        draw_commentary_ring_line(v2, 4 - (newest_line - v2), 33);
    cells := pointer(picture);
  end;
end;

{ 1F3C }
function best_leader_available(p4: shortint): word;
var
  v4: word;
  v6: word;
  v8: integer;
begin
  with countries^[playing[p4]] do
  begin
    v8 := -1;
    for v4 := 1 to 11 do
      if not player_unavailable(squad[v4]) and (v8 < player_leadership(squad[v4])) then
      begin
        v6 := squad[v4];
        v8 := player_leadership(v6);
      end;
    best_leader_available := v6;
  end;
end;

{ 1FDD }
procedure pick_marker_by_skill(p8: shortint; p6: word; p4: word);
var
  v2: word;
  v4: word;
begin
  taker[p8, p4] := 0;
  for v2 := without_keeper[shortint(p4 = 5)] + 1 to 11 do
  begin
    v4 := side_base[p8] + v2;
    with pitch[v4] do
      if not player_unavailable(player) and ((taker[p8, p4] = 0) or (skill(p6) > pitch[pitch_slot_of_player(taker[p8,
          p4])].skill(p6))) then
        taker[p8, p4] := player;
  end;
end;

{ 20E3 }
procedure assign_marking_slots;
var
  v1: shortint;
  v2: boolean;
  v4: word;
begin
  for v1 := 0 to 1 do
  begin
    with countries^[playing[v1]] do
    begin
      v2 := is_managed(playing[v1]);
      if not v2 or not match_begun then
      begin
        if not v2 then
          taker[v1, 1] := best_leader_available(v1);
        for v4 := 2 to 5 do
          pick_marker_by_skill(v1, without_keeper[v4], v4);
      end
      else if match_begun and (player_unavailable(taker[v1, 1]) or (taker_squad_index(v1, 1) > 11)) then
        taker[v1, 1] := choose_captain_or_taker(v1, 1);
      for v4 := 1 to 11 do
      begin
        with pitch[side_base[v1] + v4] do
          inc(extra, player_leadership(taker[v1, 1]) * 2);
      end;
    end;
  end;
end;

{ 230C }
procedure resort_pitch_and_bench;
var
  v1: shortint;
  v3: word;
  v5: word;
  v12: array[1..13] of byte;

  { 2218 }
  procedure swap_squad_slots;
  begin
    with countries^[playing[v1]] do
    begin
      swap_bytes(squad[v3], squad[v5], 2);
      swap_bytes(morale_before[v1, v3], morale_before[v1, v5], 1);
      swap_bytes(marking[v1, v3], marking[v1, v5], 2);
    end;
  end;
begin
  for v1 := 0 to 1 do
  begin
    with countries^[playing[v1]] do
    begin
      for v3 := 1 to 11 do
      begin
        with players^[squad[v3]] do
          if player_unavailable(squad[v3]) then
            v12[v3] := 14
          else
            v12[v3] := position;
      end;
      for v5 := 1 to 10 do
        for v3 := v5 + 1 to 11 do
          if v12[v3] < v12[v5] then
          begin
            swap_squad_slots;
            swap_bytes(v12[v3], v12[v5], 1);
            swap_bytes(pitch[side_base[v1] + v3], pitch[side_base[v1] + v5], 22);
            if holder = side_base[v1] + v3 then
              holder := side_base[v1] + v5
            else if holder = side_base[v1] + v5 then
              holder := side_base[v1] + v3;
            if challenger = side_base[v1] + v3 then
              challenger := side_base[v1] + v5
            else if challenger = side_base[v1] + v5 then
              challenger := side_base[v1] + v3;
            if nearest = side_base[v1] + v3 then
              nearest := side_base[v1] + v5
            else if nearest = side_base[v1] + v5 then
              nearest := side_base[v1] + v3;
          end;
      for v3 := side_base[v1] + 1 to side_base[v1] + 11 do
        pitch[v3].bind(v3);
      for v5 := 12 to 19 do
        for v3 := v5 + 1 to 20 do
          if players^[squad[v3]].position < players^[squad[v5]].position then
            swap_squad_slots;
    end;
  end;
  set_marking_words;
  update_pitch_player_glyphs;
  assign_marking_slots;
  assign_start_posts;
  word(pitch[1].offset) := 0;
  word(pitch[12].offset) := 0;
end;

{ 261A }
function draw_table_byte: integer;
begin
  draw_table_byte := foul_draws[foul_draw];
  if foul_draw = 255 then
    foul_draw := 1
  else
    inc(foul_draw);
end;

{ 2648 }
procedure reseed_foul_draws;
var
  v2: word;
  v4: word;
begin
  with game_state^ do
  begin
    v4 := next_fixture;
    rng_word_ptr^ := (years + 1) * v4;
    for v2 := 1 to 255 do
      foul_draws[v2] := random_1_to_n(16) - 1;
    foul_draw := playing[1];
  end;
end;

{ 26A0 }
procedure set_message_word(p4: boolean);
begin
  if p4 then
    word(flag.look) := $EAF
  else
    word(flag.look) := $EAE;
  flag_up := 1;
end;

{ 26C2 }
procedure show_message_8304;
begin
  flag.hide;
  flag_up := 0;
end;

{ 26D7 }
function footballer.tactic(pA: word): boolean;
begin
  if (pA < 5) and test_bit(pA + 4, players^[player].tactics) then
    tactic := test_bit(pA, players^[player].tactics)
  else
    tactic := test_bit(pA, countries^[playing[shortint(side)]].team_tactics);
end;

{ 278A }
function footballer.skill(pA: word): word;
var
  v4: word;
  v6: word;
begin
  with players^[player] do
  begin
    if morale < 32 then
      v4 := morale + 1
    else
      v4 := 0;
    if pA >= 12 then
      inc(v4, 32)
    else
      inc(v4, energy);
    v6 := derived_skill(player, pA);
    if misplaced <> 0 then
      v6 := v6 div 2;
    v4 := v4 * v6 div 256 + v6 div 4;
    if (keeper_skill[pA] <> 0) or (pA = 1) and (ball_event in [3..4]) then
      inc(v4, extra);
    if (slot < 12) and (second_is_host <> 0) then
      inc(v4, v4 div 16);
    skill := v4;
  end;
end;

{ 287C }
function footballer.succeeds(pA: word): boolean;
begin
  succeeds := not random_is_one(skill(pA) div 32 + 1);
end;

{ 28B2 }
function all_players_in_state(p4: byte): boolean;
var
  v3: word;
  v5: word;
begin
  v5 := 0;
  for v3 := 1 to 22 do
  begin
    with pitch[v3] do
      if (state = p4) or (holder = v3) or (challenger = v3) or unavailable then
        inc(v5);
  end;
  all_players_in_state := v5 = 22;
end;

{ 2929 }
procedure fill_pitch_state(p4: byte);
var
  v2: word;
begin
  for v2 := 1 to 22 do
    pitch[v2].state := p4;
end;

{ 2956 }
function footballer.unavailable: boolean;
begin
  unavailable := player_unavailable(player);
end;

{ 2974 }
function footballer.side: boolean;
begin
  side := slot < 12;
end;

{ 2996 }
function ball_holder_is_side0: boolean;
begin
  ball_holder_is_side0 := holder < 12;
end;

{ 29B3 }
function ball_holder_farther_flag: boolean;
begin
  keeper_farther := byte(abs(pitch[holder].at.y) >= abs(pitch[side_base[shortint(not ball_holder_is_side0)] + 1].at.y));
  ball_holder_farther_flag := boolean(keeper_farther);
end;

{ 2A15 }
procedure advance_unavailable_ball_slot;
begin
  if holder > 0 then
    while pitch[holder].unavailable do
      add_wrapped_byte(holder, side_base[shortint(ball_holder_is_side0)] + 2,
          side_base[shortint(ball_holder_is_side0)] + 11, 1);
end;

{ 2A6D }
function second_slot_in_side: word;
begin
  if challenger > 0 then
    second_slot_in_side := pitch[challenger].number
  else
    second_slot_in_side := 0;
end;

{ 2AA3 }
procedure commentary_with_ball_slot(p4: byte);
begin
  emit_commentary(shortint(ball_holder_is_side0), pitch[holder].number, second_slot_in_side, p4);
end;

{ 2AD4 }
procedure commentary_with_both_slots(p4: byte);
begin
  emit_commentary(shortint(challenger < 12), second_slot_in_side, pitch[holder].number, p4);
end;

{ 2B0F }
procedure commentary_plain(p4: byte);
begin
  emit_commentary(1, 0, 0, p4);
end;

{ 2B28 }
procedure footballer.comment(pA: byte);
begin
  emit_commentary(shortint(side), number, 0, pA);
end;

{ 2B51 }
function footballer.on_ball_side: boolean;
begin
  on_ball_side := side = ball_holder_is_side0;
end;

{ 2B7B }
function footballer.energy_chance: boolean;
begin
  energy_chance := random_is_one(33 - players^[player].energy);
end;

{ 2BB1 }
function footballer.number: byte;
begin
  if slot > 11 then
    number := slot - 11
  else
    number := slot;
end;

{ 2BE5 }
function footballer.direction_of_play: shortint;
begin
  direction_of_play := step[shortint(side xor (minutes_left > half_length))];
end;

{ 2C29 }
function footballer.idle: boolean;
begin
  idle := (holder = slot) and (ball.dead = 0);
end;

{ 2C54 }
function footballer.in_own_half: boolean;
begin
  in_own_half := at.y * direction_of_play < 0;
end;

{ 2C86 }
function footballer.mirrored(pA: point): word;
begin
  pA.y := pA.y * direction_of_play;
  pA.x := pA.x * direction_of_play;
  mirrored := word(pA);
end;

{ 2CC5 }
function footballer.at_target: boolean;
begin
  at_target := word(at) = word(target);
end;

{ 2CEC }
function footballer.at_ball: boolean;
begin
  at_ball := word(at) = word(ball.at);
end;

{ 2D10 }
function footballer.ball_ahead_by(pA: word): boolean;
begin
  ball_ahead_by := ball.at.y * direction_of_play > pA + at.y * direction_of_play;
end;

{ 2D6D }
function footballer.ahead_of_ball_by(pA: word): boolean;
begin
  ahead_of_ball_by := pA + ball.at.y * direction_of_play < at.y * direction_of_play;
end;

{ 2DCA }
function on_pitch(place: point): boolean;
begin
  on_pitch := (abs(place.x) <= 8) and (abs(place.y) <= 37);
end;

{ 2E00 }
function on_pitch_wide(place: point): boolean;
begin
  on_pitch_wide := (abs(place.x) <= 9) and (abs(place.y) <= 39);
end;

{ 2E36 }
function footballer.in_own_goal_area(pA: point): boolean;
begin
  in_own_goal_area := (pA.y * direction_of_play < 0) and (abs(pA.y) >= 33) and (abs(pA.x) <= 2);
end;

{ 2E82 }
function in_penalty_strip(p4: point): boolean;
begin
  in_penalty_strip := (abs(p4.y) >= 25) and (abs(p4.x) <= 5);
end;

{ 2EB8 }
function footballer.in_own_goal_strip(pA: point): boolean;
begin
  in_own_goal_strip := (pA.y * direction_of_play < 0) and in_penalty_strip(pA);
end;

{ 2EF0 }
function footballer.in_other_goal_strip(pA: point): boolean;
begin
  in_other_goal_strip := (pA.y * direction_of_play > 0) and in_penalty_strip(pA);
end;

{ 2F28 }
function footballer.in_attack_zone: boolean;
begin
  in_attack_zone := not in_own_half and (abs(at.y) >= players^[player].position + 12)
      and (abs(at.x) <= cross_depth[shortint(abs(at.y) > 28)]);
end;

{ 2FB1 }
procedure find_nearest_to_ball;
var
  v1: shortint;
  v3: word;
  v5: word;
  v7: word;
  v9: word;
begin
  for v1 := 0 to 1 do
  begin
    nearest_of_side[v1] := 0;
    nearest_behind[v1] := 0;
    v5 := 100;
    v7 := 100;
    for v3 := 2 to 11 do
    begin
      with pitch[side_base[v1] + v3] do
        if not unavailable and (holder <> slot) and (state <> 13) then
        begin
          v9 := abs(at.y - ball.at.y) + abs(at.x - ball.at.x);
          if v9 < v5 then
          begin
            nearest_of_side[v1] := slot;
            v5 := v9;
          end;
          if (at.y * direction_of_play < ball.at.y * direction_of_play) and (v9 < v7) then
          begin
            nearest_behind[v1] := slot;
            v7 := v9;
          end;
        end;
    end;
  end;
end;

{ 30EA }
function footballer.slot_of_mate(pA: word): word;
begin
  slot_of_mate := side_base[shortint(side)] + pA;
end;

{ 3111 }
function footballer.pass_target: word;
var
  v4: word;
  v6: word;
  v8: word;
  vA: word;
  vB: shortint;
begin
  vB := shortint(tactic(3) or in_own_half and not is_keeper_slot(slot));
  vA := pass_distance[vB] + draw_table_byte;
  v6 := slot;
  for v4 := slot_of_mate(11) downto slot_of_mate(2) do
    if (slot <> v4) and not pitch[v4].unavailable and not pitch[v4].ball_ahead_by(10) and (pitch[v4].state <> 13) then
    begin
      v8 := vA;
      vA := abs(pitch[v4].at.y - at.y) + abs(pitch[v4].at.x - at.x);
      if ((vA > v8) = boolean(vB)) and ((slot = v6) or random_coin_flip) then
        v6 := pitch[v4].slot
      else
        vA := v8;
    end;
  if slot = v6 then
    for v4 := slot_of_mate(2) to slot_of_mate(11) do
      if (slot <> v4) and not pitch[v4].unavailable then
        v6 := pitch[v4].slot;
  pass_target := v6;
end;

{ 3323 }
procedure footballer.pass;
begin
  move_ball_to(pass_target);
end;

{ 34C1 }
procedure footballer.launch_ball(pC: word; pA: word);
var
  v2: point;
  unused_6: array[1..4] of byte;

  { 333F }
  procedure mark_offside_candidate;
  var
    w2: word;
  begin
    if in_play = 0 then
      in_play := 1
    else
      for w2 := slot_of_mate(1) to slot_of_mate(11) do
        if (pitch[w2].slot <> slot) and (offside_slot = 0) and (pitch[w2].slot <> thrower)
            and (abs(pitch[w2].at.y) > abs(marker[shortint(not ball_holder_is_side0)].at.y))
            and ((pitch[w2].at.y > 0) = (pitch[w2].direction_of_play > 0)) and (pitch[w2].timer = 0) then
        begin
          offside_slot := w2;
          offside_place := pitch[w2].at;
          line_drawn := 0;
          exit;
        end;
  end;
begin
  direction := 5;
  word(v2) := pC;
  ball.dead := 1;
  holder := slot;
  dec(v2.x, ball.at.x);
  dec(v2.y, ball.at.y);
  ball.dx := 0;
  ball.dy := 0;
  if abs(v2.x) > abs(v2.y) then
  begin
    ball.dx := step[shortint(v2.x > 0)];
    ball.timer := abs(v2.x);
    if abs(v2.y) >= abs(v2.x) div 2 then
    begin
      ball.dy := step[shortint(v2.y > 0)];
      inc(ball.timer, abs(v2.y));
    end;
  end
  else
  begin
    ball.dy := step[shortint(v2.y > 0)];
    ball.timer := abs(v2.y);
    if (abs(v2.x) > 0) and (abs(v2.x) >= abs(v2.y) div 2) then
    begin
      ball.dx := step[shortint(v2.x > 0)];
      inc(ball.timer, abs(v2.x));
      if abs(v2.y) >= abs(v2.x) div 2 then
        ball.dy := ball.dy * 2;
    end;
  end;
  if pA = 6 then
    if ball.timer > 20 then
      pA := 7
    else if is_keeper_slot(slot) and in_own_goal_strip(ball.at) then
      pA := 8;
  ball_event := pA;
  if pA in [1..2] then
    ball.timer := max(ball.timer + 5, (extra + skill(event_skill[pA])) div 3)
  else if pA in [3..4] then
    ball.timer := max(ball.timer + 5, skill(event_skill[pA]) div 3)
  else if (pA <> 8) and (ball.timer > 1) and (holder <> challenger) and not succeeds(event_skill[pA]) then
  begin
    challenger := 0;
    if not is_keeper_slot(slot) then
      if random_coin_flip or (taker_ready <> 0) then
        dec(ball.timer, random_1_to_n(ball.timer div 2))
      else if ball.dx = 0 then
      begin
        ball.dx := step[shortint(random_coin_flip)];
        inc(ball.dy, step[shortint(ball.dy > 0)]);
      end
      else if abs(ball.dy) = 1 then
        ball.dy := 0
      else
        ball.dy := step[shortint(random_coin_flip)];
  end;
  taker_ready := 0;
  ball.timer := max(2, ball.timer div (abs(ball.dx) + abs(ball.dy)));
  landing := ball.at;
  inc(landing.y, ball.dy * ball.timer);
  inc(landing.x, ball.dx * ball.timer);
  beep(10, 1);
  mark_offside_candidate;
  nearest := challenger;
end;

{ 384C }
procedure footballer.move_ball_to(pA: word);
var
  v2: point;
  unused_4: array[1..2] of byte;
begin
  if offside_slot > 0 then
    offside
  else
  begin
    v2 := pitch[pA].at;
    if not pitch[pA].in_own_goal_strip(v2) then
    begin
      if slot = pA then
      begin
        inc(v2.y, direction_of_play * (draw_table_byte + 1) div 2);
        ball.flying := 0;
      end
      else if abs(v2.y) < 25 then
        inc(v2.y, direction_of_play * random_1_to_n(players^[pitch[pA].player].position) div 4);
      pitch[pA].state := 5;
      challenger := pA;
      if exact_pass <> 0 then
        launch_ball(word(v2), 11)
      else
        launch_ball(word(v2), 6);
      v2 := landing;
      if (slot = pA) and (ball.dy <> 0) and random_is_one(3) then
      begin
        if ball.timer > 2 then
          ball.timer := ball.timer div 3;
        v2 := ball.at;
        ball.dx := step[shortint(random_coin_flip)];
        inc(ball.dy, step[shortint(ball.dy > 0)]);
        inc(v2.y, ball.dy * ball.timer);
        inc(v2.x, ball.dx * ball.timer);
        if not on_pitch(v2) and succeeds(10) then
          if abs(v2.x) > 8 then
            ball.dx := 0
          else
            inc(ball.dy, step[shortint(ball.dy < 0)]);
        v2 := ball.at;
        inc(v2.y, ball.dy * ball.timer);
        inc(v2.x, ball.dx * ball.timer);
      end;
      ball.flying := shortint((ball.travel > 20) or (challenger <> holder) and (ball.travel > 10) and random_coin_flip);
      if exact_pass = 0 then
        if challenger = 0 then
          commentary_with_ball_slot(pass_line[shortint(random_coin_flip)])
        else if challenger = holder then
          commentary_with_ball_slot(long_pass_line[shortint(on_pitch(v2))])
        else if ball_event = 8 then
          commentary_with_ball_slot(3)
        else if ball.flying <> 0 then
        begin
          commentary_with_ball_slot(10);
          challenger := 0;
        end
        else if ball_event = 7 then
        begin
          commentary_with_ball_slot(9);
          challenger := 0;
        end
        else
          commentary_with_ball_slot(8);
    end;
  end;
end;

{ 3B15 }
procedure footballer.long_ball;
var
  v2: point;
begin
  v2 := ball.at;
  inc(v2.y, direction_of_play * max(30, random_1_to_n(skill(2) div 4)));
  challenger := 255;
  launch_ball(word(v2), 10);
  ball.flying := 1;
  commentary_with_ball_slot(cross_line[shortint(challenger = 0)]);
  challenger := 0;
end;

{ 3B9E }
procedure footballer.throw_to(pA: word);
begin
  challenger := pA;
  launch_ball(word(pitch[pA].at), half_event[shortint(in_own_half)]);
  commentary_with_ball_slot(3);
  ball.flying := shortint(random_coin_flip);
  begin_chase;
end;

{ 3BEE }
procedure footballer.pass_or_long_ball;
begin
  if offside_slot > 0 then
    offside
  else if random_coin_flip then
    long_ball
  else
    pass;
end;

{ 3C20 }
procedure count_on_target(p4: shortint);
begin
  if half_over = 0 then
    inc(match_stats[p4, 4]);
end;

{ 3C3F }
procedure footballer.shoot(pC: byte; pA: word);
begin
  challenger := 0;
  if pA <> 2 then
    inc(ball.at.x, byte(random_coin_flip) - byte(random_coin_flip));
  keeper_farther := byte((shootout = 0) and (succeeds(shot_skill[shortint(pA = 2)]) or random_is_one(4)
      or ball_holder_farther_flag));
  launch_ball(mirrored(goal_mouth), pA);
  commentary_with_ball_slot(pC);
  if half_over = 0 then
    inc(match_stats[shortint(side), 3]);
  ball.flying := shortint((pA = 2) or random_coin_flip and (pA = 4) or random_is_one(3));
end;

{ 3D38 }
procedure find_cross_target(var p6: point; p4: word);
var
  v2: word;
begin
  for v2 := side_base[shortint(ball_holder_is_side0)] + 2 to side_base[shortint(ball_holder_is_side0)] + 11 do
  begin
    with pitch[v2] do
      if (slot <> p4) and (players^[player].position in [2, 12]) and not player_unavailable(player)
          and in_other_goal_strip(at) then
      begin
        p6 := at;
        exit;
      end;
  end;
end;

{ 3DF6 }
procedure footballer.cross;
var
  v2: point;
begin
  word(v2) := 0;
  find_cross_target(v2, slot);
  if word(v2) = 0 then
  begin
    v2.x := step[shortint(at.x < 0)] * (draw_table_byte div 4 + 4);
    v2.y := step[shortint(at.y > 0)] * (random_1_to_n(10) + 24);
  end;
  challenger := 255;
  launch_ball(word(v2), 5);
  commentary_with_ball_slot(clearance_line[shortint(challenger = 0)]);
  challenger := 0;
  ball.flying := shortint(not random_is_one(8));
  begin_chase;
end;

{ 3EC5 }
procedure footballer.take_shot(pA: byte);
begin
  shoot(pA, 1);
end;

{ 3EDF }
procedure footballer.take_header;
begin
  shoot(20, 2);
end;

{ 3EF8 }
procedure footballer.long_kick(pA: word);
var
  v2: point;
  v3: shortint;
begin
  challenger := 0;
  v2 := ball.at;
  v3 := shortint(pA = 9);
  inc(v2.y, direction_of_play * max(kick_length[v3], random_1_to_n(skill(kick_skill[v3]) div kick_divisor[v3])));
  launch_ball(word(v2), kick_event[v3]);
  ball.flying := 1;
  if v3 <> 0 then
    commentary_with_ball_slot(23)
  else
    commentary_with_ball_slot(24);
end;

{ 3FAD }
procedure footballer.clear_ball(pA: word);
var
  v2: point;
begin
  if random_coin_flip or is_keeper_slot(slot) then
  begin
    v2.x := step[shortint(at.x > 0)] * 12;
    v2.y := step[shortint(at.y > 0)] * random_1_to_n(40);
  end
  else
  begin
    v2.x := step[shortint(at.x > 0)] * (random_1_to_n(8) + 2);
    v2.y := step[shortint(at.y > 0)] * 50;
  end;
  launch_ball(word(v2), pA);
  ball.flying := 1;
  if pA = 11 then
    commentary_with_ball_slot(22)
  else
    commentary_with_ball_slot(21);
end;

{ 408E }
procedure footballer.choose_clearance;
begin
  if random_coin_flip then
    clear_ball(11)
  else
    long_kick(11);
end;

{ 40BC }
function holder_in_advanced_central_strip: boolean;
begin
  with pitch[holder] do
    holder_in_advanced_central_strip := not in_own_half and (abs(at.y) > abs(marker[shortint(not
        ball_holder_is_side0)].at.y)) and (abs(at.y) < 35) and (abs(at.x) < 4);
end;

{ 4151 }
function keeper_clearance_if_in_strip: boolean;
begin
  with pitch[holder] do
  begin
    keeper_clearance_if_in_strip := false;
    if in_own_goal_strip(at) then
    begin
      clear_ball(9);
      keeper_clearance_if_in_strip := true;
    end;
  end;
end;

{ 419C }
procedure assign_start_posts;
var
  v1: shortint;
  v3: word;
  v5: word;
begin
  v5 := side_base[v1] + 1;
  for v1 := 0 to 1 do
    for v3 := side_base[v1] + 1 to side_base[v1] + 11 do
    begin
      with pitch[v3] do
      begin
        post := start_post[players^[player].position];
        if (side_base[v1] + 1 < v3) and (word(pitch[v5].post) = word(post)) then
          if abs(post.x) > 4 then
          begin
            dec(post.x, step[shortint(post.x > 0)] * 3);
            dec(pitch[v5].post.y, 3);
          end
          else
          begin
            inc(post.x, 3);
            dec(pitch[v5].post.x, 3);
          end;
        v5 := v3;
      end;
    end;
end;

{ 42CB }
function footballer.line: word;
begin
  with players^[player] do
    if position = 0 then
      line := 4
    else
      line := group_of_line[shortint(position > 4), shortint((position > 11) or tactic(1) and on_ball_side)];
end;

{ 4354 }
procedure footballer.go_to_post;
begin
  case players^[player].position of
    0:
      offset.x := 0;
    13:
      if state = 9 then
        offset.x := random_1_to_n(5) - 3
      else
        offset.x := random_1_to_n(15) - 8;
  else
    offset.x := random_1_to_n(5) - 3;
  end;
  if offset.y < 2 then
    dec(offset.x, post.x div 2);
  target.y := post.y + offset.y;
  target.x := post.x + offset.x;
  word(target) := mirrored(target);
end;

{ 4438 }
function footballer.near_post(pA: point): boolean;
var
  v3: point;
begin
  v3 := post;
  if state <> 9 then
    inc(v3.y, near_post_depth[players^[player].position]);
  near_post := (abs(pA.x - v3.x) < 4) and (abs(pA.y - v3.y * direction_of_play) < 9);
end;

{ 44C1 }
function footballer.near_player(pA: point): boolean;
begin
  near_player := (state <> 13) and (holder <> slot) and (abs(pA.x - at.x) < 4)
      and (abs(pA.y - at.y * direction_of_play) < 6);
end;

{ 474D }
procedure footballer.adjust_depth;
var
  unused_2: array[1..2] of byte;

  { 4532 }
  function depth_step_attack: shortint;
  begin
    depth_step_attack := 0;
    if offset.y < attack_depth[shortint(tactic(7)), line] then
      case line of
        1:
          depth_step_attack := shortint(ball_ahead_by(0) or tactic(1) or random_coin_flip);
        2:
          depth_step_attack := shortint(ball_ahead_by(0) or tactic(1));
        3:
          depth_step_attack := shortint(ball_ahead_by(30) or tactic(7));
      end;
  end;

  { 4649 }
  function depth_step_defend: shortint;
  begin
    depth_step_defend := 0;
    if offset.y > defence_depth[shortint(tactic(5)), shortint(tactic(6)), line] then
      case line of
        1:
          depth_step_defend := shortint(ahead_of_ball_by(15));
        2:
          depth_step_defend := shortint(ahead_of_ball_by(0));
        3:
          depth_step_defend := shortint(not ball_ahead_by(10) or (number = 2) or (players^[player].position = 1));
      end;
  end;
begin
  if on_ball_side and ((players^[player].position > 4) or ball_ahead_by(0)) then
    inc(offset.y, depth_step_attack)
  else
  begin
    dec(offset.y, depth_step_defend);
    if number = 2 then
      offset.x := -post.x;
  end;
end;

{ 4A28 }
procedure footballer.follow_opponent;
var
  v2: point;
  v4: word;

  { 47C5 }
  function choose_marking_target: boolean;
  var
    w3: word;
    w5: word;
    w7: word;
    w8: shortint;
  begin
    with countries^[playing[shortint(ball_holder_is_side0)]] do
    begin
      choose_marking_target := false;
      w8 := shortint(ball_holder_is_side0);
      w7 := marking[shortint(w8 = 0), slot - side_base[shortint(w8 = 0)]];
      if w7 = 0 then
      begin
        w3 := 2;
        while w3 < 12 do
        begin
          if not player_unavailable(squad[w3]) and near_post(pitch[side_base[w8] + w3].at) then
            w7 := squad[w3];
          inc(w3);
        end;
      end;
      if w7 <> 0 then
      begin
        w3 := 2;
        while w3 < 12 do
        begin
          if (squad[w3] = w7) and not player_unavailable(squad[w3]) then
          begin
            v4 := side_base[w8] + w3;
            v2 := pitch[v4].at;
            if pitch[v4].in_own_half then
              exit;
            w5 := 1;
            if pitch[v4].skill(8) > skill(5) then
              inc(w5, (pitch[v4].skill(8) - skill(5)) div 16);
            dec(v2.y, direction_of_play * random_1_to_n(w5));
            choose_marking_target := true;
            exit;
          end
          else
            inc(w3);
        end;
        marking[shortint(w8 = 0), slot - side_base[shortint(w8 = 0)]] := 0;
      end;
    end;
  end;
begin
  with players^[player] do
    if on_ball_side then
    begin
      if energy_chance or (position = 1) and not ball_ahead_by(10) then
        go_to_post;
    end
    else
    begin
      go_to_post;
      if is_keeper_slot(slot) then
      begin
        if (in_play <> 0) and (in_own_goal_area(ball.at) or tactic(1) and holder_in_advanced_central_strip) then
          target := ball.at;
      end
      else if choose_marking_target and ((in_play <> 0) or (holder <> v4)) and (energy > random_1_to_n(6))
          and (tactic(5) or (v2.y * direction_of_play < 0)) then
        target := v2;
    end;
end;

{ 4B64 }
procedure footballer.choose_destination;
begin
  if is_keeper_slot(slot) then
    word(target) := mirrored(post)
  else
  begin
    if (state = 9) or (state = 11) and (ball.at.y * direction_of_play > 20) then
    begin
      if on_ball_side then
      begin
        if players^[player].position in [1, 3..5] then
          offset.y := abs(post.y) + draw_table_byte
        else
          offset.y := 38 - post.y - draw_table_byte;
      end
      else
        offset.y := -38 - post.y + draw_table_byte;
    end
    else if on_ball_side then
    begin
      offset.y := max(20, attack_depth[shortint(tactic(7)), line]);
      if ahead_of_ball_by(40) then
        offset.y := -direction_of_play;
    end
    else
    begin
      offset.y := defence_depth[shortint(tactic(5)), shortint(tactic(6)), line];
      clamp_shortint(offset.y, 0, min(42, abs(ball.at.y) * 2));
    end;
    follow_opponent;
  end;
end;

{ 4D3F }
procedure footballer.begin_chase;
begin
  if is_keeper_slot(slot) and not in_own_goal_strip(at) then
    exit;
  state := 13;
  target := at;
  timer := draw_table_byte + 4;
  if is_keeper_slot(slot) then
    inc(timer, 10);
end;

{ 4DA9 }
function footballer.would_foul: boolean;
begin
  would_foul := (random_is_one(18 - player_hardness(player)) or tactic(4))
      and (random_1_to_n(player_hardness(player)) > random_1_to_n(player_hardness(pitch[holder].player)));
end;

{ 57AC }
procedure footballer.play;
var
  unused_2: array[1..2] of byte;

  { 4E28 }
  procedure holder_action_choice;
  begin
    with players^[player] do
      if (at.y * direction_of_play > draw_table_byte + 24) and (abs(at.x) > 3) then
        cross
      else if (at.y * direction_of_play < -8) or (draw_table_byte = 1) then
        pass
      else
        case position of
          3, 4:
            if tactic(1) then
              move_ball_to(slot)
            else
              pass;
          7, 8:
            if tactic(1) and not random_is_one(3) then
              move_ball_to(slot)
            else
              pass;
          10, 11:
            move_ball_to(slot);
          13, 12:
            if random_is_one(striker_shot_chance[shortint(position = 12)]) then
              pass
            else
              move_ball_to(slot);
        else
          pass;
        end;
  end;

  { 5049 }
  function energy_chance_branch: boolean;
  var
    unused_4: array[1..3] of byte;

    { 500C }
    function defending_keeper_in_state13: boolean;
    begin
      defending_keeper_in_state13 := pitch[side_base[shortint(not ball_holder_is_side0)] + 1].state = 13;
    end;
  begin
    if idle then
    begin
      energy_chance_branch := true;
      adjust_depth;
      if is_keeper_slot(slot) then
      begin
        if abs(at.y) = 26 then
          pass_or_long_ball
        else if abs(target.y) <> 26 then
        begin
          target.y := direction_of_play * (-26);
          target.x := random_1_to_n(9) + (-5);
        end;
      end
      else
      begin
        go_to_post;
        if holder_in_advanced_central_strip then
        begin
          word(target) := mirrored(goal_mouth);
          if defending_keeper_in_state13 or (abs(at.x) < 2) and (at.y * direction_of_play > draw_table_byte + 20) then
            if ball.flying <> 0 then
              take_header
            else
              take_shot(17);
          if ball.flying <> 0 then
            ball.flying := 0;
        end
        else if in_attack_zone and ((ball.flying <> 0) or defending_keeper_in_state13
            or random_is_one(shot_chance[players^[player].position])) then
        begin
          if ball.flying <> 0 then
          begin
            if in_other_goal_strip(at) then
              take_header
            else if random_is_one(shot_chance[players^[player].position]) then
              take_shot(18);
          end
          else
            take_shot(17);
          if ball.flying <> 0 then
            ball.flying := 0;
        end
        else if at.y * direction_of_play < -20 then
        begin
          if random_is_one(4) then
            long_kick(9)
          else
            holder_action_choice;
        end
        else if tactic(2) and random_coin_flip or random_is_one(players^[player].energy div 2) then
          holder_action_choice;
      end;
    end
    else
      energy_chance_branch := false;
  end;

  { 533B }
  function pass_receiver_destination: boolean;
  begin
    if slot = challenger then
    begin
      pass_receiver_destination := true;
      if is_keeper_slot(slot) or (ball.timer < 10) then
        target := ball.at
      else
        target := landing;
    end
    else
      pass_receiver_destination := false;
  end;

  { 5565 }
  function challenge_duel: boolean;

    { 539F }
    procedure foul_outcome_line;
    begin
      if not is_keeper_slot(holder) then
      begin
        pitch[holder].begin_chase;
        if ball.flying = 0 then
          beep(100, 5);
        if (ball.flying = 0) and (random_coin_flip or succeeds(3)) then
        begin
          take_possession;
          commentary_with_ball_slot(14);
        end
        else if (ball.flying <> 0) and in_own_goal_strip(ball.at) then
          choose_clearance
        else
        begin
          deflect;
          commentary_with_ball_slot(14);
          commentary_with_ball_slot(33);
        end;
      end;
    end;

    { 5474 }
    function tackle_roll: boolean;
    begin
      tackle_roll := false;
      if random_1_to_n(skill(control_skill[ball.flying]) * control_factor[shortint((ball.flying <> 0)
          or not in_own_half)]) > random_1_to_n(pitch[holder].skill(hold_skill[ball.flying])) then
      begin
        foul_outcome_line;
        tackle_roll := true;
      end;
    end;

    { 5513 }
    function challenge_foul_gate: boolean;
    begin
      challenge_foul_gate := false;
      if would_foul then
      begin
        if random_coin_flip then
          watched_foul_sequence(slot)
        else
          foul_outcome_line;
        challenge_foul_gate := true;
      end;
    end;
  begin
    challenge_duel := false;
    if (in_play = 0) or not at_ball and (word(pitch[holder].at) <> word(at)) or on_ball_side or (ball.dead <> 0)
        or is_keeper_slot(holder) or in_attack_zone or (at.y * direction_of_play > 0) and not succeeds(3) then
      exit;
    challenge_duel := true;
    if offside_slot > 0 then
      offside
    else if is_keeper_slot(slot) then
      duel
    else
    begin
      if ball.flying <> 0 then
        comment(65)
      else
        comment(11);
      if not tackle_roll and not challenge_foul_gate and not keeper_clearance_if_in_strip
          and not is_keeper_slot(holder) then
      begin
        begin_chase;
        if ball.flying = 0 then
          commentary_with_ball_slot(12)
        else
          inc(players^[player].performance, 10);
      end;
    end;
  end;

  { 56D9 }
  function offside_call: boolean;
  begin
    offside_call := false;
    if offside_slot > 0 then
    begin
      set_message_word(pitch[offside_slot].direction_of_play < 0);
      if line_drawn = 0 then
        commentary_plain(66);
      line_drawn := 1;
    end;
  end;

  { 5729 }
  function chase_ball_gate: boolean;
  begin
    chase_ball_gate := not is_keeper_slot(slot) and not on_ball_side and in_own_goal_strip(ball.at)
        and (in_other_goal_strip(at) or not tactic(6));
  end;
begin
  if offside_call or energy_chance_branch or pass_receiver_destination or challenge_duel then
    exit;
  if is_keeper_slot(holder) and (ball.dead = 0) then
    choose_destination
  else
  begin
    if (ball_event = 5) and (ball.timer > 0) then
      target := ball.at
    else if (in_play <> 0) and ((challenger = 0) or (number = 2) or (players^[player].position = 1))
        and ((ball.dead <> 0) or not on_ball_side) and (chase_ball_gate or (nearest_of_side[shortint(side)] = slot)
        or (nearest_behind[shortint(side)] = slot) or (challenger = 0) and near_player(ball.at)) then
      target := ball.at
    else
      follow_opponent;
    adjust_depth;
    if ball.dead <> 0 then
      meet_ball;
  end;
end;

{ 58E1 }
procedure footballer.chase;
begin
  if is_keeper_slot(slot) and (ball.dead <> 0) and (ball.timer = 0) then
    state := 5
  else if timer > 0 then
    dec(timer)
  else
    state := 5;
  target := at;
end;

{ 59B3 }
function check_woodwork: boolean;

  { 593B }
  procedure woodwork_bounce(q6: byte);
  begin
    if random_is_one(woodwork_chance[shootout]) then
    begin
      if (ball_event = 5) or (q6 = 27) and random_coin_flip then
        exit;
      ball.dy := -ball.dy;
      ball.dx := -ball.dx;
      ball.timer := max(1, ball.timer div 4);
      commentary_with_ball_slot(q6);
      check_woodwork := true;
      shootout := 0;
    end;
  end;
begin
  if (in_play <> 0) or (shootout <> 0) then
  begin
    check_woodwork := false;
    if is_keeper_slot(holder) or (ball.timer = 0) then
      exit;
    if (abs(ball.at.y) = 37) and (abs(ball.at.x) <= 1) then
      woodwork_bounce(woodwork_line[shortint((abs(ball.at.x) = 0) or random_is_one(4))]);
  end;
end;

{ 5B36 }
procedure footballer.duel;
var
  v2: word;
  v4: word;
  v6: word;
  v7: byte;

  { 5A33 }
  procedure saved_line(q6: byte);
  begin
    holder := slot;
    commentary_with_ball_slot(q6);
    if half_over = 0 then
      inc(match_stats[shortint(side), 5])
    else
      holder := v2;
    shootout := 0;
    if half_over = 0 then
      ball_event := 0;
  end;

  { 5A8E }
  procedure write_save_line;
  begin
    if half_over <> 0 then
      ball.timer := 0
    else
      take_possession;
    saved_line(29);
    if in_own_goal_strip(at) then
      begin_chase
    else
      clear_ball(9);
  end;
begin
  if (in_play <> 0) or (shootout <> 0) then
    if not on_ball_side then
    begin
      v2 := holder;
      if ball.dead = 0 then
      begin
        if not in_own_goal_strip(at) then
          v7 := 11
        else if ball.flying <> 0 then
          v7 := 65
        else
          v7 := 13;
        comment(v7);
        if (ball.flying <> 0) and (random_1_to_n(skill(1) * 2) > random_1_to_n(pitch[holder].skill(4)))
            or (ball.flying = 0) and (random_1_to_n(byte(v7 <> 11) + skill(1) * 1) >
            random_1_to_n(pitch[holder].skill(10))) then
          write_save_line
        else if would_foul then
        begin
          if random_coin_flip then
            watched_foul_sequence(slot)
          else
            write_save_line;
        end
        else
        begin
          if ball.flying = 0 then
            commentary_with_ball_slot(12);
          begin_chase;
        end;
      end
      else
      begin
        if shootout <> 0 then
          v4 := 1
        else
          v4 := save_skill_1[shortint(ball_event in [5..7])];
        if shootout = 0 then
          v6 := 0
        else if not random_is_one(3) then
          exit
        else
          v6 := pitch[holder].skill(save_skill_2[shortint(ball_event = 4)]) div 2;
        if not in_own_goal_strip(at) then
          clear_ball(9)
        else if (ball.timer = 0) or (random_1_to_n(skill(v4)) > v6 + random_1_to_n(ball.travel * 4)) then
        begin
          if (half_over = 0) and (ball_event in [1..4]) then
            count_on_target(shortint(ball_holder_is_side0));
          case random_1_to_n(4) of
            1:
            begin
              ball.dy := -ball.dy;
              ball.dx := -ball.dx;
              ball.timer := max(1, ball.timer div 4);
              saved_line(30);
            end;
            2:
            begin
              ball.dx := step[shortint(random_coin_flip)];
              ball.timer := max(1, ball.timer div 4);
              saved_line(31);
            end;
          else
            write_save_line;
          end;
        end;
      end;
    end
    else if half_over = 0 then
    begin
      take_possession;
      commentary_with_ball_slot(28);
    end;
end;

{ 5E41 }
procedure footballer.deflect;
var
  v2: point;
  v4: word;
  part: array[1..2] of shortint absolute v2;
begin
  v2 := at;
  for v4 := 1 to 2 do
    inc(part[v4], step[shortint(random_coin_flip)] * (random_1_to_n(bounce_range[ball.flying]) + 2));
  take_possession;
  launch_ball(word(v2), 6);
end;

{ 5EAB }
procedure footballer.loose_ball;
begin
  take_possession;
  commentary_with_ball_slot(32);
  find_nearest_to_ball;
  exact_pass := 1;
  move_ball_to(nearest_of_side[shortint(ball_holder_is_side0)]);
  exact_pass := 0;
end;

{ 6188 }
procedure footballer.meet_ball;
var
  v1: boolean;

  { 5F8A }
  procedure react_off_ball;

    { 5F06 }
    procedure deflection;
    var
      x1: byte;
      x2: shortint;
    begin
      x1 := ball.flying;
      x2 := shortint(on_ball_side);
      if (x1 <> 0) and not (ball_event in [1..4]) then
        loose_ball
      else
      begin
        deflect;
        if x1 <> 0 then
          commentary_with_ball_slot(32)
        else
          commentary_with_ball_slot(save_line[x2]);
        ball.flying := shortint(random_coin_flip);
      end;
    end;
  begin
    if (on_ball_side or not is_keeper_slot(holder) or (ball.timer <= 0)) and ((in_play <> 0) or (shootout <> 0)) then
    begin
      v1 := ball.travel > 10;
      if ball.flying <> 0 then
      begin
        if not v1 and succeeds(4) then
          if in_own_goal_strip(ball.at) then
            choose_clearance
          else if in_other_goal_strip(ball.at) then
            take_header
          else
            deflection;
      end
      else if v1 then
      begin
        if succeeds(3) then
          deflection;
      end
      else if not v1 and in_attack_zone and succeeds(9) and random_is_one(volley_chance[shortint(on_ball_side)]) then
        take_shot(volley_event[shortint(on_ball_side)])
      else if (ball.timer = 0) or succeeds(volley_skill[shortint(on_ball_side)]) then
      begin
        if on_ball_side then
        begin
          if holder = slot then
            comment(25)
          else
            comment(35);
        end
        else
          comment(34);
        take_possession;
      end;
    end;
  end;
begin
  if (quick = 0) and (state <> 13) and at_ball then
    if is_keeper_slot(slot) then
      duel
    else if (half_over = 0) and (challenger = 0) and (holder <> slot) then
      react_off_ball;
end;

{ 61EC }
procedure restart_kick_off;
begin
  in_play := 0;
  check_substitutions;
  if own_goal <> 0 then
    holder := side_base[shortint(ball_holder_is_side0)] + 10
  else
    holder := side_base[shortint(not ball_holder_is_side0)] + 10;
  own_goal := 0;
  advance_unavailable_ball_slot;
  fill_pitch_state(1);
end;

{ 6240 }
procedure footballer.wait_for_kick_off;
begin
  if own_goal <> 0 then
    restart_kick_off
  else if slot <> holder then
  begin
    if goals_scored[shortint(ball_holder_is_side0)] >= goals_scored[shortint(not ball_holder_is_side0)] then
      target := pitch[holder].at
    else
      go_to_post;
  end
  else if at_target or random_is_one(16) then
    if target.y <> direction_of_play * 5 then
      target.y := direction_of_play * 5
    else if abs(target.x) <> 6 then
      target.x := step[shortint(target.x < 0)] * 6
    else
      restart_kick_off;
end;

{ 6337 }
procedure repick_kickoff_keeper;
begin
  if is_keeper_slot(holder) then
  begin
    with pitch[holder] do
    begin
      word(target) := mirrored(post);
      holder := random_1_to_n(10) + 1 + side_base[shortint(ball_holder_is_side0)];
      advance_unavailable_ball_slot;
    end;
  end;
  with pitch[holder] do
    if quick <> 0 then
      target := at
    else if random_coin_flip then
    begin
      target.y := direction_of_play * (random_1_to_n(25) + 10);
      target.x := step[shortint(random_coin_flip)] * 7;
    end
    else
    begin
      target.y := direction_of_play * 36;
      target.x := step[shortint(random_coin_flip)] * random_1_to_n(5);
    end;
end;

{ 6443 }
procedure record_goal(p8: shortint; p6: word; p4: word);
var
  v1: shortint;
begin
  with pitch[p6] do
  begin
    if own_goal <> 0 then
      commentary_with_ball_slot(39)
    else
    begin
      commentary_with_ball_slot(38);
      inc(players^[player].goals);
      if fixture_kind_in_result_set(match^) then
        update_top_scorers(player, countries^[playing[p8]].group);
    end;
    change_form(step[shortint(own_goal = 0)], 1);
    v1 := p8;
    if own_goal <> 0 then
      p8 := shortint(p8 = 0);
    if scorer_count[p8] < 11 then
      inc(scorer_count[p8]);
    with match_scorers[p8, scorer_count[p8]] do
    begin
      player := countries^[playing[v1]].squad[number];
      minute := p4;
      if (shootout <> 0) or (own_goal <> 0) then
        inc(minute, 128);
      if own_goal = 0 then
        count_on_target(p8);
    end;
  end;
end;

{ 65A4 }
procedure reset_pitch_states;
var
  v2: word;
begin
  for v2 := 1 to 22 do
  begin
    with pitch[v2] do
      if on_ball_side and not is_keeper_slot(v2) then
        state := 6
      else
        state := 0;
  end;
  repick_kickoff_keeper;
end;

{ 65FE }
procedure after_goal;
var
  v2: word;
  v3: shortint;
begin
  in_play := 1;
  match_whistle(4);
  for v2 := 1 to 22 do
    pitch[v2].target := pitch[v2].at;
  v3 := own_goal;
  if half_over = 0 then
  begin
    reset_pitch_states;
    update_computer_tactics(v3 = 0);
    for v2 := 1 to 22 do
    begin
      with pitch[v2] do
        if not unavailable then
          if own_goal = 0 then
            change_form(step[shortint(on_ball_side)], 0)
          else
            change_form(step[shortint(not on_ball_side)], 0);
    end;
  end;
  noise := byte(goals_scored[v3] >= goals_scored[shortint(v3 = 0)]) * 50 + 50
      + byte(goals_scored[v3] > goals_scored[shortint(v3 = 0)]) * 50;
  if quick <> 0 then
    lineup_changed := 1;
end;

{ 690C }
procedure penalty_contest;
var
  unused_4: array[1..4] of byte;

  { 6755 }
  procedure ball_over_goal_line;
  begin
    ball.at.y := step[shortint(ball.at.y > 0)] * 39;
    if ball.at.x = 0 then
      commentary_with_ball_slot(40)
    else
      commentary_with_ball_slot(41);
    noise := 20;
    if offside_slot = 0 then
      dead_ball_goal_kick_or_free_kick(not ball_holder_is_side0, 0)
    else
      offside;
  end;

  { 67B6 }
  procedure goal_scored;
  var
    unused_2: array[1..2] of byte;
    w3: shortint;
    w4: byte;
  begin
    clamp_shortint(ball.at.y, -38, 38);
    clamp_shortint(ball.at.x, -1, 1);
    if own_goal <> 0 then
      w3 := shortint(not ball_holder_is_side0)
    else
      w3 := shortint(ball_holder_is_side0);
    if own_goal <> 0 then
      w4 := 39
    else
      w4 := 38;
    with pitch[side_base[shortint(w3 = 0)] + 1] do
    begin
      if random_coin_flip then
        comment(36)
      else
        comment(37);
      inc(goals_scored[w3]);
      draw_score(screen_holder(screen));
      if half_over <> 0 then
        commentary_with_ball_slot(w4)
      else if offside_slot = 0 then
        record_goal(shortint(pitch[holder].side), holder, minute)
      else
      begin
        commentary_with_ball_slot(w4);
        dec(goals_scored[w3]);
        offside;
        draw_score(screen_holder(screen));
        exit;
      end;
      after_goal;
      if tactics_locked = 0 then
        menu_wanted := 1
      else
      begin
        tactics_locked := 0;
        game_state^.pace := kept_pace;
      end;
    end;
  end;
begin
  if ball_event > 4 then
    ball_over_goal_line
  else if (own_goal <> 0) or (keeper_farther <> 0) or (ball_event in [3..4])
      and (random_1_to_n(pitch[holder].skill(saving_skill[ball_event])) > random_1_to_n(32)) then
    goal_scored
  else
    ball_over_goal_line;
  shootout := 0;
  keeper_farther := 0;
end;

{ 698E }
procedure ball_out_at_goal_line;
begin
  if is_keeper_slot(holder) or random_coin_flip then
    dead_ball_corner
  else
  begin
    ball_event := 0;
    own_goal := 1;
    penalty_contest;
  end;
end;

{ 69BD }
procedure footballer.line_up_for_kick_off;
begin
  target := post;
  offset.y := kick_off_depth[players^[player].position];
  inc(target.y, offset.y);
  word(target) := mirrored(target);
  if slot = side_base[shortint(ball_holder_is_side0)] + 11 then
    word(target) := mirrored(kick_off_place_2);
  if holder = slot then
    word(target) := mirrored(kick_off_place_1);
  if (half_over = 0) and at_target then
    if holder = slot then
    begin
      state := 2;
      ball.dead := 0;
      commentary_with_ball_slot(49);
    end
    else
      state := 0;
end;

{ 6AAD }
procedure footballer.kick_off;
begin
  if all_players_in_state(0) then
  begin
    lineup_changed := 1;
    challenger := 0;
    taker_ready := 0;
    launch_ball(mirrored(kick_off_pass), 6);
    fill_pitch_state(5);
    match_whistle(2);
  end;
end;

{ 6AF7 }
procedure footballer.walk_off;
begin
  if (word(at) <> word(touchline)) and (word(at) <> word(off_pitch)) then
    target := tunnel
  else
    target := at;
  if at_target then
  begin
    state := 4;
    at := touchline;
    target := at;
    advance;
  end;
end;

{ 6B65 }
function taker_squad_index(p6: shortint; p4: word): word;
var
  v4: word;
begin
  with countries^[playing[p6]] do
  begin
    v4 := 1;
    while (v4 < 12) and (squad[v4] <> taker[p6, p4]) do
      inc(v4);
    taker_squad_index := v4;
  end;
end;

{ 6BF1 }
procedure restart_setup(p6: word; p4: byte);
begin
  holder := p6;
  advance_unavailable_ball_slot;
  challenger := 0;
  nearest := 0;
  ball.dead := 1;
  ball.timer := 0;
  fill_pitch_state(p4);
  if p4 in [7..11] then
    lineup_changed := 1;
  with pitch[holder] do
  begin
    case p4 of
      10:
      begin
        restart_place.x := 0;
        restart_place.y := direction_of_play * 28;
      end;
      9:
      begin
        restart_place.x := step[shortint(ball.at.x > 0)] * 8;
        restart_place.y := step[shortint(ball.at.y > 0)] * 36;
      end;
      11:
        restart_place := ball.at;
      8:
      begin
        restart_place.x := step[shortint(ball.at.x > 0)] * 2;
        restart_place.y := direction_of_play * (-33);
      end;
      7:
      begin
        restart_place.x := step[shortint(ball.at.x > 0)] * 8;
        restart_place.y := ball.at.y;
      end;
    else
      restart_place := at;
    end;
    target := restart_place;
    ball.at := restart_place;
    timer := draw_table_byte + 10 + byte(in_attack_zone) * 10;
  end;
end;

{ 6D4E }
procedure pick_dead_ball_taker(p8: shortint; p6: word; p4: byte);
var
  v2: word;
begin
  if is_managed(playing[p8]) then
    taker[p8, p6] := choose_captain_or_taker(p8, p6)
  else
    pick_marker_by_skill(p8, without_keeper[p6], p6);
  v2 := taker_squad_index(p8, p6);
  if v2 < 12 then
    v2 := side_base[p8] + v2
  else
    v2 := nearest_of_side[p8];
  restart_setup(v2, p4);
end;

{ 6DEA }
procedure restart_line_and_count(p6: shortint; p4: byte);
begin
  commentary_with_ball_slot(p4);
  inc(match_stats[shortint(ball_holder_is_side0), p6]);
end;

{ 6E11 }
procedure dead_ball_throw_in;
begin
  if half_over = 0 then
  begin
    offside_slot := 0;
    check_substitutions;
    restart_setup(nearest_of_side[shortint(not ball_holder_is_side0)], 7);
    commentary_with_ball_slot(43);
    set_message_word(pitch[holder].direction_of_play > 0);
  end;
end;

{ 6E6E }
procedure dead_ball_corner;
begin
  if half_over = 0 then
  begin
    offside_slot := 0;
    check_substitutions;
    pick_dead_ball_taker(shortint(not ball_holder_is_side0), 2, 9);
    thrower := holder;
    restart_line_and_count(0, 45);
    set_message_word(pitch[holder].direction_of_play > 0);
  end;
end;

{ 6ECF }
procedure dead_ball_penalty;
begin
  offside_slot := 0;
  match_whistle(2);
  check_substitutions;
  pick_dead_ball_taker(shortint(ball_holder_is_side0), 3, 10);
  restart_line_and_count(2, 57);
  shootout := 1;
end;

{ 6F01 }
procedure dead_ball_goal_kick_or_free_kick(p6: boolean; p4: byte);
begin
  if half_over = 0 then
  begin
    offside_slot := 0;
    check_substitutions;
    pick_dead_ball_taker(shortint(p6), 5, 8);
    if p4 <> 0 then
      restart_line_and_count(1, 58)
    else
      commentary_with_ball_slot(56);
  end;
end;

{ 6F3E }
procedure dead_ball_free_kick(p4: shortint);
begin
  offside_slot := 0;
  check_substitutions;
  if (ball.at.y * pitch[side_base[p4] + 1].direction_of_play >= 18) and (abs(ball.at.x) <= 4) then
    pick_dead_ball_taker(p4, 4, 11)
  else
    restart_setup(nearest_of_side[p4], 11);
  restart_line_and_count(1, 58);
end;

{ 6FB6 }
procedure foul_restart;
begin
  if pitch[holder].in_own_goal_area(ball.at) then
    dead_ball_goal_kick_or_free_kick(ball_holder_is_side0, 1)
  else
    dead_ball_free_kick(shortint(ball_holder_is_side0));
end;

{ 7069 }
procedure footballer.throw_in;

  { 6FEE }
  procedure throw_in_taker;
  begin
    if at_target then
      if taker_ready <> 0 then
      begin
        throw_to(nearest_of_side[shortint(side)]);
        fill_pitch_state(5);
      end
      else if timer > 0 then
        dec(timer)
      else
      begin
        ball.dead := 0;
        commentary_with_ball_slot(42);
        taker_ready := 1;
        show_message_8304;
      end;
  end;
begin
  if slot = holder then
    throw_in_taker
  else if nearest_of_side[shortint(side)] = slot then
  begin
    target.x := ball.at.x div 2 + byte(random_coin_flip) - byte(random_coin_flip);
    target.y := ball.at.y + random_1_to_n(4) * direction_of_play;
  end
  else
    choose_destination;
end;

{ 715A }
procedure footballer.take_corner;

  { 70F6 }
  procedure corner_taker;
  begin
    if at_target then
      if taker_ready <> 0 then
      begin
        cross;
        fill_pitch_state(5);
      end
      else if timer > 0 then
        dec(timer)
      else
      begin
        ball.dead := 0;
        commentary_with_ball_slot(44);
        taker_ready := 1;
        show_message_8304;
      end;
  end;
begin
  if slot = holder then
    corner_taker
  else
    choose_destination;
end;

{ 7287 }
procedure footballer.take_goal_kick;

  { 717F }
  function goal_area_clear: boolean;
  var
    w3: word;
    w4: byte;
  begin
    w4 := 1;
    for w3 := 1 to 22 do
      if not is_keeper_slot(w3) and (holder <> w3) and pitch[holder].in_own_goal_strip(pitch[w3].at) then
        w4 := 0;
    goal_area_clear := boolean(w4);
  end;

  { 71E8 }
  procedure goal_kick_taker;
  begin
    if at_target then
      if word(at) = word(restart_place) then
      begin
        if taker_ready <> 0 then
        begin
          long_ball;
          fill_pitch_state(5);
        end
        else if goal_area_clear then
        begin
          target.y := direction_of_play * (-37);
          commentary_with_ball_slot(46);
          taker_ready := 1;
        end;
      end
      else
      begin
        challenger := slot;
        nearest := 0;
        target := restart_place;
      end;
  end;
begin
  if slot = holder then
    goal_kick_taker
  else if is_keeper_slot(slot) then
    go_to_post
  else if pitch[holder].in_own_goal_strip(at) then
    target.y := 0
  else
    choose_destination;
end;

{ 73BA }
procedure footballer.take_penalty;

  { 72F2 }
  procedure penalty_taker_step;
  begin
    if at_target then
      if word(at) = word(restart_place) then
      begin
        if taker_ready <> 0 then
        begin
          shoot(17, 3);
          fill_pitch_state(5);
        end
        else if all_players_in_state(0) then
        begin
          target.y := direction_of_play * 24;
          if half_over <> 0 then
            commentary_with_ball_slot(60)
          else
            commentary_with_ball_slot(47);
          taker_ready := 1;
        end;
      end
      else
      begin
        match_delay(game_state^.pace * 40);
        challenger := slot;
        nearest := 0;
        target := restart_place;
      end;
  end;
begin
  if slot = holder then
    penalty_taker_step
  else
  begin
    if half_over = 0 then
    begin
      if is_keeper_slot(slot) then
        word(target) := mirrored(penalty_place)
      else
      begin
        target := corner_place[shortint(on_ball_side), number];
        target.y := target.y * pitch[holder].direction_of_play;
      end;
    end
    else if not on_ball_side and is_keeper_slot(slot) then
      word(target) := mirrored(penalty_place)
    else
      target := penalty_wait[slot];
    if at_target then
      state := 0;
  end;
end;

{ 7621 }
procedure footballer.take_free_kick;
var
  v1: shortint;
  v2: shortint;
  v3: shortint;
  v4: shortint;

  { 74C2 }
  procedure free_kick_taker;
  var
    w2: word;
  begin
    if at_target then
      if taker_ready <> 0 then
      begin
        if abs(pitch[side_base[shortint(not ball_holder_is_side0)] + 1].at.y) <> 37 then
          exit;
        w2 := players^[player].position;
        players^[player].position := 1;
        if random_coin_flip and in_attack_zone then
        begin
          players^[player].position := w2;
          shoot(17, 4);
        end
        else
        begin
          players^[player].position := w2;
          pass;
        end;
        fill_pitch_state(5);
      end
      else if timer > 0 then
        dec(timer)
      else
      begin
        ball.dead := 0;
        commentary_with_ball_slot(48);
        taker_ready := 1;
      end;
  end;
begin
  if slot = holder then
    free_kick_taker
  else if not on_ball_side and (restart_place.y * pitch[holder].direction_of_play > 0)
      and (abs(restart_place.y) - abs(restart_place.x) > 10) and (number in [7..11]) then
  begin
    if abs(restart_place.y) < 26 then
    begin
      if restart_place.x > 0 then
        v4 := 1
      else
        v4 := -1;
      if abs(restart_place.x) > 4 then
        v3 := pitch[holder].direction_of_play
      else
        v3 := 0;
      v2 := restart_place.x div 2 - v4 * 2;
      v1 := restart_place.y + pitch[holder].direction_of_play * 5 - v3 * 2;
    end
    else
    begin
      v4 := 0;
      v3 := 1;
      v2 := restart_place.x + step[shortint(restart_place.x < 0)] * 3;
      v1 := ((abs(restart_place.y) + (-26)) div 2 + 28) * step[shortint(restart_place.y < 0)];
    end;
    target.y := v1 + v3 * (number - 7);
    target.x := v2 + v4 * (number - 7);
    if at_target then
      state := 0;
  end
  else
  begin
    choose_destination;
    if not on_ball_side then
    begin
      while abs(target.y) - abs(restart_place.y) < 4 do
        inc(target.y, pitch[holder].direction_of_play);
      if target.x = restart_place.x then
        inc(target.x, step[shortint(random_coin_flip)]);
    end;
  end;
end;

{ 7881 }
procedure walk_player_off(p4: word);
var
  v2: word;
  v3: byte;
  v4: byte;
begin
  with pitch[p4] do
    if word(at) <> word(off_pitch) then
    begin
      ball.dead := 1;
      state := 12;
      target := tunnel;
      v3 := in_play;
      in_play := 0;
      v4 := must_answer;
      must_answer := 0;
      if quick = 0 then
        repeat
          update;
          for v2 := 1 to 22 do
          begin
            speaker_noise;
            if key_waiting then
              read_key;
            if game_state^.pace = 0 then
              delay_ms(2)
            else if game_state^.pace = 1 then
              delay_ms(1);
            pitch[v2].advance;
          end;
        until (quick <> 0) or at_target;
      must_answer := v4;
      in_play := v3;
      at := off_pitch;
      if quick = 0 then
        advance;
      state := 0;
    end;
end;

{ 798D }
procedure footballer.book;
begin
  with players^[player] do
  begin
    commentary_with_both_slots(50);
    flag.place_flag($EFE, referee.at);
    match_delay(game_state^.pace * 200);
    flag.hide;
    include_bit(5, status);
    inc(match_stats[shortint(side), 7]);
    if added_time < 5 then
      inc(added_time);
    if not is_managed(players^[player].country) then
      force_tactic4_off(player);
  end;
end;

{ 7A43 }
function side_may_lose_a_player(p4: shortint): boolean;
var
  v3: word;
  v5: word;
begin
  if is_managed(playing[p4]) then
    side_may_lose_a_player := match_stats[p4, 9] + match_stats[p4, 8] < 3
  else
  begin
    v5 := 0;
    for v3 := 1 to 20 do
    begin
      with countries^[playing[p4]] do
        if not player_unavailable(squad[v3]) then
          inc(v5);
    end;
    side_may_lose_a_player := (v5 > 11) and (match_stats[p4, 9] + match_stats[p4, 8] < 3);
  end;
end;

{ 7B24 }
procedure mark_sent_off(p6: shortint; p4: word);
begin
  with players^[p4] do
  begin
    include_bit(6, status);
    exclude_bit(5, status);
    inc(match_stats[p6, 8]);
  end;
end;

{ 7B77 }
procedure footballer.send_off;
var
  v2: word;
begin
  with players^[player] do
    if side_may_lose_a_player(shortint(side)) then
    begin
      commentary_with_both_slots(51);
      flag.place_flag($CFE, referee.at);
      mark_sent_off(shortint(side), player);
      walk_player_off(slot);
      if added_time < 5 then
        inc(added_time);
      flag.hide;
      change_form(-2, 1);
      for v2 := 1 to 11 do
      begin
        with pitch[side_base[shortint(not side)] + v2] do
          if not unavailable then
            change_form(2, 0);
      end;
      with players^[player] do
        if not is_managed(country) then
          remove_from_pitch(countries^[country].squad, slot)
        else if position = 0 then
          may_substitute := 1;
    end;
end;

{ 7CC5 }
procedure footballer.change_form(pC: integer; pA: byte);
begin
  with players^[player] do
  begin
    pC := morale + pC;
    clamp_integer(pC, 1, 255);
    morale := pC;
    if pA <> 0 then
      morale_before[shortint(side), number] := min(morale, 32);
  end;
end;

{ 7D56 }
procedure footballer.injure;
begin
  if unavailable or not side_may_lose_a_player(shortint(side)) then
    exit;
  comment(52);
  players^[player].energy := 0;
  walk_player_off(slot);
  change_form(-2, 1);
  if added_time < 5 then
    inc(added_time);
  inc(match_stats[shortint(side), 9]);
  with players^[player] do
    if not is_managed(country) then
      substitute_player(countries^[country].squad, slot, shortint(side), 1)
    else if (position = 0) or (substitutes[shortint(side)] > 0) then
      may_substitute := 1;
end;

{ 7E60 }
procedure foul_whistle(p4: byte);
var
  v2: word;
begin
  in_play := 0;
  match_whistle(4);
  for v2 := 1 to 10 do
  begin
    pitch[holder].advance;
    match_delay(game_state^.pace * 4);
    pitch[challenger].advance;
    match_delay(game_state^.pace * 4);
    referee.follow(p4);
  end;
  show_message_8304;
  thrower := 0;
end;

{ 7EEF }
procedure foul_dispatch;
begin
  with pitch[challenger] do
  begin
    if draw_table_byte < 4 then
    begin
      if test_bit(5, players^[player].status) then
        send_off
      else
        book;
    end
    else if random_is_one(32) then
      send_off;
    if draw_table_byte = 1 then
      if player_hardness(pitch[holder].player) > player_hardness(pitch[challenger].player) then
        pitch[challenger].injure
      else
        pitch[holder].injure;
  end;
end;

{ 7FCF }
procedure timed_notice(p6: shortint; p4: shortint);
begin
  save_bottom_line;
  if p6 = 0 then
    unpack_to(packed_5B30, back_screen)
  else
  begin
    unpack_to(packed_5B66, back_screen);
    draw_country_name(playing[p4], 25, 1);
  end;
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  wait_or_key(notice_time[p6]);
  if key_waiting then
    read_key
  else
    last_key := #27;
  restore_bottom_line;
end;

{ 8062 }
procedure check_substitutions;
var
  v1: shortint;
  v3: word;
  v4: boolean;
begin
  for v1 := 0 to 1 do
    if is_managed(playing[v1]) then
    begin
      v4 := player_unavailable(pitch[side_base[v1] + 1].player);
      if (may_substitute <> 0) and (v4 or (minutes_left + added_time > 0) and (substitutes[v1] > 0)) then
      begin
        if substitutes[v1] > 0 then
          must_answer := 1;
        speaker_off;
        timed_notice(shortint(v4), v1);
        if (last_key <> #27) or v4 then
          in_match_menu(1);
        must_answer := 0;
      end;
    end
    else if substitutes[v1] > 0 then
      for v3 := 11 downto 1 do
      begin
        with pitch[side_base[v1] + v3] do
        begin
          with players^[player] do
            if not test_bit(6, status) and (energy > 0) and (minutes_left > 1) and (v3 > 1) and (minutes_left < 35)
                and (performance < 90 - minutes_left) then
            begin
              substitute_player(countries^[playing[v1]].squad, slot, v1, 0);
              if substitutes[v1] = 0 then
                v3 := 1;
            end;
        end;
      end;
end;

{ 8206 }
procedure watched_foul_sequence(p4: word);
var
  v1: boolean;
begin
  challenger := p4;
  nearest := p4;
  with pitch[challenger] do
    if not in_own_goal_strip(at) or not random_coin_flip then
    begin
      commentary_with_ball_slot(55);
      commentary_with_both_slots(53);
      foul_whistle(1);
      inc(match_stats[shortint(challenger < 12), 6]);
      v1 := pitch[challenger].in_own_goal_strip(ball.at);
      foul_dispatch;
      if v1 then
      begin
        if not is_managed(players^[pitch[challenger].player].country) then
          force_tactic4_off(pitch[challenger].player);
        dead_ball_penalty;
      end
      else
        foul_restart;
    end;
end;

{ 82EB }
procedure offside;
begin
  challenger := offside_slot;
  nearest := 0;
  commentary_with_both_slots(54);
  set_message_word(pitch[challenger].direction_of_play < 0);
  foul_whistle(0);
  ball.at := offside_place;
  holder := challenger + step[shortint(challenger < 12)] * 11;
  find_nearest_to_ball;
  foul_restart;
end;

{ 835F }
function match_ball.travel: word;
begin
  travel := timer * (abs(dy) + abs(dx));
end;

{ 83A2 }
procedure match_ball.roll;
var
  next: point;
  unused_4: array[1..2] of byte;
begin
  next := at;
  inc(next.x, dx);
  inc(next.y, dy);
  if timer > 0 then
    dec(timer);
  flying := shortint((flying <> 0) and (travel > 2));
  if on_pitch_wide(next) then
    at := next;
  draw;
  if not on_pitch(at) then
  begin
    match_whistle(2);
    if (offside_slot > 0) and ((abs(at.x) > 1) or (at.y * pitch[holder].direction_of_play < 0)) then
      offside
    else
    begin
      challenger := 0;
      thrower := 0;
      nearest := 0;
      in_play := 0;
      if abs(at.x) <= 1 then
      begin
        if at.y * pitch[holder].direction_of_play < 0 then
          ball_out_at_goal_line
        else
          penalty_contest;
      end
      else if abs(at.y) < 38 then
        dead_ball_throw_in
      else if at.y * pitch[holder].direction_of_play < 0 then
        dead_ball_corner
      else
        dead_ball_goal_kick_or_free_kick(not ball_holder_is_side0, 0);
      timer := 0;
      ball_event := 0;
    end;
  end;
end;

{ 8537 }
procedure footballer.advance;
begin
  if (word(was) <> word(off_pitch)) and (word(was) <> word(at)) then
    picture^[was.x, was.y] := field^[was.x, was.y];
  was := at;
  if word(at) <> word(off_pitch) then
    word(picture^[at.x, at.y]) := byte((look.ch = #1) and (holder = slot)) + word(look);
  if idle then
  begin
    ball.at := at;
    if not is_keeper_slot(slot) or not in_own_goal_strip(at) then
    begin
      case direction of
        1, 2, 5:
          inc(ball.at.y, direction_of_play);
        3:
          dec(ball.at.y);
        4:
          inc(ball.at.y);
      end;
      if ball.at.y = 38 then
        ball.at.y := 36;
      if ball.at.y = -38 then
        ball.at.y := -36;
    end;
    ball.draw;
  end;
end;

{ 869F }
procedure footballer.take_possession;
begin
  holder := slot;
  ball.timer := 0;
  challenger := 0;
  nearest := 0;
  ball.dead := 0;
  ball.flying := 0;
  ball_event := 0;
end;

{ 8AE9 }
procedure footballer.update;
var
  unused_1: array[1..1] of byte;
  v2: byte;

  { 8889 }
  procedure run;
  var
    w2: point;

    { 86D0 }
    function may_run: boolean;
    begin
      at := was;
      case direction of
        1:
          dec(at.x);
        2:
          inc(at.x);
        3:
          dec(at.y);
        4:
          inc(at.y);
      end;
      may_run := (direction = 5) or on_pitch(at) and ((in_play = 0) or (slot = challenger) or (slot = holder)
          or (players^[player].position = 0) or (picture^[at.x, at.y].attr = 13) or not (picture^[at.x,
          at.y].ch in line_letters));
    end;
  begin
    if ((ball.dead = 0) or (ball.at.y * direction_of_play <= at.y * direction_of_play)) and (slot <> holder)
        and (slot <> challenger) and ((target.y > 0) = (direction_of_play > 0))
        and (abs(target.y) >= abs(marker[shortint(not side)].at.y)) and (state in [5, 7..8, 11])
        and not is_keeper_slot(slot) then
      target.y := marker[shortint(not side)].at.y - direction_of_play;
    w2 := target;
    dec(w2.x, at.x);
    dec(w2.y, at.y);
    if at_target then
      direction := 5
    else if random_coin_flip then
    begin
      if abs(w2.x) > 0 then
        direction := byte(w2.x > 0) + 1
      else
        direction := byte(w2.y > 0) + 3;
    end
    else if abs(w2.y) > 0 then
      direction := byte(w2.y > 0) + 3
    else
      direction := byte(w2.x > 0) + 1;
    while not may_run do
      direction := random_1_to_n(5);
  end;
begin
  with players^[player] do
  begin
    case state of
      5:
        play;
      13:
        chase;
      1:
        line_up_for_kick_off;
      2:
        kick_off;
      3:
        walk_off;
      6:
        wait_for_kick_off;
      7:
        throw_in;
      8:
        take_goal_kick;
      9:
        take_corner;
      10:
        take_penalty;
      11:
        take_free_kick;
    end;
    run;
    inc(activity, byte(direction < 5));
    if (ball.dead <> 0) and (slot = nearest) and at_ball and (state <> 12) then
    begin
      v2 := ball.flying;
      challenger := nearest;
      if (holder <> nearest) and (ball.flying = 0) then
        commentary_with_both_slots(25);
      take_possession;
      ball.flying := v2;
    end;
    advance;
    if (in_play <> 0) and (activity > 180) then
    begin
      if energy > 1 then
        dec(energy);
      activity := 0;
    end;
  end;
end;

{ 8CCA }
procedure reset_offside_lines;

  { 8C67 }
  procedure reset_offside_line(q6: shortint);
  begin
    with marker[q6] do
    begin
      at.x := pitch[side_base[q6] + 1].direction_of_play * 8;
      at.y := 0;
      was := at;
    end;
  end;
begin
  reset_offside_line(1);
  reset_offside_line(0);
  referee.at.y := 0;
  referee.at.x := 1;
  referee.was := referee.at;
  referee.target := referee.at;
end;

{ 8CF5 }
procedure track_offside_line;
var
  v1: shortint;
  v3: integer;
  v5: integer;
begin
  for v1 := 0 to 1 do
  begin
    with marker[v1] do
    begin
      at.y := 0;
      v5 := pitch[side_base[v1] + 1].direction_of_play;
      for v3 := side_base[v1] + 2 to side_base[v1] + 11 do
        if pitch[v3].at.y * v5 < at.y then
          at.y := pitch[v3].at.y * v5;
      at.y := at.y * v5;
      move;
      if ((ball.at.y > 0) = (at.y > 0)) and (flag_up <> 0) and (at.y <> 0) then
        flag.place_flag(word(flag.look), at);
    end;
  end;
end;

{ 8E24 }
procedure sprite.move;
begin
  if (word(was) <> word(at)) and (word(picture^[was.x, was.y]) = word(look)) then
    picture^[was.x, was.y] := field^[was.x, was.y];
  was := at;
  picture^[at.x, at.y] := look;
end;

{ 8F10 }
procedure match_ball.draw;
begin
  if (word(was) <> word(off_pitch)) and (word(was) <> word(at)) and (picture^[was.x, was.y].ch in [#7, #9]) then
    picture^[was.x, was.y] := field^[was.x, was.y];
  was := at;
  look.ch := chr(ball_glyph[shortint((flying <> 0) and (travel > 2))]);
  if (word(at) <> word(off_pitch)) and (word(picture^[at.x, at.y]) = word(field^[at.x, at.y])) then
    picture^[at.x, at.y] := look;
end;

{ 9079 }
procedure sprite.hide;
begin
  at := touchline;
  if quick <> 0 then
    exit;
  move;
  picture^[touchline.x, 0] := field^[touchline.x, 0];
end;

{ 90C5 }
procedure sprite.place_flag(pC: word; pA: point);
begin
  word(look) := pC;
  at.y := pA.y + step[shortint(word(look) <> $EAE)];
  at.x := pA.x;
  if quick = 0 then
    move;
end;

{ 9119 }
procedure referee_sprite.follow(pA: byte);
begin
  if pA <> 0 then
  begin
    target.y := ball.at.y;
    target.x := ball.at.x + 1;
    inc(at.y, step[shortint(target.y > at.y)]);
    inc(at.x, step[shortint(target.x > at.x)]);
    move;
    picture^[at.x, at.y] := look;
  end
  else
  begin
    if ball.at.y > 0 then
      target.y := min(ball.at.y + 1, random_1_to_n(2) + 30)
    else
      target.y := max(ball.at.y - 1, -30 - random_1_to_n(2));
    target.x := target.y div 4 + 1;
    clamp_shortint(target.x, -5, 5);
    if word(target) <> word(was) then
    begin
      if target.y <> at.y then
        inc(at.y, step[shortint(target.y > at.y)]);
      if target.x <> at.x then
        inc(at.x, step[shortint(target.x > at.x)]);
      if field^[at.x, at.y].ch in line_letters then
        at := was;
    end;
    move;
  end;
end;

{ 9372 }
procedure match_key_poll;
var
  v2: word;

  { 92FC }
  procedure switch_to_quick_result;
  begin
    if (quick <> 0) or (minutes_left = 0) or (half_over <> 0) or viewing_file then
      exit;
    if (in_play = 0) or (tactics_locked <> 0) or (menu_wanted <> 0) or (lineup_changed <> 0) then
    begin
      if asked_to_leave = 0 then
        unpack_to(packed_26E4, screen);
      asked_to_leave := 1;
    end
    else
    begin
      quick := 1;
      result_only := 1;
      asked_to_leave := 0;
      draw_match_summary(0);
    end;
  end;
begin
  for v2 := 1 to 6 do
    cells^[v2 + $795].ch := pace_glyph[shortint(6 - game_state^.pace >= v2)];
  if key_waiting then
  begin
    speaker_off;
    read_key;
    case upcase(key) of
      ' ':
        commentary_screen;
      #174:
        if game_state^.pace < 5 then
          inc(game_state^.pace);
      #175:
        if game_state^.pace > 0 then
          dec(game_state^.pace);
      #172, #177:
      begin
        add_wrapped_byte(glyph_mode, 0, 4, step[shortint(key = #177)]);
        update_pitch_player_glyphs;
      end;
      #13, #27:
        in_match_menu(1);
      #159:
        if quick = 0 then
        begin
          spare_screen^ := screen^;
          show_help;
          screen^ := spare_screen^;
        end;
      #167:
        toggle_sound;
      'R':
        switch_to_quick_result;
    end;
  end
  else if asked_to_leave <> 0 then
    switch_to_quick_result;
  if quick <> 0 then
    speaker_off;
end;

{ 94C9 }
function speaker_rng_step(p4: word): integer;
begin
  speaker_rng_step := random_step(noise_seed, p4);
end;

{ 94E8 }
procedure speaker_noise;
begin
  if (noise > 0) and (noise > speaker_rng_step(50)) and (game_state^.pace > 0) then
    set_frequency(speaker_rng_step(noise + 300) + 100)
  else
    speaker_off;
  match_delay(game_state^.pace);
end;

{ 9564 }
procedure watched_match_engine;
var
  v2: word;
  v4: word;
begin
  for v2 := 1 to 22 do
  begin
    if (ball.dead <> 0) and (waiting_time[shortint((ball.flying <> 0) and not (ball_event in [1..4])),
        v2] <= ball.timer) then
    begin
      if ball.at.y <> 0 then
        inc(half_count[shortint(step[shortint(ball.at.y > 0)] = pitch[1].direction_of_play)]);
      ball.roll;
      find_nearest_to_ball;
      with pitch[side_base[shortint(not ball_holder_is_side0)] + 1] do
      begin
        if (ball_event in [1..4]) and not at_ball and ((at.x <> ball.at.x) or in_own_goal_area(ball.at)) then
          update;
        if not check_woodwork then
          for v4 := 1 to 22 do
            if ball.dead <> 0 then
              pitch[v4].meet_ball;
      end;
    end;
    with pitch[moving_order[v2]] do
    begin
      if not unavailable then
        update;
      if moving_order[v2] = holder then
        find_nearest_to_ball;
      speaker_noise;
      ball.draw;
      match_key_poll;
      if quick <> 0 then
        exit;
    end;
  end;
  if noise > 0 then
    dec(noise, 2);
end;

{ 97D0 }
procedure match_tick_loop(p4: byte);

  { 970C }
  function match_clock: boolean;
  var
    unused_6: array[1..5] of byte;
  begin
    match_clock := false;
    if in_play <> 0 then
      if ticks > 0 then
        dec(ticks)
      else
      begin
        half_over := byte(minutes_left + added_time = 0);
        if half_over = 0 then
        begin
          if minutes_left > 0 then
            dec(minutes_left)
          else
            dec(added_time);
          if minute < 128 then
            inc(minute);
        end;
        draw_big_digits(minutes_left, 3);
        ticks := 36;
        if (minutes_left = half_length) or (half_over <> 0) then
        begin
          if half_over <> 0 then
            commentary_plain(63)
          else
            commentary_plain(64);
          ball.timer := 0;
          match_clock := true;
          match_whistle(3);
          match_delay(4);
          match_whistle(6);
        end;
      end;
  end;
begin
  repeat
      if quick <> 0 then
        quick_match_engine
      else
      begin
        if menu_wanted <> 0 then
          action_replay
        else if lineup_changed <> 0 then
          snapshot_match_state;
        if lineup_changed <> 0 then
          tactics_locked := 0;
        lineup_changed := 0;
        menu_wanted := 0;
        watched_match_engine;
        if quick = 0 then
        begin
          track_offside_line;
          referee.follow(0);
        end;
      end;
  until match_clock or (p4 <> 0) and (tactics_locked = 0);
end;

{ 983F }
procedure run_one_half;
var
  v1: shortint;
begin
  must_answer := 0;
  offside_slot := 0;
  check_substitutions;
  advance_unavailable_ball_slot;
  if quick = 0 then
  begin
    fill_pitch_state(1);
    reset_offside_lines;
  end;
  ball.dead := 0;
  lineup_changed := 1;
  tactics_locked := 0;
  menu_wanted := 0;
  match_tick_loop(0);
  if quick = 0 then
  begin
    for v1 := 0 to 1 do
      marker[v1].hide;
    referee.hide;
  end;
  in_play := 0;
  speaker_off;
end;

{ 98C4 }
procedure restart_and_sweep;
var
  v2: word;
begin
  restart_setup(side_base[shortint(goals_scored[1] > goals_scored[0])] + (random_1_to_n(10) + 1), 3);
  in_play := 1;
  for v2 := 1 to 22 do
  begin
    with pitch[v2] do
      if on_ball_side then
        state := 6;
  end;
  repick_kickoff_keeper;
  if quick = 0 then
    repeat
      watched_match_engine;
    until all_players_in_state(1);
  speaker_off;
end;

{ 9955 }
procedure half_end_sweeps;
begin
  in_play := 0;
  if quick = 0 then
    fill_pitch_state(3);
  ball.dead := 0;
  if quick = 0 then
    repeat
      watched_match_engine;
    until all_players_in_state(4);
  speaker_off;
end;

{ 998C }
procedure first_half;
begin
  minutes_left := 91;
  half_length := 45;
  holder := side_base[first_kick_off] + 10;
  with countries^[playing[shortint(ball_holder_is_side0)]] do
  begin
    emit_commentary(shortint(ball_holder_is_side0), taker_squad_index(shortint(ball_holder_is_side0), 1), 0, 59);
    run_one_half;
    shootout_goals := goals_scored;
  end;
end;

{ 9A32 }
procedure pre_half_sequence;
var
  v2: word;
begin
  for v2 := 1 to 22 do
  begin
    with pitch[v2] do
    begin
      with players^[player] do
        if energy in [1..30] then
          inc(energy, 2);
    end;
  end;
  must_answer := 1;
  spare_screen^ := screen^;
  draw_match_summary(1);
  screen^ := spare_screen^;
  if (watched <> 0) or (last_key in [#13, #27]) then
    in_match_menu(0);
  holder := side_base[shortint(first_kick_off = 0)] + 10;
  noise := 80;
  run_one_half;
end;

{ 9B0C }
procedure play_first_extra_time_half;
begin
  minutes_left := 31;
  minute := 89;
  half_over := 0;
  half_length := 15;
  ticks := 0;
  commentary_plain(62);
  must_answer := 1;
  if watched <> 0 then
    in_match_menu(1);
  holder := side_base[first_kick_off] + 10;
  run_one_half;
end;

{ 9B5B }
procedure play_second_extra_time_half;
begin
  must_answer := 1;
  if watched <> 0 then
    in_match_menu(1);
  holder := side_base[shortint(first_kick_off = 0)] + 10;
  run_one_half;
end;

{ A10A }
procedure penalty_shootout;
var
  unused_2: array[1..2] of byte;
  takers: array[0..1] of string[11];
  v1C: array[0..1] of byte;
  v1E: array[0..1] of byte;
  side: shortint;
  v21: word;

  { 9B93 }
  procedure pick_shootout_takers_managed;
  var
    w2: word;
    w4: word;
    w6: word;
  begin
    with countries^[playing[side]] do
    begin
      copied_picture^ := picture^;
      w6 := 1;
      w4 := 11;
      for w2 := 1 to 11 do
        if player_unavailable(squad[w2]) then
          dec(w4);
      unpack_to(packed_4780, back_screen);
      draw_country_name(playing[side], 25, 1);
      unpack_to(packed_245E, back_screen);
      repeat
        unpack_to(packed_5FC4, back_screen);
        draw_player_screen(squad[w6]);
        for w2 := 1 to 11 do
          if pos(chr(side_base[side] + w2), takers[side]) = 0 then
            draw_squad_row(squad[w2], w2 + 1, 65);
        highlight_back(w6 + 1, 65, 13);
        for w2 := 1 to length(takers[side]) do
        begin
          with pitch[ord(takers[side][w2])] do
            draw_squad_row(player, w2 + 13, 65);
        end;
        show_and_move(w6, 11);
        while (pos(chr(side_base[side] + w6), takers[side]) > 0) or player_unavailable(squad[w6]) do
          add_wrapped(w6, 1, 11, step[shortint(key = #177)]);
        if key = #13 then
        begin
          takers[side] := takers[side] + chr(side_base[side] + w6);
          push_back_key(#177);
        end
        else if (key = #27) and (length(takers[side]) > 0) then
          dec(takers[side][0]);
      until length(takers[side]) = w4;
      picture^ := copied_picture^;
    end;
  end;

  { 9ED3 }
  procedure pick_shootout_takers;
  var
    w2: word;
    w4: word;
  begin
    for w2 := 1 to 11 do
      takers[side][w2] := chr(side_base[side] + w2);
    for w4 := 1 to 10 do
      for w2 := w4 + 1 to 11 do
        if pitch[ord(takers[side][w2])].skill(12) > pitch[ord(takers[side][w4])].skill(12) then
          swap_bytes(takers[side][w2], takers[side][w4], 1);
  end;

  { A006 }
  procedure play_shootout_kick;
  var
    unused_2: array[1..2] of byte;
  begin
    draw_big_digits(ticks, shirt_colour[side]);
    half_length := -byte(side);
    restart_setup(ord(takers[side][v1E[side]]), 10);
    repeat
      add_wrapped_byte(v1E[side], 1, 11, 1);
    until not pitch[ord(takers[side][v1E[side]])].unavailable;
    shootout := 1;
    in_play := 0;
    repeat
      watched_match_engine;
    until shootout = 0;
    fill_pitch_state(0);
    repeat
      watched_match_engine;
    until ball.timer = 0;
  end;
begin
  v21 := game_state^.pace;
  increase_match_delay;
  fill_pitch_state(0);
  if watched <> 0 then
    message_wait_key('penalty shoot out');
  quick := 0;
  fill_bytes(takers[0], 24, 0);
  for side := 0 to 1 do
  begin
    v1E[side] := 1;
    v1C[side] := 5;
    if is_managed(playing[side]) then
      pick_shootout_takers_managed
    else
      pick_shootout_takers;
  end;
  ticks := 1;
  side := first_kick_off;
  draw_setup_screen;
  picture^ := field^;
  commentary_plain(61);
  while (goals_scored[1] + v1C[1] >= goals_scored[0]) and (goals_scored[0] + v1C[0] >= goals_scored[1]) do
  begin
    play_shootout_kick;
    if v1C[side] > 0 then
      dec(v1C[side]);
    if (side = first_kick_off) and (v1C[side] = 0) then
      v1C[shortint(side = 0)] := 1;
    if side <> first_kick_off then
      inc(ticks);
    side := shortint(side = 0);
  end;
  game_state^.pace := v21;
  quick := result_only;
end;

{ A260 }
procedure footballer.bind(pA: word);
begin
  slot := pA;
  player := countries^[playing[shortint(side)]].squad[number];
  extra := manager_bonus(players^[player].country) + 32;
  misplaced := byte(out_of_place_flag(player));
end;

{ A2E6 }
procedure footballer.enter(pA: word);
begin
  bind(pA);
  at := touchline;
  was := at;
  if is_keeper_slot(slot) then
    look.attr := keeper_colour[shortint(side)]
  else
    look.attr := shirt_colour[shortint(side)];
  offset := no_offset;
  timer := 0;
  activity := 0;
  direction := 5;
end;

{ A375 }
procedure match_ball.reset;
begin
  timer := 0;
  word(look) := $F07;
  dead := 0;
  flying := 0;
  at := off_pitch;
  was := at;
end;

{ A3B6 }
procedure sprite.reset;
begin
  word(look) := $D01;
  at := touchline;
  was := at;
end;

{ A3DE }
procedure prepare_computer_sides(var p4: fixture_record);
var
  v1: shortint;
begin
  with p4 do
  begin
    playing := team;
    needs_winner := byte(kind in decider_kinds);
    second_is_host := byte(second_team_is_host(p4));
    group_number := score[1];
    match := @p4;
    reseed_foul_draws;
    word(goals_scored) := 0;
    for v1 := 0 to 1 do
      if not is_managed(team[v1]) then
      begin
        choose_computer_lineup(team[v1]);
        reset_own_tactics(team[v1]);
        computer_tactic_change(v1);
      end;
  end;
end;

{ A4A1 }
procedure match_setup(var p4: fixture_record);
var
  v2: word;
  v3: shortint;
begin
  prepare_computer_sides(p4);
  word(shootout_goals) := $FFFF;
  kit_colours;
  fill_bytes(morale_before[0, 1], 40, 0);
  man_of_the_match := 0;
  word(defending) := 0;
  word(attacking) := 0;
  newest_line := 0;
  fill_bytes(commentary[1], $4B0, 255);
  fill_bytes(match_stats[0, 0], 20, 0);
  fill_bytes(match_scorers[0, 1], 66, 0);
  fill_bytes(lines_of_side[0], 4, 0);
  fill_bytes(half_count[0], 4, 0);
  fill_bytes(marking[0, 1], 80, 0);
  competitive := shortint(p4.kind <> 1);
  first_kick_off := shortint(random_coin_flip);
  challenger := 0;
  offside_slot := 0;
  nearest := 0;
  exact_pass := 0;
  own_goal := 0;
  ball.reset;
  referee.reset;
  flag.reset;
  for v2 := 1 to 22 do
    pitch[v2].enter(v2);
  match_begun := false;
  half_over := 0;
  must_answer := 1;
  for v3 := 0 to 1 do
  begin
    scorer_count[v3] := 0;
    marker[v3].reset;
    substitutes[v3] := substitutes_allowed[competitive];
  end;
  resort_pitch_and_bench;
  find_nearest_to_ball;
  may_substitute := 0;
  ticks := 0;
  minute := 0;
  added_time := 0;
  in_play := 0;
  shootout := 0;
  ball_event := 0;
  flag_up := 0;
  noise := 100;
  watched := byte(is_managed(playing[1]) or is_managed(playing[0]));
  in_match := true;
  fill_bytes(taker[0, 1], 20, 0);
  quick := 0;
  result_only := 0;
  draw_setup_screen;
  menu_wanted := 0;
  asked_to_leave := 0;
end;

{ A699 }
procedure save_pitch_copy_and_unpack(var p4);
begin
  if match_begun then
    kept_picture^ := copied_picture^
  else
    kept_picture^ := field^;
  unpack_to(p4, back_screen);
end;

{ A6E4 }
function host_country(var p4: fixture_record): word;
var
  v4: word;
begin
  with p4 do
  begin
    with game_state^ do
      if fixture_kind_in_result_set(p4) then
      begin
        if world_cup <> 0 then
          v4 := 5
        else
          v4 := countries^[team[1]].group;
        host_country := host[v4];
      end
      else
        host_country := team[1];
  end;
end;

{ A75D }
procedure draw_match_lineups;
var
  v1: shortint;
  v3: word;
begin
  save_pitch_copy_and_unpack(g_534A);
  for v1 := 0 to 1 do
  begin
    with countries^[playing[v1]] do
    begin
      draw_country_name(playing[v1], 8, line_up_column[v1]);
      write_right_attr(7, formation_label(playing[v1]), 11, line_up_formation_column[v1], back_screen);
      for v3 := 1 to 11 do
        draw_squad_row(squad[v3], v3 + 12, line_up_player_column[v1]);
    end;
  end;
  draw_country_name(host_country(match^), 7, 38);
end;

{ A841 }
procedure draw_setup_screen;
var
  v1: shortint;
begin
  unpack_to(packed_6192, back_screen);
  unpack_to(packed_613E, back_screen);
  unpack_to(packed_5796, back_screen);
  for v1 := 0 to 1 do
    write_at_attr(shirt_colour[v1], upcase_string(country_names^[playing[v1]]), line_up_name_row[v1], 14, back_screen);
  write_at_attr(5, upcase_string(fixture_kind_title(match^.kind)), 1, 33, back_screen);
  draw_score(screen_holder(back_screen));
  move_bytes(back_screen^, field^, $FA0);
end;

{ A920 }
function pitch_slot_of_player(p4: word): word;
var
  v4: word;
  v6: word;
begin
  with countries^[players^[p4].country] do
  begin
    v6 := 0;
    for v4 := 1 to 11 do
      if squad[v4] = p4 then
        v6 := v4;
    if v6 <> 0 then
      inc(v6, side_base[shortint(players^[p4].country = playing[1])]);
    pitch_slot_of_player := v6;
  end;
end;

{ A9B8 }
function pick_best_bench_keeper(p8: word; p6: word; p4: word): word;
var
  v4: word;
  v6: word;
  v8: word;
  vA: word;
  vC: word;
begin
  with countries^[p8] do
  begin
    v4 := 0;
    v8 := 0;
    vC := pos(chr(p6), defenders_text);
    for v6 := 12 to p4 do
      if not player_unavailable(squad[v6]) then
      begin
        with players^[squad[v6]] do
        begin
          vA := position_choice[p6, club_position];
          if (vC > 0) and not is_two_footed(squad[v6]) and ((vC > 3) <> boolean(foot_index(squad[v6]))) then
            vA := vA div 2;
          if vA > v8 then
          begin
            v4 := v6;
            v8 := vA;
          end;
        end;
      end;
    pick_best_bench_keeper := v4;
  end;
end;

{ AAE8 }
function pick_bench_by_formation(p8: word; var p4: squad_array): word;
var
  row: ^bench_row;
  v8: word;
  vA: word;
  vC: word;
  vD: boolean;
begin
  with players^[p8] do
  begin
    row := @bench_choice[position];
    vA := 0;
    vC := pos(chr(position), defenders_text);
    if vC > 0 then
    begin
      vD := vC > 3;
      for v8 := 1 to row^[0] do
        if (bench_role[row^[v8]] <> 0) and (is_two_footed(p4[bench_role[row^[v8]]])
            or (boolean(foot_index(p4[bench_role[row^[v8]]])) = vD)) then
          vA := bench_role[row^[v8]];
    end
    else
      for v8 := 1 to row^[0] do
        if bench_role[row^[v8]] <> 0 then
          vA := bench_role[row^[v8]];
    pick_bench_by_formation := vA;
  end;
end;

{ B11F }
procedure choose_computer_lineup(p6: word);
var
  v2: word;
  v4: word;
  unused_6: array[1..2] of byte;

  { AC67 }
  procedure bench_best_for_position(q6: word);
  var
    w2: word;
  begin
    with countries^[p6] do
    begin
      w2 := squad[q6];
      with players^[w2] do
        if not player_unavailable(w2) and ((bench_role[club_position] = 0)
            or (player_strength(w2) > player_strength(squad[bench_role[club_position]]))) then
          bench_role[club_position] := q6;
    end;
  end;

  { AD8F }
  procedure swap_bench_into_slot(q6: word);
  begin
    with countries^[p6] do
    begin
      bench_role[players^[squad[v2]].club_position] := 0;
      swap_bytes(squad[v2], squad[q6], 2);
      with players^[squad[v2]] do
      begin
        if (position in [5..6]) and (players^[squad[q6]].club_position in [5..6]) or (position in [7, 10])
            and (players^[squad[q6]].club_position in [7, 10]) or (position in [8, 11])
            and (players^[squad[q6]].club_position in [8, 11]) or (position in [12..13])
            and (players^[squad[q6]].club_position in [12..13]) then
          players^[squad[q6]].position := players^[squad[q6]].club_position
        else
          players^[squad[q6]].position := position;
        position := club_position;
        bench_best_for_position(v2);
      end;
    end;
  end;

  { AFA3 }
  procedure fill_starters_from_bench;
  var
    w2: word;
    w4: word;
  begin
    with countries^[p6] do
      for w2 := 1 to 11 do
      begin
        w4 := squad[w2];
        v2 := pick_bench_by_formation(w4, squad);
        if (v2 <> 0) and ((player_strength(squad[v2]) > player_strength(w4))
            or (players^[w4].club_position <> players^[w4].position) and (players^[squad[v2]].club_position =
            players^[w4].position)) then
          swap_bench_into_slot(w2)
        else if player_unavailable(w4) or out_of_place_flag(w4) or (w2 = 1) and (players^[w4].club_position <> 0) then
          if v2 <> 0 then
            swap_bench_into_slot(w2)
          else
          begin
            v2 := pick_best_bench_keeper(p6, players^[w4].position, 20);
            if v2 <> 0 then
              swap_bench_into_slot(w2);
          end;
      end;
  end;
begin
  fill_bytes(bench_role[0], 14, 0);
  for v4 := 12 to 20 do
    bench_best_for_position(v4);
  fill_starters_from_bench;
  sort_squad_by_position(p6);
end;

{ B15F }
function result_needs_winner(var p4: fixture_record): boolean;
begin
  with p4 do
    result_needs_winner := (kind in decider_kinds) and (goals_scored[0] = goals_scored[1]);
end;

{ B19D }
procedure roll_quick_goals(p4: word);
var
  v1: shortint;
  v3: word;
begin
  for v1 := 0 to 1 do
    for v3 := 1 to p4 do
      if (random_1_to_n(line_strength[2, v1]) > random_1_to_n(line_strength[2, shortint(v1 = 0)]))
          and (random_1_to_n(line_strength[3, v1]) > random_1_to_n(line_strength[1, shortint(v1 = 0)] * 2))
          and (random_1_to_n(line_strength[3, v1]) > random_1_to_n(line_strength[0, shortint(v1 = 0)])) then
        inc(goals_scored[v1]);
end;

{ B27F }
procedure post_fixture_status_update(p4: word);
begin
  with players^[p4] do
  begin
    exclude_bit(8, status);
    if test_bit(6, status) then
      include_bit(8, status);
    exclude_bit(6, status);
    if test_bit(5, status) then
      if not test_bit(4, status) then
        include_bit(4, status)
      else
      begin
        include_bit(8, status);
        exclude_bit(4, status);
      end;
    exclude_bit(5, status);
  end;
end;

{ B364 }
procedure adjust_player_confidence(p6: word; p4: word);
var
  v2: integer;
begin
  with players^[p6] do
  begin
    v2 := morale;
    inc(v2, p4);
    if v2 < 1 then
      v2 := 1
    else if v2 > 32 then
      v2 := 32;
    morale := v2;
  end;
end;

{ B3B7 }
procedure update_top_scorers(p6: word; p4: word);
var
  v2: word;
  v4: word;
  v6: word;
begin
  with players^[p6] do
  begin
    if game_state^.world_cup <> 0 then
      v2 := 5
    else
      v2 := p4;
    inc(scored);
    v6 := 0;
    for v4 := 1 to 3 do
    begin
      with scorers^[v2, v4] do
        if player = p6 then
          v6 := v4;
    end;
    if v6 <> 0 then
    begin
      scorers^[v2, v6].goals := scored;
      v4 := v6;
      while (v4 > 1) and (scorers^[v2, v4].goals > scorers^[v2, v4 - 1].goals) do
      begin
        swap_bytes(scorers^[v2, v4], scorers^[v2, v4 - 1], 16);
        dec(v4);
      end;
    end
    else
      for v4 := 1 to 3 do
      begin
        with scorers^[v2, v4] do
          if scored > goals then
          begin
            if v4 < 3 then
              move_bytes(scorers^[v2, v4], scorers^[v2, v4 + 1], (3 - v4) * 16);
            player := p6;
            initial := initials^[p6];
            name := player_names^[p6];
            goals := scored;
            exit;
          end;
      end;
  end;
end;

{ B602 }
procedure credit_silent_match_scorers(var p6: fixture_record);
var
  v1: shortint;
  v2: boolean;
  v4: word;
  v6: word;
begin
  with p6 do
  begin
    v2 := fixture_kind_in_result_set(p6);
    for v1 := 0 to 1 do
    begin
      with countries^[team[v1]] do
      begin
        v6 := score[v1];
        while v6 > 0 do
        begin
          v4 := squad[scoring_slot[random_1_to_n(30)]];
          with players^[v4] do
          begin
            inc(goals);
            if v2 then
              update_top_scorers(v4, group);
            adjust_player_confidence(v4, 1);
            dec(v6);
          end;
        end;
      end;
    end;
  end;
end;

{ B6CC }
procedure add_manager_delta(p8: word; p6: integer);
var
  v2: integer;
begin
  with team_table^[p8] do
  begin
    v2 := standing + p6;
    if v2 < -127 then
      v2 := -127
    else if v2 > 127 then
      v2 := 127;
    standing := v2;
  end;
end;

{ B71C }
function fixture_confidence_delta(var p8: fixture_record; p6: shortint): integer;
var
  v4: word;
begin
  with p8 do
  begin
    v4 := (country_rating(team[shortint(p6 = 0)]) - country_rating(team[p6])) div 32;
    if winner <> 2 then
      if winner = p6 then
        inc(v4, fixture_absolute_margin(p8))
      else
        inc(v4, -fixture_absolute_margin(p8));
    if (winner <> 2) and ((winner = p6) = (p6 = 0) or fixture_kind_in_result_set(p8)) then
      v4 := v4 * 2;
    fixture_confidence_delta := v4;
  end;
end;

{ B7FA }
procedure update_fixture_player_state(var p6: fixture_record);
var
  v2: word;
  unused_4: array[1..2] of byte;
  v5: boolean;
  v6: boolean;
  v7: shortint;
  v9: word;
begin
  with p6 do
  begin
    v5 := is_managed(team[0]) or is_managed(team[1]);
    for v7 := 0 to 1 do
    begin
      with countries^[team[v7]] do
      begin
        v9 := fixture_confidence_delta(p6, v7);
        if not v5 and (kind <> 1) then
          add_manager_delta(manager, v9);
        v6 := recovery_route_gradual(team[v7], p6);
        for v2 := 1 to 20 do
          if squad[v2] <> 0 then
          begin
            with players^[squad[v2]] do
            begin
              if (v2 < 12) or test_bit(3, status) then
              begin
                inc(caps);
                if v6 then
                  recover_fitness_energy(squad[v2], 1)
                else
                  roll_fitness_energy(squad[v2]);
                adjust_player_confidence(squad[v2], v9);
                if v2 > 11 then
                begin
                  exclude_bit(3, status);
                  adjust_player_confidence(squad[v2], random_1_to_n(2) - random_1_to_n(2));
                end;
              end
              else
              begin
                adjust_player_confidence(squad[v2], random_1_to_n(2) - random_1_to_n(4));
                if v6 then
                  recover_fitness_energy(squad[v2], 0)
                else
                  roll_fitness_energy(squad[v2]);
              end;
              post_fixture_status_update(squad[v2]);
              if (v2 > 11) and not v5 then
              begin
                with players^[squad[v2]] do
                  position := club_position;
              end;
            end;
          end;
      end;
    end;
  end;
end;

{ BA4E }
procedure update_pool_player_state(p4: word);
var
  v2: word;
  v4: word;
  v5: boolean;
begin
  with countries^[p4] do
  begin
    v4 := pool_base[manager - 128];
    v5 := recovery_route_gradual(p4, match^);
    for v2 := v4 to v4 + 79 do
    begin
      if v5 then
        recover_fitness_energy(pool^[v2], 0)
      else
        roll_fitness_energy(pool^[v2]);
      adjust_player_confidence(pool^[v2], random_1_to_n(4) - random_1_to_n(4));
      if match^.kind <> 0 then
        post_fixture_status_update(pool^[v2]);
    end;
  end;
end;

{ BB2F }
procedure prepare_unplayed_match(var p6: fixture_record);
var
  v1: shortint;
  v3: word;
begin
  match_setup(p6);
  for v1 := 0 to 1 do
  begin
    with countries^[playing[v1]] do
    begin
      for v3 := 1 to 20 do
      begin
        roll_fitness_energy(squad[v3]);
        adjust_player_confidence(squad[v3], random_1_to_n(2) - random_1_to_n(4));
      end;
      if is_managed(playing[v1]) then
        update_pool_player_state(playing[v1])
      else
        reset_team_tactics(playing[v1]);
    end;
  end;
  p6.score[0] := 0;
  in_match := false;
end;

{ BBFF }
procedure set_team_tactics(p6: word; p4: byte);
var
  v2: word;
begin
  with countries^[p6] do
  begin
    team_tactics := p4;
    for v2 := 1 to 20 do
      if squad[v2] <> 0 then
        set_player_tactics(squad[v2]);
  end;
end;

{ BC5D }
procedure reset_team_tactics(p6: word);
var
  v2: word;
begin
  with countries^[p6] do
  begin
    for v2 := 1 to 20 do
      players^[squad[v2]].tactics := 0;
    set_team_tactics(p6, start_tactics[p6]);
    sort_squad_by_position(p6);
    for v2 := 1 to 11 do
      players^[squad[v2]].position := start_position[p6, v2];
  end;
end;

{ BD03 }
function team_strength_greater(p6: word; p4: word): boolean;
var
  v3: word;
  v5: word;
  v7: word;
begin
  v5 := 0;
  v7 := 0;
  for v3 := 1 to 11 do
  begin
    inc(v5, player_strength(countries^[p6].squad[v3]));
    inc(v7, player_strength(countries^[p4].squad[v3]));
  end;
  team_strength_greater := v5 > v7;
end;

{ BD83 }
procedure computer_tactic_change(p4: shortint);
var
  v2: word;
begin
  with countries^[playing[p4]] do
  begin
    set_team_tactics(playing[p4], start_tactics[playing[p4]]);
    if (p4 = 1) and (second_is_host <> 0) and team_strength_greater(playing[p4], playing[shortint(p4 = 0)]) then
    begin
      include_bit(1, team_tactics);
      set_team_tactics(playing[p4], team_tactics);
    end;
    if team_strength_greater(playing[p4], playing[shortint(p4 = 0)]) then
    begin
      for v2 := 1 to 2 do
        include_bit(random_1_to_n(6), team_tactics);
      set_team_tactics(playing[p4], team_tactics);
    end;
    defending[p4] := 0;
    attacking[p4] := 0;
  end;
end;

{ BEC7 }
procedure convert_forward_to_striker(var p4: squad_array);
var
  v2: word;
begin
  for v2 := 1 to 11 do
    if (players^[p4[v2]].position in [9..11]) and not player_unavailable(p4[v2]) then
    begin
      players^[p4[v2]].position := forward_position[shortint(player_height(p4[v2]) >= 72)];
      exit;
    end;
end;

{ C173 }
procedure update_computer_tactics(p4: boolean);
var
  v1: shortint;
  v2: shortint;

  { BF6B }
  procedure computer_tactic_shift(q8: byte; q6: shortint);
  var
    w2: word;
  begin
    with countries^[playing[q6]] do
    begin
      computer_tactic_change(q6);
      for w2 := 1 to 3 do
        if q8 <> 0 then
          include_bit(random_1_to_n(6), team_tactics)
        else
          exclude_bit(random_1_to_n(6), team_tactics);
      set_team_tactics(playing[q6], team_tactics);
    end;
  end;

  { C01A }
  procedure computer_include_tactics(q6: shortint);
  var
    w2: word;
  begin
    with countries^[playing[q6]] do
      if defending[q6] = 0 then
      begin
        for w2 := 1 to 5 do
          include_bit(random_1_to_n(5), team_tactics);
        include_bit(6, team_tactics);
        set_team_tactics(playing[q6], team_tactics);
        defending[q6] := 1;
        if players^[squad[9]].position in [12..13] then
          exit;
        convert_forward_to_striker(squad);
        resort_pitch_and_bench;
      end;
  end;

  { C0DF }
  procedure computer_exclude_tactics(q6: shortint);
  var
    w2: word;
  begin
    with countries^[playing[q6]] do
    begin
      if attacking[q6] <> 0 then
        exit;
      for w2 := 1 to 5 do
        exclude_bit(random_1_to_n(5), team_tactics);
      exclude_bit(6, team_tactics);
      set_team_tactics(playing[q6], team_tactics);
      attacking[q6] := 1;
    end;
  end;
begin
  v1 := shortint(goals_scored[0]) - shortint(goals_scored[1]);
  for v2 := 0 to 1 do
    if not is_managed(playing[v2]) then
      if abs(v1) < 2 then
        computer_tactic_change(v2)
      else if abs(v1) = 2 then
      begin
        if goals_scored[v2] > goals_scored[shortint(v2 = 0)] then
          computer_tactic_shift(0, v2)
        else
          computer_tactic_shift(1, v2);
      end
      else if goals_scored[v2] > goals_scored[shortint(v2 = 0)] then
        computer_exclude_tactics(v2)
      else
        computer_include_tactics(v2);
end;

{ C48D }
procedure remove_from_pitch(var p6: squad_array; p4: word);

  { C24D }
  procedure assign_emergency_keeper;
  var
    w2: word;
  begin
    for w2 := 2 to 11 do
      if not player_unavailable(p6[w2]) then
      begin
        players^[p6[w2]].position := 0;
        exit;
      end;
  end;

  { C2A8 }
  procedure replace_lost_defender_role(q6: word);
  var
    w2: word;
    w4: word;
    w12: array[0..13] of byte;
  begin
    fill_bytes(w12, 14, 0);
    for w2 := 1 to 11 do
      if not player_unavailable(p6[w2]) then
        inc(w12[players^[p6[w2]].position]);
    w4 := 0;
    for w2 := byte(q6 = 2) + 1 to 5 do
      if w12[line_code[w2]] > line_least[w2] then
      begin
        w4 := line_code[w2];
        w2 := 5;
      end;
    if w4 <> 0 then
      for w2 := 1 to 11 do
        if (players^[p6[w2]].position = w4) and not player_unavailable(p6[w2]) then
        begin
          players^[p6[w2]].position := q6;
          exit;
        end;
  end;

  { C406 }
  procedure convert_fullbacks_to_centre_back;
  var
    w2: word;
  begin
    for w2 := 1 to 11 do
      if not player_unavailable(p6[w2]) and (players^[p6[w2]].position in [3..4]) then
        players^[p6[w2]].position := 2;
  end;
begin
  case players^[pitch[p4].player].position of
    0:
      assign_emergency_keeper;
    1, 2:
      replace_lost_defender_role(players^[pitch[p4].player].position);
    3, 4:
      convert_fullbacks_to_centre_back;
    13, 12:
      convert_forward_to_striker(p6);
  end;
  resort_pitch_and_bench;
end;

{ C50C }
procedure show_computer_substitution_notice(p6: word; p4: word);
begin
  save_bottom_line;
  unpack_to(packed_5F8C, back_screen);
  write_right_attr(player_name_colour(p6, players^[p6].position), player_names^[p6], 25, 29, back_screen);
  write_at_attr(player_name_colour(p4, players^[p4].position), player_names^[p4], 25, 38, back_screen);
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  wait_or_key(300);
  if key_waiting then
    read_key;
  restore_bottom_line;
end;

{ C5DC }
procedure refresh_pitch_slot(p8: shortint; p6: word; p4: word);
var
  v2: word;
  v3: boolean;
  v4: shortint;
  v6: array[0..1] of byte;
begin
  with pitch[p6] do
  begin
    include_bit(3, players^[player].status);
    v3 := is_managed(playing[p8]);
    if not v3 then
    begin
      speaker_off;
      if is_managed(playing[shortint(p8 = 0)]) and (quick = 0) then
        show_computer_substitution_notice(countries^[playing[p8]].squad[p6 - side_base[p8]], player);
      emit_commentary(p8, p6 - side_base[p8], p4, 0);
    end;
    if word(was) = word(off_pitch) then
      v2 := word(touchline)
    else
      v2 := word(was);
    enter(p6);
    players^[player].performance := $2747;
    if not v3 then
    begin
      players^[player].tactics := 0;
      set_player_tactics(player);
    end;
    word(was) := v2;
    word(v6) := 0;
    for v4 := 0 to 1 do
      if is_managed(playing[v4]) and player_unavailable(taker[v4, 1]) then
      begin
        v6[v4] := 1;
        taker[v4, 1] := countries^[playing[v4]].squad[1];
      end;
    resort_pitch_and_bench;
    for v4 := 0 to 1 do
      if v6[v4] <> 0 then
        taker[v4, 1] := 0;
    dec(substitutes[p8]);
    lineup_changed := 1;
  end;
end;

{ C88D }
procedure substitute_player(var pA: squad_array; p8: word; p6: shortint; p4: byte);
var
  v2: word;

  { C7EB }
  procedure map_bench_roles;
  var
    w2: word;
  begin
    for w2 := 12 to 20 do
      if (pA[w2] <> pitch[p8 - side_base[p6]].player) and not player_unavailable(pA[w2]) then
        bench_role[players^[pA[w2]].club_position] := w2;
  end;
begin
  if (substitutes[p6] = 0) and (players^[pA[p8 - side_base[p6]]].energy < 1) then
    remove_from_pitch(pA, p8)
  else
  begin
    fill_bytes(bench_role[0], 14, 0);
    map_bench_roles;
    v2 := pick_bench_by_formation(pitch[p8].player, pA);
    if (v2 = 0) and ((p4 <> 0) or (players^[pitch[p8].player].position = 0)) then
      v2 := pick_best_bench_keeper(playing[p6], players^[pitch[p8].player].position, 20);
    if v2 <> 0 then
    begin
      with countries^[playing[p6]] do
      begin
        players^[squad[v2]].position := players^[pitch[p8].player].position;
        swap_bytes(squad[v2], squad[p8 - side_base[p6]], 2);
        swap_bytes(marking[p6, v2], marking[p6, p8 - side_base[p6]], 2);
        swap_bytes(morale_before[p6, v2], morale_before[p6, p8 - side_base[p6]], 1);
        refresh_pitch_slot(p6, p8, v2);
      end;
    end;
  end;
end;

{ CAB0 }
procedure select_man_of_the_match;
var
  v1: shortint;
  v3: integer;
  v5: integer;
  v7: integer;
begin
  v5 := 1;
  for v1 := 0 to 1 do
  begin
    with countries^[playing[v1]] do
      for v3 := 1 to 20 do
      begin
        with players^[squad[v3]] do
          if ((v3 < 12) or test_bit(3, status)) and (performance <> $7FFF) then
          begin
            v7 := performance;
            if v7 > $1388 then
              dec(v7, $2710);
            if v7 > v5 then
            begin
              man_of_the_match := squad[v3];
              v5 := v7;
            end;
          end;
      end;
  end;
end;

{ CB7D }
procedure restore_match_player_state;
var
  v1: shortint;
  v3: word;
begin
  for v1 := 0 to 1 do
    for v3 := 1 to 20 do
    begin
      with countries^[playing[v1]] do
        if squad[v3] <> 0 then
        begin
          with players^[squad[v3]] do
          begin
            morale := morale_before[v1, v3];
            if energy > 0 then
              energy := fitness;
          end;
        end;
    end;
end;

{ CC2E }
procedure wait_or_key(p4: word);
var
  v2: word;
begin
  speaker_off;
  for v2 := 1 to p4 do
  begin
    if key_waiting then
      exit
    else
      delay_ms(10);
  end;
end;

{ CC7B }
function choose_captain_or_taker(p6: shortint; p4: byte): word;
var
  v3: boolean;
  v5: word;
  v7: word;
  v9: word;
begin
  with countries^[playing[p6]] do
  begin
    spare_screen^ := screen^;
    v5 := 0;
    if (p4 = 1) and (player_unavailable(taker[p6, p4]) or (taker_squad_index(p6, 1) > 11)) then
      taker[p6, 1] := best_leader_available(p6);
    if player_unavailable(taker[p6, p4]) or (taker_squad_index(p6, p4) > 11) then
      pick_marker_by_skill(p6, without_keeper[p4], p4);
    for v9 := 1 to 11 do
      if (taker[p6, p4] = squad[v9]) and not player_unavailable(squad[v9]) then
        v5 := v9;
    if v5 <> 0 then
      v7 := squad[v5]
    else
    begin
      v7 := 0;
      v5 := 1;
    end;
    repeat
      key := #0;
      save_pitch_copy_and_unpack(g_1ECC);
      clear_row(6);
      unpack_to(packed_60EC, back_screen);
      if p4 <> 1 then
        unpack_to(packed_60D6, back_screen);
      draw_country_name(playing[p6], 23, 65);
      for v9 := 1 to 11 do
        draw_squad_row(squad[v9], v9 + 7, 65);
      draw_player_screen(squad[v5]);
      highlight_back(v5 + 7, 65, 13);
      write_at_attr(3, role_name[p4], 25, 11, back_screen);
      if p4 = 1 then
        write_at('       ', 25, 19, back_screen);
      screen^ := back_screen^;
      wait_or_key($3E8);
      if not key_waiting then
        v3 := true
      else
      begin
        read_key;
        v3 := (key = #27) or (key = #13);
      end;
      if (key = ' ') and (p4 <> 1) then
      begin
        screen^ := spare_screen^;
        unpack_to(packed_14A6, screen);
        read_key;
      end
      else if upcase(key) = 'C' then
      begin
        if p4 = 1 then
          taker[p6, 1] := best_leader_available(p6)
        else
          pick_marker_by_skill(p6, without_keeper[p4], p4);
        v7 := taker[p6, p4];
        v3 := true;
      end
      else if (key = #13) and not player_unavailable(squad[v5]) then
      begin
        v7 := squad[v5];
        v3 := true;
      end;
      move_word_wrap(v5, 11);
    until v3;
    screen^ := spare_screen^;
    choose_captain_or_taker := v7;
  end;
end;

{ D050 }
procedure update_country_match_records(var p6: fixture_record);
var
  v1: shortint;
  v3: word;
  v5: word;

  { D016 }
  procedure increment_match_streak(var q8: streak; q6: word);
  begin
    inc(q8[1, q6]);
    inc(q8[1, 2]);
  end;

  { D032 }
  procedure clear_match_streak(var q8: streak; q6: word);
  begin
    q8[1, q6] := 0;
    q8[1, 2] := 0;
  end;
begin
  with p6 do
  begin
    for v1 := 0 to 1 do
    begin
      with countries^[team[v1]].season[1] do
      begin
        if winner = 2 then
          inc(drawn)
        else if winner = v1 then
          inc(won)
        else
          inc(lost);
        inc(goals_for, score[v1]);
        inc(goals_against, score[shortint(v1 = 0)]);
      end;
    end;
    for v1 := 0 to 1 do
    begin
      with countries^[team[v1]] do
      begin
        v5 := byte((v1 = 1) and second_team_is_host(p6));
        if (winner = 2) or (winner = v1) then
        begin
          increment_match_streak(unbeaten, v5);
          clear_match_streak(losing, v5);
        end;
        if (winner = 2) or (winner <> v1) then
        begin
          increment_match_streak(winless, v5);
          clear_match_streak(winning, v5);
        end;
        if winner = v1 then
        begin
          increment_match_streak(winning, v5);
          clear_match_streak(winless, v5);
        end
        else if winner <> 2 then
        begin
          increment_match_streak(losing, v5);
          clear_match_streak(unbeaten, v5);
        end
        else
        begin
          clear_match_streak(losing, v5);
          clear_match_streak(winning, v5);
        end;
      end;
    end;
    if winner <> 2 then
      for v1 := 0 to 1 do
      begin
        with countries^[team[v1]] do
        begin
          if fixture_kind_in_result_set(p6) and (team[v1] <> host_country(p6)) then
            v3 := 2
          else
            v3 := byte(v1);
          if fixture_absolute_margin(p6) >= fixture_absolute_margin(best[shortint(winner = v1), v3]) then
            best[shortint(winner = v1), v3] := p6;
        end;
      end;
    for v1 := 0 to 1 do
      for v3 := 0 to 2 do
      begin
        with countries^[team[v1]] do
        begin
          if winning[1, v3] > winning[0, v3] then
            winning[0, v3] := winning[1, v3];
          if losing[1, v3] > losing[0, v3] then
            losing[0, v3] := losing[1, v3];
          if winless[1, v3] > winless[0, v3] then
            winless[0, v3] := winless[1, v3];
          if unbeaten[1, v3] > unbeaten[0, v3] then
            unbeaten[0, v3] := unbeaten[1, v3];
        end;
      end;
  end;
end;

{ D44C }
function second_team_is_host(var p6: fixture_record): boolean;
begin
  with p6 do
    second_team_is_host := host_country(p6) = team[1];
end;

{ D47E }
procedure quick_result_silent(var p6: fixture_record);
var
  v1: shortint;
  v3: word;
begin
  with p6 do
  begin
    prepare_computer_sides(p6);
    compute_team_line_strengths(team[1], 1, second_is_host);
    compute_team_line_strengths(team[0], 0, 0);
    roll_quick_goals(12);
    score := goals_scored;
    if score[0] = score[1] then
      winner := 2
    else
      winner := shortint(score[1] > score[0]);
    if result_needs_winner(p6) then
    begin
      roll_quick_goals(4);
      score := goals_scored;
      if score[0] = score[1] then
        winner := shortint(random_coin_flip)
      else
        winner := shortint(score[1] > score[0]);
    end;
    for v1 := 0 to 1 do
    begin
      with countries^[team[v1]] do
        for v3 := 1 to 11 do
        begin
          with players^[squad[v3]] do
            performance := $7FFF;
        end;
    end;
  end;
end;

{ D733 }
procedure quick_match_engine;
var
  before: side_bytes;
  kept: side_bytes;
  minute_of: array[0..1, 1..16] of byte;
  v26: word;
  unused_28: array[1..2] of byte;
  v2A: word;
  unused_2B: array[1..1] of byte;
  v2C: shortint;
  v2D: shortint;
  v2E: byte;

  { D5C1 }
  procedure roll_quick_foul;
  var
    w1: shortint;
    w5: array[0..1] of word;
  begin
    w5[1] := random_1_to_n(10) + 1;
    w5[0] := attack_chance[w5[1]];
    for w1 := 0 to 1 do
      inc(w5[w1], side_base[w1]);
    if not pitch[w5[1]].unavailable and not pitch[w5[0]].unavailable then
    begin
      w1 := shortint(random_coin_flip);
      with pitch[w5[w1]] do
        if (skill(3) < pitch[w5[shortint(w1 = 0)]].skill(10)) and (tactic(4) or random_is_one(20))
            and (random_1_to_n(player_hardness(player)) > random_1_to_n(player_hardness(pitch[w5[shortint(w1 =
            0)]].player))) then
        begin
          challenger := w5[w1];
          holder := w5[shortint(w1 = 0)];
          foul_dispatch;
        end;
    end;
  end;
begin
  in_play := 1;
  spare_screen^ := screen^;
  v2E := 0;
  ticks := 0;
  kept := goals_scored;
  fill_bytes(minute_of, 32, 0);
  before := kept;
  word(goals_scored) := 0;
  compute_team_line_strengths(playing[1], 1, second_is_host);
  compute_team_line_strengths(playing[0], 0, 0);
  roll_quick_goals(first_goal_chance[shortint(half_length = 15)]);
  for v2D := 0 to 1 do
  begin
    if random_is_one(attack_chance[shortint(test_bit(5, countries^[playing[v2D]].team_tactics))]) then
      inc(match_stats[v2D, 0]);
    if random_is_one(defence_chance[shortint(test_bit(1, countries^[playing[v2D]].team_tactics))]) then
    begin
      inc(match_stats[v2D, 4]);
      inc(match_stats[shortint(v2D = 0), 5]);
    end;
  end;
  for v2D := 0 to 1 do
    if goals_scored[v2D] > before[v2D] then
    begin
      dec(goals_scored[v2D], before[v2D]);
      for v2C := 0 to 1 do
        for v26 := 1 to goals_scored[v2C] do
          minute_of[v2C, v26] := random_1_to_n(second_goal_chance[shortint(half_length = 15)]);
      for v2C := 0 to 1 do
        for v26 := 1 to goals_scored[v2C] do
          if (v2E = 0) and (minute_of[v2C, v26] = minute) and (before[v2C] < 15) then
          begin
            repeat
              v2A := fouling_slot[random_1_to_n(30)];
            until not player_unavailable(countries^[playing[v2C]].squad[v2A]);
            inc(before[v2C]);
            with countries^[playing[v2C]] do
            begin
              holder := side_base[v2C] + squad_slot_of_player(squad[v2A], playing[v2C]);
              record_goal(v2C, holder, minute_of[v2C, v26]);
              v2E := 1;
              v2D := 1;
            end;
          end;
    end;
  goals_scored := before;
  draw_big_digits(minutes_left, 3);
  draw_score(screen_holder(screen));
  for v26 := 1 to 22 do
  begin
    with pitch[v26] do
      if minutes_left mod 5 = 0 then
      begin
        with players^[player] do
          if energy > 1 then
            dec(energy);
      end;
  end;
  if (competitive <> 0) and (v2E = 0) then
    roll_quick_foul;
  if v2E = 0 then
    check_substitutions
  else
  begin
    draw_match_summary(0);
    after_goal;
  end;
  match_key_poll;
end;

{ DAF8 }
function next_fixture_is_tour(p6: word): boolean;
begin
  next_fixture_is_tour := find_next_managed_fixture and friendly_continents_differ(p6, fixtures^[managers_fixture]);
end;

{ DB38 }
function on_tour(p6: word): boolean;
var
  v3: word;
begin
  on_tour := false;
  if next_fixture_is_tour(p6) then
  begin
    v3 := 36;
    while (v3 > 0) and (fixtures^[country_fixtures^[p6, v3]].score[0] >= 254) do
      dec(v3);
    on_tour := (v3 > 0) and friendly_continents_differ(p6, fixtures^[country_fixtures^[p6, v3]]);
  end;
end;

{ DBFA }
function squad_change_allowed(p4: word): boolean;
begin
  with game_state^ do
    squad_change_allowed := not message_if(advised[turn], no_change + ' during finals')
        and not message_if(on_tour(p4), no_change + ' whilst on tour');
end;

{ DC7E }
procedure assistant_recommend_squad;
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
begin
  with game_state^ do
  begin
    v8 := team_table^[turn + 128].country;
    if squad_change_allowed(v8) then
      for v6 := 1 to 2 do
      begin
        with countries^[v8] do
          for v4 := 1 to 20 do
            for v2 := pool_base[turn] to pool_base[turn] + 79 do
              if (players^[squad[v4]].position = players^[pool^[v2]].position)
                  and (player_strength(squad[v4]) < player_strength(pool^[v2])) then
                swap_bytes(squad[v4], pool^[v2], 2);
      end;
  end;
end;

{ E44F }
procedure select_team_screen(p6: word);
var
  v1: byte;
  v2: byte;
  v3: shortint;
  v5: word;
  v7: word;
  v9: word;
  vB: word;
  unused_D: array[1..2] of byte;

  { DDCB }
  function pool_selection_index: word;
  begin
    with game_state^ do
      pool_selection_index := pool_top[turn] + pool_line[turn] + pool_base[turn] - 2;
  end;

  { DE27 }
  function select_team_cursor_index: word;
  begin
    if v5 = 1 then
      select_team_cursor_index := squad_line
    else
      select_team_cursor_index := pool_selection_index;
  end;

  { DE51 }
  function select_team_word_pointer(q8: word; q6: word): word_ptr;
  begin
    if q8 = 1 then
      select_team_word_pointer := @countries^[p6].squad[q6]
    else
      select_team_word_pointer := @pool^[q6];
  end;

  { DEA6 }
  procedure swap_select_screen_players;
  begin
    with game_state^ do
      if (v5 <> 2) or squad_change_allowed(p6) then
        if v1 <> 0 then
        begin
          v1 := 0;
          vB := 0;
          swap_bytes(word_ptr(select_team_word_pointer(v5, select_team_cursor_index))^,
              word_ptr(select_team_word_pointer(v7, v9))^, 2);
          if in_match then
            resort_pitch_and_bench
          else
            sort_squad_by_position(p6);
        end
        else if (v1 = 0) and (word_ptr(select_team_word_pointer(v5, select_team_cursor_index))^ <> 0) then
        begin
          v9 := select_team_cursor_index;
          v7 := v5;
          if v5 = 2 then
            vB := pool_line[turn] + pool_top[turn] - 1
          else
            vB := 0;
          v1 := 1;
        end;
  end;

  { E022 }
  procedure swap_in_match_squad_players;
  var
    w2: word;
    w4: word;
  begin
    if v1 = 0 then
    begin
      if message_if(word_ptr(select_team_word_pointer(v5, select_team_cursor_index))^ = 0,
          'There is no player here') then
        exit;
      v9 := select_team_cursor_index;
      v7 := v5;
      v1 := 1;
    end
    else
    begin
      v1 := 0;
      if not message_if((squad_line < 12) = (v9 < 12), 'Illegal substitution') then
      begin
        w2 := max(squad_line, v9);
        w4 := min(squad_line, v9);
        with countries^[p6] do
        begin
          if message_if(player_unavailable(squad[w2]), player_names^[squad[w2]] + ' cannot play')
              or message_if(test_bit(6, players^[squad[w4]].status), 'Nice try') then
            exit;
          swap_bytes(squad[w2], squad[w4], 2);
          swap_bytes(morale_before[v3, w2], morale_before[v3, w4], 1);
          marking[v3, w4] := 0;
          swap_bytes(marking[v3, w2], marking[v3, w4], 2);
          refresh_pitch_slot(v3, side_base[v3] + w4, w2);
          may_substitute := 0;
        end;
      end;
    end;
  end;

  { E2A0 }
  procedure draw_select_team_slot_hint;
  begin
    unpack_to(packed_4840, back_screen);
    if squad_line > 11 then
      unpack_to(packed_4740, back_screen)
    else if squad_line < 12 then
      unpack_to(packed_4720, back_screen);
  end;

  { E2E6 }
  procedure draw_pool_view;
  var
    w2: word;
    w4: word;
  begin
    with game_state^ do
    begin
      with countries^[p6] do
      begin
        unpack_to(packed_454C, back_screen);
        unpack_to(packed_26F2, back_screen);
        unpack_to(packed_57F0, back_screen);
        w4 := 2;
        for w2 := pool_top[turn] to pool_top[turn] + 20 do
        begin
          inc(w4);
          draw_squad_row(pool^[pool_base[turn] + w2 - 1], w4, 65);
          if w2 = vB then
            fill_attr_bytes(back_screen^[w4, 65], 143, 12);
        end;
        if tactics_locked = 0 then
        begin
          unpack_to(packed_269C, back_screen);
          unpack_to(packed_268A, back_screen);
        end;
        draw_player_screen(word_ptr(select_team_word_pointer(v5, pool_selection_index))^);
        highlight_back(pool_line[turn] + 2, 65, 12);
      end;
    end;
  end;
begin
  with game_state^ do
  begin
    turn := countries^[p6].manager - 128;
    if not in_match then
    begin
      tactics_locked := 0;
      sort_squad_by_position(p6);
    end;
    v1 := 0;
    v5 := 1;
    if in_match then
      v3 := shortint(playing[1] = p6);
    vB := 0;
    repeat
      if v5 = 1 then
        draw_squad_screen(p6, squad_purpose[tactics_locked])
      else
        draw_pool_view;
      if tactics_locked <> 0 then
        unpack_to(packed_1AF6, back_screen);
      if not half_time_file then
        if tactics_locked <> 0 then
          unpack_to(packed_2568, back_screen)
        else if not match_begun then
        begin
          unpack_to(packed_1B42, back_screen);
          if v5 = 1 then
            unpack_to(packed_58E6, back_screen);
        end
        else if substitutes[v3] = 0 then
          unpack_to(packed_2538, back_screen)
        else if must_answer <> 0 then
          draw_select_team_slot_hint
        else if may_substitute = 0 then
          unpack_to(packed_4760, back_screen)
        else
        begin
          unpack_to(packed_4812, back_screen);
          unpack_to(packed_4EB2, back_screen);
        end;
      if v1 <> 0 then
      begin
        if not match_begun then
          unpack_to(packed_2672, back_screen);
        if (v7 = 1) and (v5 = 1) and (squad_line <> v9) then
          fill_attr_bytes(back_screen^[v9 + 2 + byte(v9 > 11), 65], 143, 12);
      end;
      screen^ := back_screen^;
      read_key;
      v2 := 0;
      if (key = #27) and (v1 = 0) then
        if v5 = 1 then
          v2 := 1
        else
          key := #174;
      if (v1 <> 0) and (key = #27) then
      begin
        v1 := 0;
        vB := 0;
      end
      else
        case upcase(key) of
          #13:
            if not match_begun then
              swap_select_screen_players
            else if tactics_locked = 0 then
              if (must_answer <> 0) and (substitutes[v3] > 0) then
                swap_in_match_squad_players
              else if (may_substitute = 0) and (substitutes[v3] > 0) then
                may_substitute := 1
              else
                may_substitute := 0;
          #174, #175:
            if not match_begun then
              if v5 = 1 then
                v5 := 2
              else
                v5 := 1;
          #160:
            edit_player_name(word_ptr(select_team_word_pointer(v5, select_team_cursor_index))^, 8, 2);
          'R', 'C':
            if tactics_locked = 0 then
              edit_player_position(word_ptr(select_team_word_pointer(v5, select_team_cursor_index))^);
          'T':
            if tactics_locked = 0 then
              edit_own_tactics(word_ptr(select_team_word_pointer(v5, select_team_cursor_index))^, v5 = 1);
          #182:
            if (v5 = 1) and not gone[turn] and not match_begun then
              assistant_recommend_squad;
        else
          if v5 = 1 then
            move_word_wrap(squad_line, 20)
          else
            scroll_list(pool_line[turn], pool_top[turn], 21, 80);
        end;
    until v2 <> 0;
    sort_pool_by_position;
  end;
end;

{ E80D }
function ask_watch_match(var p6: fixture_record): boolean;
var
  v2: shortint;
begin
  match_setup(p6);
  repeat
    draw_match_lineups;
    unpack_to(packed_3A36, back_screen);
    highlight_back(16, list_title_column[shortint(chosen_list = 1)], byte(chosen_list = 1) + 4);
    show_and_move(chosen_list, 2);
    case upcase(key) of
      'N', #27:
        chosen_list := 2;
      'Y':
        chosen_list := 1;
      #174, #175:
        add_wrapped(chosen_list, 1, 2, 1);
    end;
  until key in yes_no_keys + [#13];
  ask_watch_match := chosen_list = 1;
  for v2 := 0 to 1 do
    reset_team_tactics(playing[v2]);
  if chosen_list = 1 then
    exit;
  p6.score[0] := 254;
  in_match := false;
end;

{ E929 }
procedure show_updated_group_tables(p8: word; p6: byte);
begin
  update_group_tables;
  competition_table_view(p6, group_number, p8);
end;

{ ED8A }
procedure in_match_menu(p4: byte);
var
  v1: boolean;
  v2: shortint;
  unused_3: array[1..1] of byte;
  v5: word;
  v7: word;
  unused_9: array[1..2] of byte;
  vB: word;

  { E949 }
  procedure open_selected_team_screen;
  begin
    if not is_managed(v5) then
      view_squad_screen(v5, 1)
    else
    begin
      game_state^.turn := countries^[v5].manager - 128;
      select_team_screen(v5);
    end;
  end;

  { EA09 }
  function first_team_valid: boolean;
  var
    w2: byte;
    w10: array[0..13] of byte;
    w12: word;
    w13: shortint;
    w15: word;
    w16: byte;
    w17: array[0..0] of byte;
  begin
    w15 := v5;
    for w13 := 0 to 1 do
      w17[w13] := byte(not is_managed(playing[w13]));
    for w13 := 0 to 1 do
      if is_managed(playing[w13]) then
      begin
        v5 := playing[w13];
        fill_bytes(w10, 15, 0);
        w17[w13] := 1;
        for w12 := 1 to 11 do
        begin
          with countries^[v5] do
          begin
            if squad[w12] = 0 then
              inc(w2)
            else if not player_unavailable(squad[w12]) then
              inc(w10[players^[squad[w12]].position]);
            if not match_begun and player_unavailable(squad[w12]) then
              w17[w13] := 0;
          end;
        end;
        if not message_if(w17[w13] = 0, country_names^[v5] + ' has an ineligible player in the first team') then
          w17[w13] := byte(not message_if(w10[0] > 1, country_names^[v5] + ' has too many ' + position_name[0] + 's')
              and not message_if(w10[0] = 0, country_names^[v5] + ' has no ' + position_name[0])
              and not message_if(w2 <> 0, country_names^[v5] + ' has a vacancy in the first team'));
        w12 := 1;
        while (w17[w13] <> 0) and (w12 <= 13) do
        begin
          w17[w13] := byte(not message_if(w10[w12] > 3, country_names^[v5] + ' has too many ' + position_name[w12]
              + 's'));
          inc(w12);
        end;
      end;
    first_team_valid := (w17[0] <> 0) and (w16 <> 0);
    v5 := w15;
  end;
begin
  if p4 <> 0 then
    spare_screen^ := screen^;
  resort_pitch_and_bench;
  if is_managed(playing[1]) then
    v2 := 1
  else if is_managed(playing[0]) then
    v2 := 0
  else
    v2 := 1;
  v7 := list_first_row[v2];
  repeat
    repeat
      if not (v7 in [3..4, 8..9]) then
        v2 := shortint(v7 < 6);
      v5 := playing[v2];
      draw_match_lineups;
      if half_time_file then
        write_at_attr(7, 'exit', 20, 39, back_screen);
      unpack_to(packed_2598, back_screen);
      highlight_back(menu_row_[v7], menu_column[v7], menu_width_[v7]);
      write_at_attr(7, on_off[game_state^.replays], 25, 61, back_screen);
      show_and_move(v7, 10);
      v1 := (key = #27) and match_begun;
      case key of
        #171:
          v7 := list_step[shortint(is_managed(playing[1]))];
        #176:
          v7 := list_first_row[shortint(is_managed(playing[1]))];
        #174, #175:
          if v7 in [1..2, 6..7] then
            inc(v7, step[shortint(v7 < 6)] * 5)
          else
            v7 := list_step[shortint(key = #174)];
        #182:
        begin
          with game_state^ do
            replays := byte(replays = 0);
        end;
        ' ':
          open_selected_team_screen;
      end;
      if key = #13 then
        case v7 of
          1, 6:
          begin
            unpack_to(packed_1E4C, back_screen);
            if is_managed(v5) and (tactics_locked = 0) then
              unpack_to(packed_1EB4, back_screen);
            draw_country_name(v5, 9, 64);
            vB := countries^[v5].team_tactics;
            edit_team_tactics(v5);
            if countries^[v5].team_tactics <> vB then
              lineup_changed := 1;
          end;
          2, 7:
            open_selected_team_screen;
          4, 9:
            draw_match_summary(1);
          3, 8:
            if not message_if(viewing_file, 'Not available') then
              show_updated_group_tables(v5, 1);
        else
          v1 := true;
        end;
    until v1;
  until first_team_valid;
  if match_begun then
    screen^ := spare_screen^;
  match_begun := true;
  resort_pitch_and_bench;
end;

{ F1F6 }
procedure run_match(var p6: fixture_record);
var
  v1: shortint;
  v3: word;
  unused_5: array[1..2] of byte;

  { F098 }
  procedure play_match;
  begin
    first_half;
    half_end_sweeps;
    pre_half_sequence;
    p6.score := goals_scored;
    with p6 do
      if score[0] = score[1] then
        winner := 2
      else
        winner := shortint(score[1] > score[0]);
    if (needs_winner <> 0) and (p6.winner = 2) then
    begin
      play_first_extra_time_half;
      play_second_extra_time_half;
      p6.score := goals_scored;
      with p6 do
      begin
        if score[0] = score[1] then
          winner := 2
        else
          winner := shortint(score[1] > score[0]);
        taker_ready := 0;
        if p6.winner = 2 then
        begin
          penalty_shootout;
          p6.winner := shortint(goals_scored[1] > goals_scored[0]);
        end;
      end;
    end;
    if quick <> 0 then
      exit;
    if goals_scored[1] <> goals_scored[0] then
      restart_and_sweep;
    half_end_sweeps;
  end;
begin
  match_setup(p6);
  in_match_menu(1);
  picture^ := field^;
  copied_picture^ := field^;
  for v1 := 0 to 1 do
    for v3 := 1 to 20 do
    begin
      with countries^[playing[v1]] do
        if squad[v3] <> 0 then
        begin
          morale_before[v1, v3] := players^[squad[v3]].morale;
          if v3 < 12 then
            players^[squad[v3]].performance := 55;
        end;
    end;
  play_match;
  copied_picture^ := picture^;
  select_man_of_the_match;
  if quick = 0 then
    snapshot_match_state;
  draw_match_summary(1);
  update_group_tables;
  half_time_file := true;
  tactics_locked := 1;
  if last_key in [#13, #27] then
    in_match_menu(1);
  if (quick = 0) and ask_do_you_want('to save the match summary to disk') then
    save_goal_file;
  restore_match_player_state;
  half_time_file := false;
  if p6.kind <> 1 then
    show_updated_group_tables(playing[1], 0);
  for v1 := 0 to 1 do
    if not is_managed(playing[v1]) then
      reset_team_tactics(playing[v1]);
  match_begun := false;
  in_match := false;
  tactics_locked := 0;
  update_country_match_records(p6);
  for v1 := 0 to 1 do
    if is_managed(playing[v1]) then
      update_pool_player_state(playing[v1]);
  game_state^.turn := 1;
end;

begin
  cells := @screen^;
  picture := @cells^;
  kept_picture := @back_screen^;
  get_mem_zeroed(field, $FA0);
  copied_picture := @spare_screen^;
  noise_seed := timer_count;
end.
