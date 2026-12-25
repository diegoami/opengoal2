{ Unit 0791: the match and its screens.

  Whatever is drawn on the pitch is an object (the new thing in Turbo Pascal 5.5): a sprite, and from it the footballer, the
  ball and the referee. Slots 1 to 11 are side 1, slots 12 to 22 side 0; the goalkeepers are 1 and 12. The state of a player
  chooses the method that moves him: 0, 1, 2 and 6 kick off, 3 leaves the pitch, 4 is off it, 5 plays, 7 to 11 are the
  restarts (6BF1), 12 is sent or carried off, 13 stands still for a moment.

  A match is watched (watched_match_engine), or calculated minute by minute (quick_match_engine), or only its result is
  drawn (quick_result_silent). }
{$V-}
unit matchday;
interface
uses crt, dos, utility, globals;

const
  { What a player is doing (footballer.state); restart_setup gives all 22 the state of the restart }
  is_ready = 0;                                { in his place, or nothing to do }
  lining_up = 1;                               { for the kick-off }
  kicking_off = 2;
  walking_off = 3;
  is_off = 4;
  playing_on = 5;
  waiting = 6;                                 { for the kick-off }
  at_throw_in = 7;
  at_goal_kick = 8;
  at_corner = 9;
  at_penalty = 10;
  at_free_kick = 11;
  coming_off = 12;                             { substituted, injured or sent off }
  recovering = 13;                             { stands still until his timer has run out }
type
  point = record                               { a place on the pitch, from its centre }
    x, y: shortint;                            { across the pitch, down the screen; along the pitch }
  end;
  word_pair = array[0..1] of word;
  char_set = set of char;
  bench_row = array[0..7] of byte;
  bench_table = array[0..13] of bench_row;
  taker_table = array[0..1, 1..5] of word;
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
    procedure place_flag(picture_of_flag: word; place: point);
    procedure reset;
  end;
  footballer = object(sprite)
    slot: byte;                                { 1..11: side 1, 12..22: side 0; 1 and 12 keep goal }
    target, post, offset: point;               { where to run; the place in the formation,
        and the distance from it }
    player: word;
    direction, timer: byte;
    extra: byte;                               { from the manager's and the captain's skill }
    state: byte;
    misplaced: byte;                           { plays out of position }
    activity: word;
    function tactic(number_of_tactic: word): boolean;
    function skill(skill_number: word): word;
    function succeeds(skill_number: word): boolean;
    function unavailable: boolean;
    function side: boolean;
    procedure comment(text_number: byte);
    function on_ball_side: boolean;
    function energy_chance: boolean;
    function number: byte;
    function direction_of_play: shortint;
    function idle: boolean;
    function in_own_half: boolean;
    function mirrored(place: point): word;
    function at_target: boolean;
    function at_ball: boolean;
    function ball_ahead_by(distance: word): boolean;
    function ahead_of_ball_by(distance: word): boolean;
    function in_own_goal_area(place: point): boolean;
    function in_own_goal_strip(place: point): boolean;
    function in_other_goal_strip(place: point): boolean;
    function in_attack_zone: boolean;
    function slot_of_mate(mate: word): word;
    function pass_target: word;
    procedure pass;
    procedure launch_ball(destination: word; event: word);
    procedure move_ball_to(receiver: word);
    procedure long_ball;
    procedure throw_to(receiver: word);
    procedure pass_or_long_ball;
    procedure shoot(text_number: byte; event: word);
    procedure cross;
    procedure take_shot(text_number: byte);
    procedure take_header;
    procedure long_kick(event: word);
    procedure clear_ball(event: word);
    procedure choose_clearance;
    function line: word;
    procedure go_to_post;
    function near_post(place: point): boolean;
    function near_player(place: point): boolean;
    procedure adjust_depth;
    procedure follow_opponent;
    procedure choose_destination;
    procedure begin_recovery;
    function would_foul: boolean;
    procedure play;
    procedure recover;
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
    procedure change_form(change: integer; lasting: byte);
    procedure injure;
    procedure advance;
    procedure take_possession;
    procedure update;
    procedure bind(new_slot: word);
    procedure enter(new_slot: word);
  end;
  match_ball = object(sprite)
    dx, dy: integer;                           { a step }
    timer: word;                               { steps to go }
    loose: byte;                               { on its way, or waiting for a restart: at nobody's feet }
    flying: shortint;
    function travel: word;
    procedure roll;
    procedure draw;
    procedure reset;
  end;
  referee_sprite = object(sprite)
    target: point;
    procedure follow(at_once: byte);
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
  is_summary: boolean = false;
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
  skill_has_extra: array[1..12] of byte = (0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 1, 1);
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
  menu_item_row: array[1..10] of byte = (11, 13, 16, 18, 20, 11, 13, 16, 18, 20);
  menu_item_column: array[1..10] of byte = (23, 26, 35, 35, 38, 45, 47, 35, 35, 38);
  menu_item_width: array[1..10] of byte = (14, 9, 12, 12, 6, 14, 9, 12, 12, 6);
var
  saved_stats: stats_table;
  match_stats: stats_table;
  saved_scorers: scorer_table;
  match_scorers: scorer_table;
  picture: ^pitch_picture;
  kept_picture: ^pitch_picture;
  field: ^pitch_picture;
  copied_picture: ^pitch_picture;
  cells: ^cell_list;
  match: ^fixture_record;
  saved_match: fixture_record;
  needs_winner: byte;
  menu_wanted: byte;
  asked_to_leave: byte;
  own_goal: byte;
  man_of_the_match: word;
  kept_pace: byte;
var
  commentary: array[1..200] of line_record;
  newest_line: word;
  scorer_count: array[0..1] of byte;
  lines_of_side: word_pair;
  half_count: word_pair;
  exact_pass: byte;
  shot_is_good: byte;
  second_is_host: byte;
  watched: byte;
  pitch: array[1..22] of footballer;
  marker: array[0..1] of sprite;
  referee: referee_sprite;
  ball: match_ball;
  flag: sprite;
  thrower: byte;
  holder: byte;
  challenger: byte;
  nearest: byte;
  offside_slot: byte;
  nearest_behind: array[0..1] of byte;
  nearest_of_side: array[0..1] of byte;
  landing: point;
  restart_place: point;
  offside_place: point;
  half_length: shortint;
  first_kick_off: shortint;
  minutes_left: word;
  ticks: word;
  minute: word;
  added_time: word;
  taker_ready: byte;
  shootout: shortint;
  in_play: byte;
  half_over: byte;
  ball_event: byte;
  flag_up: byte;
  line_drawn: byte;
  noise: word;
  shootout_goals: side_bytes;
  shirt_colour: array[0..1] of byte;
  keeper_colour: array[0..1] of byte;
  defending: array[0..1] of byte;
  attacking: array[0..1] of byte;
  noise_seed: word;
  foul_draws: array[1..255] of byte;
  foul_draw: word;
  saved_state: state_block;
  saved_country: array[0..1] of country_record;
  kept_country: array[0..1] of country_record;
  saved_player: array[0..1, 1..20] of player_record;
  kept_player: array[0..1, 1..20] of player_record;
  saved_player_name: array[0..1, 1..20] of string[10];
  kept_player_name: array[0..1, 1..20] of string[10];
  saved_initial: array[0..1, 1..20] of char;
  kept_initial: array[0..1, 1..20] of char;
  saved_team: array[0..1] of team_record;
  kept_team: array[0..1] of team_record;
  saved_manager_name: array[0..1] of string[12];
  kept_manager_name: array[0..1] of string[12];
  saved_manager_initial: array[0..1] of char;
  kept_manager_initial: array[0..1] of char;
  saved_seed: word;
  group_number: byte;
var
  taker: taker_table;
  saved_taker: taker_table;
  file_mark: byte;
var
  bench_role: array[0..13] of byte;
  timer_count: word absolute 0:$46C;          { the clock of the BIOS }
  match_state: state_block absolute commentary;            { everything from here to foul_draw, for replays }
  defenders_text: string[7] absolute defenders_first;

procedure draw_match_summary(wait: byte);
procedure draw_score(var target_screen: screen_holder);
procedure view_saved_goal;
procedure choose_computer_lineup(country_index: word);
procedure credit_silent_match_scorers(var fixture: fixture_record);
procedure add_manager_delta(manager_index: word; change: integer);
function fixture_confidence_delta(var fixture: fixture_record; side_index: shortint): integer;
procedure update_fixture_player_state(var fixture: fixture_record);
procedure prepare_unplayed_match(var fixture: fixture_record);
procedure reset_team_tactics(country_index: word);
procedure update_country_match_records(var fixture: fixture_record);
function second_team_is_host(var fixture: fixture_record): boolean;
procedure quick_result_silent(var fixture: fixture_record);
function next_fixture_is_tour(country_index: word): boolean;
function on_tour(country_index: word): boolean;
procedure select_team_screen(country_index: word);
function ask_watch_match(var fixture: fixture_record): boolean;
procedure show_updated_group_tables(country_index: word; browsing: byte);
procedure run_match(var fixture: fixture_record);


implementation
uses helpview, manage;

procedure assign_start_posts; forward;
function taker_squad_index(side_index: shortint; role: word): word; forward;
procedure dead_ball_corner; forward;
procedure dead_ball_goal_kick_or_free_kick(side_flag: boolean; free_kick: byte); forward;
procedure check_substitutions; forward;
procedure watched_foul_sequence(offender: word); forward;
procedure offside; forward;
procedure speaker_noise; forward;
procedure match_tick_loop(stay: byte); forward;
procedure save_pitch_copy_and_unpack(var packed_text); forward;
procedure draw_setup_screen; forward;
function pitch_slot_of_player(player_index: word): word; forward;
procedure update_top_scorers(player_index: word; table: word); forward;
procedure computer_tactic_change(side_index: shortint); forward;
procedure update_computer_tactics(scored: boolean); forward;
procedure remove_from_pitch(var squad_list: squad_array; slot_number: word); forward;
procedure substitute_player(var squad_list: squad_array; slot_number: word; side_index: shortint; forced: byte);
    forward;
procedure wait_or_key(hundredths: word); forward;
function choose_captain_or_taker(side_index: shortint; role: byte): word; forward;
procedure quick_match_engine; forward;
procedure in_match_menu(may_leave: byte); forward;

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
procedure draw_match_summary(wait: byte);
var
  i: word;
  kind: shortint;
  side: shortint;

  { 006C. A bar of 24 cells shared between the sides }
  procedure draw_summary_statistic_bar(var numbers: word_pair; row: word);
  var
    length: word;
  begin
    if numbers[1] + numbers[0] = 0 then
      exit;
    length := numbers[1] * 24 div (numbers[1] + numbers[0]);
    fill_attr_bytes(back_screen^[row, 35], shirt_colour[1], length);
    fill_attr_bytes(back_screen^[row, length + 35], shirt_colour[0], 24 - length);
  end;
begin
  if wait <> 0 then
    save_pitch_copy_and_unpack(packed_276E)
  else
    save_pitch_copy_and_unpack(packed_27A0);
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
    for side := 0 to 1 do
      for kind := corners to red_cards do
        write_right_attr(statistic_colour[kind], number_to_string(match_stats[side, kind]), byte(kind) + 9,
            statistic_column[side], back_screen);
    draw_summary_statistic_bar(lines_of_side, 19);
    draw_summary_statistic_bar(half_count, 20);
  end;
  for side := 0 to 1 do
  begin
    write_at_attr(shirt_colour[side], country_names^[playing[side]], 7, name_column[side], back_screen);
    for i := 1 to 11 do
    begin
      with match_scorers[side, i] do
        if player > 0 then
        begin
          draw_player_name(player, i + 11, scorer_column[side]);
          textattr := 4;
          if minute <= 128 then
            write_right(number_to_string(minute), i + 11, scorer_column[side] + 18, back_screen)
          else
          begin
            if squad_slot_of_player(player, playing[side]) <> 0 then
              write_at('P', i + 11, scorer_column[side] + 14, back_screen)
            else
              write_at('og', i + 11, scorer_column[side] + 13, back_screen);
            write_right(number_to_string(minute - 128), i + 11, scorer_column[side] + 18, back_screen);
          end;
        end;
    end;
  end;
  screen^ := back_screen^;
  if wait <> 0 then
    read_key;
  key := #0;
end;

{ 0425. None at the fastest pace }
procedure match_delay(milliseconds: word);
begin
  if game_state^.pace > 0 then
    delay_ms(milliseconds);
end;

{ 0441 }
procedure match_whistle(jingle: word);
begin
  if game_state^.pace > 0 then
    play_jingle(jingle);
end;

{ 045D }
function is_keeper_slot(slot_number: word): boolean;
begin
  is_keeper_slot := (slot_number = 1) or (slot_number = 12);
end;

{ 054C }
procedure draw_big_digits(number: word; colour: word);
var
  digits: string[5];
  place: ^word_list;
  unused_B: byte;

  { 0481. Two cells, one below the other }
  procedure draw_large_digit_vertical_segment(where: word);
  begin
    place^[where] := colour + 220;
    place^[where + 80] := colour + 219;
  end;

  { 04C9. Seven segments: three across, four down }
  procedure draw_large_digit_segments(digit: char; where: word);
  var
    segment: word;
  begin
    for segment := 1 to 7 do
      if digit_segment[segment, digit] <> 0 then
        if segment < 4 then
          fill_words(place^[where + segment_place[segment] + 1], 4, colour + 223)
        else
          draw_large_digit_vertical_segment(where + segment_place[segment]);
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
  i: word;

  { 05C6 }
  function pitch_player_glyph_for_mode: char;
  begin
    case glyph_mode of
      0:
        pitch_player_glyph_for_mode := #1;
      1:
        pitch_player_glyph_for_mode := position_glyph[players^[pitch[i].player].position];
      2:
        pitch_player_glyph_for_mode := side_arrow[shortint((i < 12) xor (minutes_left > half_length))];
      3:
        pitch_player_glyph_for_mode := side_letter[shortint(i < 12)];
      4:
        pitch_player_glyph_for_mode := chr((i - 1) mod 11 + 47);
    end;
  end;
begin
  for i := 1 to 22 do
  begin
    with pitch[i] do
      if is_keeper_slot(i) then
        word(look) := keeper_colour[shortint(side)] * 256 + 1
      else
        word(look) := shirt_colour[shortint(side)] * 256 + ord(pitch_player_glyph_for_mode);
  end;
end;

{ 0712 }
procedure draw_score(var target_screen: screen_holder);
begin
  with target_screen do
  begin
    write_right_attr(112, number_to_string(goals_scored[1]), 2, 31, pointer_);
    write_right_attr(112, number_to_string(goals_scored[0]), 4, 31, pointer_);
  end;
end;

{ 07BA. The blocks of a file for a goal (.HIL) or a finished match (.SUM). A mark of 254 tells that it is one }
function save_or_load_goal(loading: shortint): boolean;
var
  ok: boolean;
  unused_4: word;

  { 0776 }
  procedure transfer(var data; size: word);
  begin
    if loading <> 0 then
      read_file(data, size)
    else if ok then
      ok := write_file(data, size);
  end;
begin
  save_or_load_goal := true;
  ok := true;
  draw_message_line(25, transfer_name[loading] + '...', screen);
  if loading = 0 then
    file_mark := 254;
  transfer(file_mark, 1);
  if file_mark <> 254 then
  begin
    save_or_load_goal := false;
    dos_error := 254;
  end
  else
  begin
    transfer(is_summary, 1);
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
    save_or_load_goal := ok;
  end;
end;

{ 0955 }
procedure prompt_goal_file_name(var name: string80);
begin
  unpack_to(packed_06E0, back_screen);
  write_at_attr(5, file_type[is_summary], 25, 45, back_screen);
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  edit_string(name, 80, 36, 45, 25);
end;

{ 09C4 }
function create_or_open_goal_file(loading: byte; var name: string80): boolean;
var
  ok: boolean;
begin
  prompt_goal_file_name(name);
  ok := false;
  if last_key = #27 then
    dos_error := 255
  else if loading <> 0 then
    ok := open_file(name + file_type[is_summary])
  else
    ok := create_file(name + file_type[is_summary]);
  if ok then
    ok := save_or_load_goal(loading);
  create_or_open_goal_file := ok;
end;

{ 0A6B. The next free name: the number after the dash is counted up }
procedure save_goal_file;
var
  dash: word;
  number: word;
  code: word;
  file_name: ^string80;
begin
  with game_state^ do
  begin
    is_summary := boolean(half_over);
    if is_summary then
      file_name := @summary_file
    else
      file_name := @goal_file;
    dash := pos('-', file_name^);
    if (dash <> 0) and (length(file_name^) > dash) then
    begin
      val(copy(file_name^, dash + 1, length(file_name^) - dash), number, code);
      if code = 0 then
        file_name^ := copy(file_name^, 1, dash) + number_to_string(number + 1);
    end;
    repeat
    until create_or_open_goal_file(0, file_name^) or not retry_file_error(false);
    close_file;
  end;
end;

{ 0B7C }
function ask_do_you_want(what: string40): boolean;
begin
  ask_do_you_want := false;
  save_bottom_line;
  draw_message_line(25, 'Do you want ' + what + '? (Y/N)', screen);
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

{ 0C65. Puts the state kept by 15B9 back and lets the match run on from there with the same random numbers }
procedure action_replay;
var
  side_index: shortint;
  i: word;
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
  for side_index := 0 to 1 do
  begin
    countries^[playing[side_index]] := saved_country[side_index];
    with countries^[playing[side_index]] do
    begin
      team_table^[manager] := saved_team[side_index];
      manager_names^[manager] := saved_manager_name[side_index];
      manager_initials^[manager] := saved_manager_initial[side_index];
    end;
    with countries^[playing[side_index]] do
      for i := 1 to 20 do
      begin
        players^[squad[i]] := saved_player[side_index, i];
        player_names^[squad[i]] := saved_player_name[side_index, i];
        initials^[squad[i]] := saved_initial[side_index, i];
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
  for i := 1 to 22 do
  begin
    with pitch[i] do
      if word(at) <> word(off_pitch) then
        word(picture^[at.x, at.y]) := byte((look.ch = #1) and (holder = slot)) + word(look);
  end;
  if word(referee.at) <> word(off_pitch) then
    picture^[referee.at.x, referee.at.y] := referee.look;
  for side_index := 0 to 1 do
  begin
    with marker[side_index] do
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

{ 112C. The two countries of the file take the place of those in the game for as long as it is shown }
procedure view_saved_goal;
var
  side_index: shortint;
  kept_replays: byte;
  i: word;
  kept_turn: word;
  file_name: ^string80;
begin
  is_summary := key = #162;
  if is_summary then
    file_name := @game_state^.summary_file
  else
    file_name := @game_state^.goal_file;
  while not create_or_open_goal_file(1, file_name^) do
    if not retry_file_error(false) then
      exit;
  close_file;
  viewing_file := true;
  kept_turn := game_state^.turn;
  kept_replays := game_state^.replays;
  game_state^.replays := 1;
  playing := saved_playing;
  for side_index := 0 to 1 do
  begin
    kept_country[side_index] := countries^[playing[side_index]];
    with saved_country[side_index] do
    begin
      kept_team[side_index] := team_table^[manager];
      kept_manager_name[side_index] := manager_names^[manager];
      kept_manager_initial[side_index] := manager_initials^[manager];
      for i := 1 to 20 do
      begin
        kept_player[side_index, i] := players^[squad[i]];
        kept_player_name[side_index, i] := player_names^[squad[i]];
        kept_initial[side_index, i] := initials^[squad[i]];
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
    if not is_summary then
    begin
      match_tick_loop(1);
      speaker_off;
      unpack_to(packed_14A6, screen);
      read_key;
    end;
  end;
  for side_index := 0 to 1 do
  begin
    countries^[playing[side_index]] := kept_country[side_index];
    with saved_country[side_index] do
    begin
      team_table^[manager] := kept_team[side_index];
      manager_names^[manager] := kept_manager_name[side_index];
      manager_initials^[manager] := kept_manager_initial[side_index];
      for i := 1 to 20 do
      begin
        players^[squad[i]] := kept_player[side_index, i];
        player_names^[squad[i]] := kept_player_name[side_index, i];
        initials^[squad[i]] := kept_initial[side_index, i];
      end;
    end;
  end;
  match_begun := false;
  in_match := false;
  tactics_locked := 0;
  game_state^.turn := kept_turn;
  game_state^.replays := kept_replays;
  viewing_file := false;
  is_summary := false;
end;

{ 15B9. Kept at every restart: from here a goal can be played again }
procedure snapshot_match_state;
var
  side_index: shortint;
  i: word;
begin
  saved_state := match_state;
  for side_index := 0 to 1 do
  begin
    with countries^[playing[side_index]] do
    begin
      saved_country[side_index] := countries^[playing[side_index]];
      saved_team[side_index] := team_table^[manager];
      saved_manager_name[side_index] := manager_names^[manager];
      saved_manager_initial[side_index] := manager_initials^[manager];
      for i := 1 to 20 do
      begin
        saved_player[side_index, i] := players^[squad[i]];
        saved_player_name[side_index, i] := player_names^[squad[i]];
        saved_initial[side_index, i] := initials^[squad[i]];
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

{ 1829. In the texts #1 stands for the player and #2 for the other one }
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
  bottom: word;
  index: word;
  row: word;
  column: word_ptr;
  at_end: boolean;
begin
  if newest_line <> 0 then
  begin
    copied_picture^ := picture^;
    column := @packed_2E8E;
    column^ := line_list_place[shortint(ball.at.y < 0)];
    bottom := newest_line;
    unpack_to(packed_2E8E, screen);
    unpack_to(packed_3B9A, screen);
    repeat
      index := bottom;
      for row := 17 downto 1 do
      begin
        at_end := commentary[index].text = -1;
        if at_end then
          fill_words(screen^[row + 6, column^ - 399], column^ - 367 - (column^ - 399) + 1, 32)
        else
        begin
          draw_commentary_ring_line(index, row + 6, column^ - 399);
          add_wrapped(index, 1, 200, -1);
        end;
      end;
      read_key;
      case key of
        #172, #173:
          if not at_end then
            for row := 1 to lines_to_scroll[shortint(key = #173)] do
              add_wrapped(bottom, 1, 200, -1);
        #177, #178:
          for row := 1 to lines_to_scroll[shortint(key = #178)] do
            if bottom <> newest_line then
              add_wrapped(bottom, 1, 200, 1);
        #171:
        begin
          while commentary[bottom].text <> -1 do
            add_wrapped(bottom, 1, 200, -1);
          for row := 1 to 17 do
            if bottom <> newest_line then
              add_wrapped(bottom, 1, 200, 1);
        end;
        #176:
          bottom := newest_line;
      end;
    until key in [#13, #27];
    picture^ := copied_picture^;
    key := #0;
  end;
end;

{ 1D4A. A line equal to the last one is not written again }
function write_commentary_line(side_index: shortint; who_slot: word; whom_slot: word; line: shortint): boolean;
var
  next: word;

  { 1C78. The same line about the same players is not written twice in a row }
  function commentary_record_is_new: boolean;
  var
    new_who: word;
    new_whom: word;
  begin
    with commentary[newest_line] do
    begin
      with countries^[playing[side_index]] do
      begin
        if who_slot = 0 then
          new_who := 0
        else
          new_who := squad[who_slot];
        if whom_slot = 0 then
          new_whom := 0
        else
          new_whom := squad[whom_slot];
        commentary_record_is_new := (line <> text) or (new_who <> who) or (new_whom <> whom)
            or (side <> side_index);
      end;
    end;
  end;
begin
  write_commentary_line := false;
  if (newest_line = 0) or commentary_record_is_new then
  begin
    inc(lines_of_side[side_index]);
    add_wrapped(newest_line, 1, 200, 1);
    with commentary[newest_line] do
    begin
      with countries^[playing[side_index]] do
      begin
        text := line;
        if who_slot > 0 then
          who := squad[who_slot]
        else
          who := 0;
        if whom_slot > 0 then
          whom := squad[whom_slot]
        else
          whom := 0;
        side := side_index;
        next := newest_line;
        add_wrapped(next, 1, 200, 1);
        commentary[next].text := -1;
        write_commentary_line := true;
      end;
    end;
  end;
end;

{ 1EB5. Every line also changes the performance of the player it names }
procedure emit_commentary(side_index: shortint; who_slot: word; whom_slot: word; text_number: shortint);
var
  i: integer;

  { 1E53 }
  procedure apply_perf_delta;
  begin
    with pitch[side_base[side_index] + who_slot] do
    begin
      with players^[player] do
        inc(performance, line_performance[text_number]);
    end;
  end;
begin
  apply_perf_delta;
  if write_commentary_line(side_index, who_slot, whom_slot, text_number) then
  begin
    for i := newest_line downto newest_line + (-2) do
      if i > 0 then
        draw_commentary_ring_line(i, 4 - (newest_line - i), 33);
    cells := pointer(picture);
  end;
end;

{ 1F3C }
function best_leader_available(side_index: shortint): word;
var
  i: word;
  candidate: word;
  most: integer;
begin
  with countries^[playing[side_index]] do
  begin
    most := -1;
    for i := 1 to 11 do
      if not player_unavailable(squad[i]) and (most < player_leadership(squad[i])) then
      begin
        candidate := squad[i];
        most := player_leadership(candidate);
      end;
    best_leader_available := candidate;
  end;
end;

{ 1FDD }
procedure pick_marker_by_skill(side_index: shortint; skill_number: word; role: word);
var
  i: word;
  candidate: word;
begin
  taker[side_index, role] := 0;
  for i := without_keeper[shortint(role = 5)] + 1 to 11 do
  begin
    candidate := side_base[side_index] + i;
    with pitch[candidate] do
      if not player_unavailable(player) and ((taker[side_index, role] = 0)
          or (skill(skill_number) > pitch[pitch_slot_of_player(taker[side_index, role])].skill(skill_number))) then
        taker[side_index, role] := player;
  end;
end;

{ 20E3 }
procedure assign_marking_slots;
var
  side_index: shortint;
  managed: boolean;
  i: word;
begin
  for side_index := 0 to 1 do
  begin
    with countries^[playing[side_index]] do
    begin
      managed := is_managed(playing[side_index]);
      if not managed or not match_begun then
      begin
        if not managed then
          taker[side_index, 1] := best_leader_available(side_index);
        for i := 2 to 5 do
          pick_marker_by_skill(side_index, without_keeper[i], i);
      end
      else if match_begun and (player_unavailable(taker[side_index, 1])
          or (taker_squad_index(side_index, 1) > 11)) then
        taker[side_index, 1] := choose_captain_or_taker(side_index, 1);
      for i := 1 to 11 do
      begin
        with pitch[side_base[side_index] + i] do
          inc(extra, player_leadership(taker[side_index, 1]) * 2);
      end;
    end;
  end;
end;

{ 230C }
procedure resort_pitch_and_bench;
var
  side_index: shortint;
  j: word;
  i: word;
  saved: array[1..13] of byte;

  { 2218. Moves all that is kept by place in the squad }
  procedure swap_squad_slots;
  begin
    with countries^[playing[side_index]] do
    begin
      swap_bytes(squad[j], squad[i], 2);
      swap_bytes(morale_before[side_index, j], morale_before[side_index, i], 1);
      swap_bytes(marking[side_index, j], marking[side_index, i], 2);
    end;
  end;
begin
  for side_index := 0 to 1 do
  begin
    with countries^[playing[side_index]] do
    begin
      for j := 1 to 11 do
      begin
        with players^[squad[j]] do
          if player_unavailable(squad[j]) then
            saved[j] := 14
          else
            saved[j] := position;
      end;
      for i := 1 to 10 do
        for j := i + 1 to 11 do
          if saved[j] < saved[i] then
          begin
            swap_squad_slots;
            swap_bytes(saved[j], saved[i], 1);
            swap_bytes(pitch[side_base[side_index] + j], pitch[side_base[side_index] + i], 22);
            if holder = side_base[side_index] + j then
              holder := side_base[side_index] + i
            else if holder = side_base[side_index] + i then
              holder := side_base[side_index] + j;
            if challenger = side_base[side_index] + j then
              challenger := side_base[side_index] + i
            else if challenger = side_base[side_index] + i then
              challenger := side_base[side_index] + j;
            if nearest = side_base[side_index] + j then
              nearest := side_base[side_index] + i
            else if nearest = side_base[side_index] + i then
              nearest := side_base[side_index] + j;
          end;
      for j := side_base[side_index] + 1 to side_base[side_index] + 11 do
        pitch[j].bind(j);
      for i := 12 to 19 do
        for j := i + 1 to 20 do
          if players^[squad[j]].position < players^[squad[i]].position then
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

{ 261A. 0..15, the next one drawn ahead }
function draw_table_byte: integer;
begin
  draw_table_byte := foul_draws[foul_draw];
  if foul_draw = 255 then
    foul_draw := 1
  else
    inc(foul_draw);
end;

{ 2648. 255 numbers drawn ahead for 261A; the number of the fixture is the seed }
procedure reseed_foul_draws;
var
  i: word;
  number: word;
begin
  with game_state^ do
  begin
    number := next_fixture;
    rng_word_ptr^ := (years + 1) * number;
    for i := 1 to 255 do
      foul_draws[i] := random_1_to_n(16) - 1;
    foul_draw := playing[1];
  end;
end;

{ 26A0 }
procedure raise_flag(raised: boolean);
begin
  if raised then
    word(flag.look) := $EAF
  else
    word(flag.look) := $EAE;
  flag_up := 1;
end;

{ 26C2 }
procedure lower_flag;
begin
  flag.hide;
  flag_up := 0;
end;

{ 26D7. A player's own tactic (bits 5..8 say that there is one) goes before the team's }
function footballer.tactic(number_of_tactic: word): boolean;
begin
  if (number_of_tactic < 5) and test_bit(number_of_tactic + 4, players^[player].tactics) then
    tactic := test_bit(number_of_tactic, players^[player].tactics)
  else
    tactic := test_bit(number_of_tactic, countries^[playing[shortint(side)]].team_tactics);
end;

{ 278A. What the skill is worth now: from the condition, half if out of position, and at home a sixteenth more. Kicking,
  heading, shooting and penalties, and keeping against a penalty or free kick, get the extra of manager and captain }
function footballer.skill(skill_number: word): word;
var
  condition: word;
  value: word;
begin
  with players^[player] do
  begin
    if morale < 32 then
      condition := morale + 1
    else
      condition := 0;
    if skill_number >= 12 then
      inc(condition, 32)
    else
      inc(condition, energy);
    value := derived_skill(player, skill_number);
    if misplaced <> 0 then
      value := value div 2;
    condition := condition * value div 256 + value div 4;
    if (skill_has_extra[skill_number] <> 0) or (skill_number = 1) and (ball_event in [3..4]) then
      inc(condition, extra);
    if (slot < 12) and (second_is_host <> 0) then
      inc(condition, condition div 16);
    skill := condition;
  end;
end;

{ 287C }
function footballer.succeeds(skill_number: word): boolean;
begin
  succeeds := not random_is_one(skill(skill_number) div 32 + 1);
end;

{ 28B2 }
function all_players_in_state(wanted: byte): boolean;
var
  i: word;
  count: word;
begin
  count := 0;
  for i := 1 to 22 do
  begin
    with pitch[i] do
      if (state = wanted) or (holder = i) or (challenger = i) or unavailable then
        inc(count);
  end;
  all_players_in_state := count = 22;
end;

{ 2929 }
procedure fill_pitch_state(new_state: byte);
var
  i: word;
begin
  for i := 1 to 22 do
    pitch[i].state := new_state;
end;

{ 2956 }
function footballer.unavailable: boolean;
begin
  unavailable := player_unavailable(player);
end;

{ 2974. True for side 1, which plays in slots 1 to 11 }
function footballer.side: boolean;
begin
  side := slot < 12;
end;

{ 2996 }
function ball_holder_is_side1: boolean;
begin
  ball_holder_is_side1 := holder < 12;
end;

{ 29B3 }
function holder_is_past_keeper: boolean;
begin
  shot_is_good := byte(abs(pitch[holder].at.y) >= abs(pitch[side_base[shortint(not ball_holder_is_side1)]
      + 1].at.y));
  holder_is_past_keeper := boolean(shot_is_good);
end;

{ 2A15 }
procedure advance_unavailable_ball_slot;
begin
  if holder > 0 then
    while pitch[holder].unavailable do
      add_wrapped_byte(holder, side_base[shortint(ball_holder_is_side1)] + 2,
          side_base[shortint(ball_holder_is_side1)] + 11, 1);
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
procedure commentary_with_ball_slot(text_number: byte);
begin
  emit_commentary(shortint(ball_holder_is_side1), pitch[holder].number, second_slot_in_side, text_number);
end;

{ 2AD4 }
procedure commentary_with_both_slots(text_number: byte);
begin
  emit_commentary(shortint(challenger < 12), second_slot_in_side, pitch[holder].number, text_number);
end;

{ 2B0F }
procedure commentary_plain(text_number: byte);
begin
  emit_commentary(1, 0, 0, text_number);
end;

{ 2B28 }
procedure footballer.comment(text_number: byte);
begin
  emit_commentary(shortint(side), number, 0, text_number);
end;

{ 2B51 }
function footballer.on_ball_side: boolean;
begin
  on_ball_side := side = ball_holder_is_side1;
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

{ 2BE5. 1 or -1. The sides change ends when the minutes left pass half_length }
function footballer.direction_of_play: shortint;
begin
  direction_of_play := step[shortint(side xor (minutes_left > half_length))];
end;

{ 2C29 }
function footballer.idle: boolean;
begin
  idle := (holder = slot) and (ball.loose = 0);
end;

{ 2C54 }
function footballer.in_own_half: boolean;
begin
  in_own_half := at.y * direction_of_play < 0;
end;

{ 2C86. The same place seen by a team that plays the other way }
function footballer.mirrored(place: point): word;
begin
  place.y := place.y * direction_of_play;
  place.x := place.x * direction_of_play;
  mirrored := word(place);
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
function footballer.ball_ahead_by(distance: word): boolean;
begin
  ball_ahead_by := ball.at.y * direction_of_play > distance + at.y * direction_of_play;
end;

{ 2D6D }
function footballer.ahead_of_ball_by(distance: word): boolean;
begin
  ahead_of_ball_by := distance + ball.at.y * direction_of_play < at.y * direction_of_play;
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
function footballer.in_own_goal_area(place: point): boolean;
begin
  in_own_goal_area := (place.y * direction_of_play < 0) and (abs(place.y) >= 33) and (abs(place.x) <= 2);
end;

{ 2E82 }
function in_penalty_strip(place: point): boolean;
begin
  in_penalty_strip := (abs(place.y) >= 25) and (abs(place.x) <= 5);
end;

{ 2EB8 }
function footballer.in_own_goal_strip(place: point): boolean;
begin
  in_own_goal_strip := (place.y * direction_of_play < 0) and in_penalty_strip(place);
end;

{ 2EF0 }
function footballer.in_other_goal_strip(place: point): boolean;
begin
  in_other_goal_strip := (place.y * direction_of_play > 0) and in_penalty_strip(place);
end;

{ 2F28 }
function footballer.in_attack_zone: boolean;
begin
  in_attack_zone := not in_own_half and (abs(at.y) >= players^[player].position + 12)
      and (abs(at.x) <= cross_depth[shortint(abs(at.y) > 28)]);
end;

{ 2FB1. Of each side the nearest to the ball, and the nearest who is behind it }
procedure find_nearest_to_ball;
var
  side_index: shortint;
  i: word;
  least: word;
  least_behind: word;
  distance: word;
begin
  for side_index := 0 to 1 do
  begin
    nearest_of_side[side_index] := 0;
    nearest_behind[side_index] := 0;
    least := 100;
    least_behind := 100;
    for i := 2 to 11 do
    begin
      with pitch[side_base[side_index] + i] do
        if not unavailable and (holder <> slot) and (state <> recovering) then
        begin
          distance := abs(at.y - ball.at.y) + abs(at.x - ball.at.x);
          if distance < least then
          begin
            nearest_of_side[side_index] := slot;
            least := distance;
          end;
          if (at.y * direction_of_play < ball.at.y * direction_of_play) and (distance < least_behind) then
          begin
            nearest_behind[side_index] := slot;
            least_behind := distance;
          end;
        end;
    end;
  end;
end;

{ 30EA }
function footballer.slot_of_mate(mate: word): word;
begin
  slot_of_mate := side_base[shortint(side)] + mate;
end;

{ 3111. Prefers a near or a far man, by tactic 3 }
function footballer.pass_target: word;
var
  i: word;
  best: word;
  best_distance: word;
  distance: word;
  long: shortint;
begin
  long := shortint(tactic(long_passes) or in_own_half and not is_keeper_slot(slot));
  distance := pass_distance[long] + draw_table_byte;
  best := slot;
  for i := slot_of_mate(11) downto slot_of_mate(2) do
    if (slot <> i) and not pitch[i].unavailable and not pitch[i].ball_ahead_by(10)
        and (pitch[i].state <> recovering) then
    begin
      best_distance := distance;
      distance := abs(pitch[i].at.y - at.y) + abs(pitch[i].at.x - at.x);
      if ((distance > best_distance) = boolean(long)) and ((slot = best) or random_coin_flip) then
        best := pitch[i].slot
      else
        distance := best_distance;
    end;
  if slot = best then
    for i := slot_of_mate(2) to slot_of_mate(11) do
      if (slot <> i) and not pitch[i].unavailable then
        best := pitch[i].slot;
  pass_target := best;
end;

{ 3323 }
procedure footballer.pass;
begin
  move_ball_to(pass_target);
end;

{ 34C1. Finds the steps and the time for the ball to get to a place, and where it lands }
procedure footballer.launch_ball(destination: word; event: word);
var
  way: point;
  unused_6: array[1..4] of byte;

  { 333F. The first team mate who is behind the marker line in the other half when the ball is played. It is only
    remembered here; the whistle comes later (384C and others) }
  procedure mark_offside_candidate;
  var
    i: word;
  begin
    if in_play = 0 then
      in_play := 1
    else
      for i := slot_of_mate(1) to slot_of_mate(11) do
        if (pitch[i].slot <> slot) and (offside_slot = 0) and (pitch[i].slot <> thrower)
            and (abs(pitch[i].at.y) > abs(marker[shortint(not ball_holder_is_side1)].at.y))
            and ((pitch[i].at.y > 0) = (pitch[i].direction_of_play > 0)) and (pitch[i].timer = 0) then
        begin
          offside_slot := i;
          offside_place := pitch[i].at;
          line_drawn := 0;
          exit;
        end;
  end;
begin
  direction := 5;
  word(way) := destination;
  ball.loose := 1;
  holder := slot;
  dec(way.x, ball.at.x);
  dec(way.y, ball.at.y);
  ball.dx := 0;
  ball.dy := 0;
  if abs(way.x) > abs(way.y) then
  begin
    ball.dx := step[shortint(way.x > 0)];
    ball.timer := abs(way.x);
    if abs(way.y) >= abs(way.x) div 2 then
    begin
      ball.dy := step[shortint(way.y > 0)];
      inc(ball.timer, abs(way.y));
    end;
  end
  else
  begin
    ball.dy := step[shortint(way.y > 0)];
    ball.timer := abs(way.y);
    if (abs(way.x) > 0) and (abs(way.x) >= abs(way.y) div 2) then
    begin
      ball.dx := step[shortint(way.x > 0)];
      inc(ball.timer, abs(way.x));
      if abs(way.y) >= abs(way.x) div 2 then
        ball.dy := ball.dy * 2;
    end;
  end;
  if event = 6 then
    if ball.timer > 20 then
      event := 7
    else if is_keeper_slot(slot) and in_own_goal_strip(ball.at) then
      event := 8;
  ball_event := event;
  if event in [1..2] then
    ball.timer := max(ball.timer + 5, (extra + skill(event_skill[event])) div 3)
  else if event in [3..4] then
    ball.timer := max(ball.timer + 5, skill(event_skill[event]) div 3)
  else if (event <> 8) and (ball.timer > 1) and (holder <> challenger) and not succeeds(event_skill[event]) then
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

{ 384C. A pass. The ball is aimed a little ahead of the receiver; a player who passes to himself dribbles. The event
  and the distance choose the line of commentary }
procedure footballer.move_ball_to(receiver: word);
var
  aim: point;
  unused_4: array[1..2] of byte;
begin
  if offside_slot > 0 then
    offside
  else
  begin
    aim := pitch[receiver].at;
    if not pitch[receiver].in_own_goal_strip(aim) then
    begin
      if slot = receiver then
      begin
        inc(aim.y, direction_of_play * (draw_table_byte + 1) div 2);
        ball.flying := 0;
      end
      else if abs(aim.y) < 25 then
        inc(aim.y, direction_of_play * random_1_to_n(players^[pitch[receiver].player].position) div 4);
      pitch[receiver].state := playing_on;
      challenger := receiver;
      if exact_pass <> 0 then
        launch_ball(word(aim), 11)
      else
        launch_ball(word(aim), 6);
      aim := landing;
      if (slot = receiver) and (ball.dy <> 0) and random_is_one(3) then
      begin
        if ball.timer > 2 then
          ball.timer := ball.timer div 3;
        aim := ball.at;
        ball.dx := step[shortint(random_coin_flip)];
        inc(ball.dy, step[shortint(ball.dy > 0)]);
        inc(aim.y, ball.dy * ball.timer);
        inc(aim.x, ball.dx * ball.timer);
        if not on_pitch(aim) and succeeds(dribbling) then
          if abs(aim.x) > 8 then
            ball.dx := 0
          else
            inc(ball.dy, step[shortint(ball.dy < 0)]);
        aim := ball.at;
        inc(aim.y, ball.dy * ball.timer);
        inc(aim.x, ball.dx * ball.timer);
      end;
      ball.flying := shortint((ball.travel > 20) or (challenger <> holder) and (ball.travel > 10)
          and random_coin_flip);
      if exact_pass = 0 then
        if challenger = 0 then
          commentary_with_ball_slot(pass_line[shortint(random_coin_flip)])
        else if challenger = holder then
          commentary_with_ball_slot(long_pass_line[shortint(on_pitch(aim))])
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
  aim: point;
begin
  aim := ball.at;
  inc(aim.y, direction_of_play * max(30, random_1_to_n(skill(kicking) div 4)));
  challenger := 255;
  launch_ball(word(aim), 10);
  ball.flying := 1;
  commentary_with_ball_slot(cross_line[shortint(challenger = 0)]);
  challenger := 0;
end;

{ 3B9E }
procedure footballer.throw_to(receiver: word);
begin
  challenger := receiver;
  launch_ball(word(pitch[receiver].at), half_event[shortint(in_own_half)]);
  commentary_with_ball_slot(3);
  ball.flying := shortint(random_coin_flip);
  begin_recovery;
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
procedure count_on_target(side_index: shortint);
begin
  if half_over = 0 then
    inc(match_stats[side_index, on_target]);
end;

{ 3C3F }
procedure footballer.shoot(text_number: byte; event: word);
begin
  challenger := 0;
  if event <> 2 then
    inc(ball.at.x, byte(random_coin_flip) - byte(random_coin_flip));
  shot_is_good := byte((shootout = 0) and (succeeds(shot_skill[shortint(event = 2)]) or random_is_one(4)
      or holder_is_past_keeper));
  launch_ball(mirrored(goal_mouth), event);
  commentary_with_ball_slot(text_number);
  if half_over = 0 then
    inc(match_stats[shortint(side), shots]);
  ball.flying := shortint((event = 2) or random_coin_flip and (event = 4) or random_is_one(3));
end;

{ 3D38 }
procedure find_cross_target(var aim: point; not_slot: word);
var
  i: word;
begin
  for i := side_base[shortint(ball_holder_is_side1)] + 2 to side_base[shortint(ball_holder_is_side1)] + 11 do
  begin
    with pitch[i] do
      if (slot <> not_slot) and (players^[player].position in [centre_back, centre_forward])
          and not player_unavailable(player)
          and in_other_goal_strip(at) then
      begin
        aim := at;
        exit;
      end;
  end;
end;

{ 3DF6 }
procedure footballer.cross;
var
  aim: point;
begin
  word(aim) := 0;
  find_cross_target(aim, slot);
  if word(aim) = 0 then
  begin
    aim.x := step[shortint(at.x < 0)] * (draw_table_byte div 4 + 4);
    aim.y := step[shortint(at.y > 0)] * (random_1_to_n(10) + 24);
  end;
  challenger := 255;
  launch_ball(word(aim), 5);
  commentary_with_ball_slot(clearance_line[shortint(challenger = 0)]);
  challenger := 0;
  ball.flying := shortint(not random_is_one(8));
  begin_recovery;
end;

{ 3EC5 }
procedure footballer.take_shot(text_number: byte);
begin
  shoot(text_number, 1);
end;

{ 3EDF }
procedure footballer.take_header;
begin
  shoot(20, 2);
end;

{ 3EF8 }
procedure footballer.long_kick(event: word);
var
  aim: point;
  goal_kick: shortint;
begin
  challenger := 0;
  aim := ball.at;
  goal_kick := shortint(event = 9);
  inc(aim.y, direction_of_play * max(kick_length[goal_kick], random_1_to_n(skill(kick_skill[goal_kick]) div
      kick_divisor[goal_kick])));
  launch_ball(word(aim), kick_event[goal_kick]);
  ball.flying := 1;
  if goal_kick <> 0 then
    commentary_with_ball_slot(23)
  else
    commentary_with_ball_slot(24);
end;

{ 3FAD }
procedure footballer.clear_ball(event: word);
var
  aim: point;
begin
  if random_coin_flip or is_keeper_slot(slot) then
  begin
    aim.x := step[shortint(at.x > 0)] * 12;
    aim.y := step[shortint(at.y > 0)] * random_1_to_n(40);
  end
  else
  begin
    aim.x := step[shortint(at.x > 0)] * (random_1_to_n(8) + 2);
    aim.y := step[shortint(at.y > 0)] * 50;
  end;
  launch_ball(word(aim), event);
  ball.flying := 1;
  if event = 11 then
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
        ball_holder_is_side1)].at.y)) and (abs(at.y) < 35) and (abs(at.x) < 4);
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
  side_index: shortint;
  i: word;
  previous: word;
begin
  previous := side_base[side_index] + 1;
  for side_index := 0 to 1 do
    for i := side_base[side_index] + 1 to side_base[side_index] + 11 do
    begin
      with pitch[i] do
      begin
        post := start_post[players^[player].position];
        if (side_base[side_index] + 1 < i) and (word(pitch[previous].post) = word(post)) then
          if abs(post.x) > 4 then
          begin
            dec(post.x, step[shortint(post.x > 0)] * 3);
            dec(pitch[previous].post.y, 3);
          end
          else
          begin
            inc(post.x, 3);
            dec(pitch[previous].post.x, 3);
          end;
        previous := i;
      end;
    end;
end;

{ 42CB }
function footballer.line: word;
begin
  with players^[player] do
    if position = goalkeeper then
      line := 4
    else
      line := group_of_line[shortint(position > right_back), shortint((position > right_winger)
          or tactic(push_forward) and on_ball_side)];
end;

{ 4354 }
procedure footballer.go_to_post;
begin
  case players^[player].position of
    goalkeeper:
      offset.x := 0;
    striker:
      if state = at_corner then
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
function footballer.near_post(place: point): boolean;
var
  corner: point;
begin
  corner := post;
  if state <> at_corner then
    inc(corner.y, near_post_depth[players^[player].position]);
  near_post := (abs(place.x - corner.x) < 4) and (abs(place.y - corner.y * direction_of_play) < 9);
end;

{ 44C1 }
function footballer.near_player(place: point): boolean;
begin
  near_player := (state <> recovering) and (holder <> slot) and (abs(place.x - at.x) < 4)
      and (abs(place.y - at.y * direction_of_play) < 6);
end;

{ 474D }
procedure footballer.adjust_depth;
var
  unused_2: array[1..2] of byte;

  { 4532 }
  function depth_step_attack: shortint;
  begin
    depth_step_attack := 0;
    if offset.y < attack_depth[shortint(tactic(offside_trap)), line] then
      case line of
        1:
          depth_step_attack := shortint(ball_ahead_by(0) or tactic(push_forward) or random_coin_flip);
        2:
          depth_step_attack := shortint(ball_ahead_by(0) or tactic(push_forward));
        3:
          depth_step_attack := shortint(ball_ahead_by(30) or tactic(offside_trap));
      end;
  end;

  { 4649 }
  function depth_step_defend: shortint;
  begin
    depth_step_defend := 0;
    if offset.y > defence_depth[shortint(tactic(full_pitch)), shortint(tactic(stand_ground)), line] then
      case line of
        1:
          depth_step_defend := shortint(ahead_of_ball_by(15));
        2:
          depth_step_defend := shortint(ahead_of_ball_by(0));
        3:
          depth_step_defend := shortint(not ball_ahead_by(10) or (number = 2)
              or (players^[player].position = sweeper));
      end;
  end;
begin
  if on_ball_side and ((players^[player].position > right_back) or ball_ahead_by(0)) then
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
  aim: point;
  opponent: word;

  { 47C5. The opponent to mark, by the choice of the manager or by the place in the formation }
  function choose_marking_target: boolean;
  var
    i: word;
    range: word;
    opponent_player: word;
    other_side: shortint;
  begin
    with countries^[playing[shortint(ball_holder_is_side1)]] do
    begin
      choose_marking_target := false;
      other_side := shortint(ball_holder_is_side1);
      opponent_player := marking[shortint(other_side = 0), slot - side_base[shortint(other_side = 0)]];
      if opponent_player = 0 then
      begin
        i := 2;
        while i < 12 do
        begin
          if not player_unavailable(squad[i]) and near_post(pitch[side_base[other_side] + i].at) then
            opponent_player := squad[i];
          inc(i);
        end;
      end;
      if opponent_player <> 0 then
      begin
        i := 2;
        while i < 12 do
        begin
          if (squad[i] = opponent_player) and not player_unavailable(squad[i]) then
          begin
            opponent := side_base[other_side] + i;
            aim := pitch[opponent].at;
            if pitch[opponent].in_own_half then
              exit;
            range := 1;
            if pitch[opponent].skill(feinting) > skill(man_marking) then
              inc(range, (pitch[opponent].skill(feinting) - skill(man_marking)) div 16);
            dec(aim.y, direction_of_play * random_1_to_n(range));
            choose_marking_target := true;
            exit;
          end
          else
            inc(i);
        end;
        marking[shortint(other_side = 0), slot - side_base[shortint(other_side = 0)]] := 0;
      end;
    end;
  end;
begin
  with players^[player] do
    if on_ball_side then
    begin
      if energy_chance or (position = sweeper) and not ball_ahead_by(10) then
        go_to_post;
    end
    else
    begin
      go_to_post;
      if is_keeper_slot(slot) then
      begin
        if (in_play <> 0) and (in_own_goal_area(ball.at) or tactic(push_forward)
            and holder_in_advanced_central_strip) then
          target := ball.at;
      end
      else if choose_marking_target and ((in_play <> 0) or (holder <> opponent)) and (energy > random_1_to_n(6))
          and (tactic(full_pitch) or (aim.y * direction_of_play < 0)) then
        target := aim;
    end;
end;

{ 4B64. The place in the formation moves with the ball, by position and by tactics 5, 6 and 7 }
procedure footballer.choose_destination;
begin
  if is_keeper_slot(slot) then
    word(target) := mirrored(post)
  else
  begin
    if (state = at_corner) or (state = at_free_kick) and (ball.at.y * direction_of_play > 20) then
    begin
      if on_ball_side then
      begin
        if players^[player].position in [sweeper, left_back..defensive_midfield] then
          offset.y := abs(post.y) + draw_table_byte
        else
          offset.y := 38 - post.y - draw_table_byte;
      end
      else
        offset.y := -38 - post.y + draw_table_byte;
    end
    else if on_ball_side then
    begin
      offset.y := max(20, attack_depth[shortint(tactic(offside_trap)), line]);
      if ahead_of_ball_by(40) then
        offset.y := -direction_of_play;
    end
    else
    begin
      offset.y := defence_depth[shortint(tactic(full_pitch)), shortint(tactic(stand_ground)), line];
      clamp_shortint(offset.y, 0, min(42, abs(ball.at.y) * 2));
    end;
    follow_opponent;
  end;
end;

{ 4D3F }
procedure footballer.begin_recovery;
begin
  if is_keeper_slot(slot) and not in_own_goal_strip(at) then
    exit;
  state := recovering;
  target := at;
  timer := draw_table_byte + 4;
  if is_keeper_slot(slot) then
    inc(timer, 10);
end;

{ 4DA9 }
function footballer.would_foul: boolean;
begin
  would_foul := (random_is_one(18 - player_hardness(player)) or tactic(go_in_hard))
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
          left_back, right_back:
            if tactic(push_forward) then
              move_ball_to(slot)
            else
              pass;
          left_midfield, right_midfield:
            if tactic(push_forward) and not random_is_one(3) then
              move_ball_to(slot)
            else
              pass;
          left_winger, right_winger:
            move_ball_to(slot);
          striker, centre_forward:
            if random_is_one(striker_shot_chance[shortint(position = centre_forward)]) then
              pass
            else
              move_ball_to(slot);
        else
          pass;
        end;
  end;

  { 5049. What he does with the ball: a goalkeeper walks to the edge of his area and kicks, the others shoot when near
    enough, clear when too deep, pass or go on. False if he has not got it }
  function on_the_ball: boolean;
  var
    unused_4: array[1..3] of byte;

    { 500C }
    function defending_keeper_is_recovering: boolean;
    begin
      defending_keeper_is_recovering := pitch[side_base[shortint(not ball_holder_is_side1)] + 1].state = recovering;
    end;
  begin
    if idle then
    begin
      on_the_ball := true;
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
          if defending_keeper_is_recovering or (abs(at.x) < 2) and (at.y * direction_of_play > draw_table_byte
              + 20) then
            if ball.flying <> 0 then
              take_header
            else
              take_shot(17);
          if ball.flying <> 0 then
            ball.flying := 0;
        end
        else if in_attack_zone and ((ball.flying <> 0) or defending_keeper_is_recovering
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
        else if tactic(quick_pass) and random_coin_flip or random_is_one(players^[player].energy div 2) then
          holder_action_choice;
      end;
    end
    else
      on_the_ball := false;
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

    { 539F. A won tackle: he takes the ball, clears it, or it runs loose }
    procedure win_ball;
    begin
      if not is_keeper_slot(holder) then
      begin
        pitch[holder].begin_recovery;
        if ball.flying = 0 then
          beep(100, 5);
        if (ball.flying = 0) and (random_coin_flip or succeeds(tackling)) then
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

    { 5474. The skills of both are drawn against each other }
    function tackle_roll: boolean;
    begin
      tackle_roll := false;
      if random_1_to_n(skill(control_skill[ball.flying]) * control_factor[shortint((ball.flying <> 0)
          or not in_own_half)]) > random_1_to_n(pitch[holder].skill(hold_skill[ball.flying])) then
      begin
        win_ball;
        tackle_roll := true;
      end;
    end;

    { 5513. The tackle would be a foul: half of the time it is, and otherwise it succeeds }
    function challenge_foul_gate: boolean;
    begin
      challenge_foul_gate := false;
      if would_foul then
      begin
        if random_coin_flip then
          watched_foul_sequence(slot)
        else
          win_ball;
        challenge_foul_gate := true;
      end;
    end;
  begin
    challenge_duel := false;
    if (in_play = 0) or not at_ball and (word(pitch[holder].at) <> word(at)) or on_ball_side or (ball.loose <> 0)
        or is_keeper_slot(holder) or in_attack_zone or (at.y * direction_of_play > 0) and not succeeds(tackling) then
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
        begin_recovery;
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
      raise_flag(pitch[offside_slot].direction_of_play < 0);
      if line_drawn = 0 then
        commentary_plain(66);
      line_drawn := 1;
    end;
  end;

  { 5729 }
  function chase_ball_gate: boolean;
  begin
    chase_ball_gate := not is_keeper_slot(slot) and not on_ball_side and in_own_goal_strip(ball.at)
        and (in_other_goal_strip(at) or not tactic(stand_ground));
  end;
begin
  if offside_call or on_the_ball or pass_receiver_destination or challenge_duel then
    exit;
  if is_keeper_slot(holder) and (ball.loose = 0) then
    choose_destination
  else
  begin
    if (ball_event = 5) and (ball.timer > 0) then
      target := ball.at
    else if (in_play <> 0) and ((challenger = 0) or (number = 2) or (players^[player].position = sweeper))
        and ((ball.loose <> 0) or not on_ball_side) and (chase_ball_gate
        or (nearest_of_side[shortint(side)] = slot) or (nearest_behind[shortint(side)] = slot)
        or (challenger = 0) and near_player(ball.at)) then
      target := ball.at
    else
      follow_opponent;
    adjust_depth;
    if ball.loose <> 0 then
      meet_ball;
  end;
end;

{ 58E1 }
procedure footballer.recover;
begin
  if is_keeper_slot(slot) and (ball.loose <> 0) and (ball.timer = 0) then
    state := playing_on
  else if timer > 0 then
    dec(timer)
  else
    state := playing_on;
  target := at;
end;

{ 59B3 }
function check_woodwork: boolean;

  { 593B }
  procedure woodwork_bounce(text_number: byte);
  begin
    if random_is_one(woodwork_chance[shootout]) then
    begin
      if (ball_event = 5) or (text_number = 27) and random_coin_flip then
        exit;
      ball.dy := -ball.dy;
      ball.dx := -ball.dx;
      ball.timer := max(1, ball.timer div 4);
      commentary_with_ball_slot(text_number);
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

{ 5B36. A player at the ball with an opponent, or a goalkeeper with a shot }
procedure footballer.duel;
var
  old_holder: word;
  skill_number: word;
  shot: word;
  text_number: byte;

  { 5A33 }
  procedure saved_line(text_number: byte);
  begin
    holder := slot;
    commentary_with_ball_slot(text_number);
    if half_over = 0 then
      inc(match_stats[shortint(side), saves])
    else
      holder := old_holder;
    shootout := 0;
    if half_over = 0 then
      ball_event := 0;
  end;

  { 5A8E. He holds it, and clears it if he is outside his area }
  procedure write_save_line;
  begin
    if half_over <> 0 then
      ball.timer := 0
    else
      take_possession;
    saved_line(29);
    if in_own_goal_strip(at) then
      begin_recovery
    else
      clear_ball(9);
  end;
begin
  if (in_play <> 0) or (shootout <> 0) then
    if not on_ball_side then
    begin
      old_holder := holder;
      if ball.loose = 0 then
      begin
        if not in_own_goal_strip(at) then
          text_number := 11
        else if ball.flying <> 0 then
          text_number := 65
        else
          text_number := 13;
        comment(text_number);
        if (ball.flying <> 0) and (random_1_to_n(skill(keeping) * 2) > random_1_to_n(pitch[holder].skill(heading)))
            or (ball.flying = 0) and (random_1_to_n(byte(text_number <> 11)
            + skill(keeping) * 1) > random_1_to_n(pitch[holder].skill(dribbling))) then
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
          begin_recovery;
        end;
      end
      else
      begin
        if shootout <> 0 then
          skill_number := 1
        else
          skill_number := save_skill_1[shortint(ball_event in [5..7])];
        if shootout = 0 then
          shot := 0
        else if not random_is_one(3) then
          exit
        else
          shot := pitch[holder].skill(save_skill_2[shortint(ball_event = 4)]) div 2;
        if not in_own_goal_strip(at) then
          clear_ball(9)
        else if (ball.timer = 0) or (random_1_to_n(skill(skill_number)) > shot
            + random_1_to_n(ball.travel * 4)) then
        begin
          if (half_over = 0) and (ball_event in [1..4]) then
            count_on_target(shortint(ball_holder_is_side1));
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
  aim: point;
  i: word;
  part: array[1..2] of shortint absolute aim;
begin
  aim := at;
  for i := 1 to 2 do
    inc(part[i], step[shortint(random_coin_flip)] * (random_1_to_n(bounce_range[ball.flying]) + 2));
  take_possession;
  launch_ball(word(aim), 6);
end;

{ 5EAB }
procedure footballer.loose_ball;
begin
  take_possession;
  commentary_with_ball_slot(32);
  find_nearest_to_ball;
  exact_pass := 1;
  move_ball_to(nearest_of_side[shortint(ball_holder_is_side1)]);
  exact_pass := 0;
end;

{ 6188 }
procedure footballer.meet_ball;
var
  far: boolean;

  { 5F8A }
  procedure react_off_ball;

    { 5F06. A shot in the air is deflected; any other high ball is just loose }
    procedure deflection;
    var
      was_flying: byte;
      ours: shortint;
    begin
      was_flying := ball.flying;
      ours := shortint(on_ball_side);
      if (was_flying <> 0) and not (ball_event in [1..4]) then
        loose_ball
      else
      begin
        deflect;
        if was_flying <> 0 then
          commentary_with_ball_slot(32)
        else
          commentary_with_ball_slot(save_line[ours]);
        ball.flying := shortint(random_coin_flip);
      end;
    end;
  begin
    if (on_ball_side or not is_keeper_slot(holder) or (ball.timer <= 0)) and ((in_play <> 0)
        or (shootout <> 0)) then
    begin
      far := ball.travel > 10;
      if ball.flying <> 0 then
      begin
        if not far and succeeds(heading) then
          if in_own_goal_strip(ball.at) then
            choose_clearance
          else if in_other_goal_strip(ball.at) then
            take_header
          else
            deflection;
      end
      else if far then
      begin
        if succeeds(tackling) then
          deflection;
      end
      else if not far and in_attack_zone and succeeds(control) and random_is_one(volley_chance[shortint(on_ball_side)])
          then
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
  if (quick = 0) and (state <> recovering) and at_ball then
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
    holder := side_base[shortint(ball_holder_is_side1)] + 10
  else
    holder := side_base[shortint(not ball_holder_is_side1)] + 10;
  own_goal := 0;
  advance_unavailable_ball_slot;
  fill_pitch_state(lining_up);
end;

{ 6240 }
procedure footballer.wait_for_kick_off;
begin
  if own_goal <> 0 then
    restart_kick_off
  else if slot <> holder then
  begin
    if goals_scored[shortint(ball_holder_is_side1)] >= goals_scored[shortint(not ball_holder_is_side1)] then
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
      holder := random_1_to_n(10) + 1 + side_base[shortint(ball_holder_is_side1)];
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
procedure record_goal(side_index: shortint; scorer_slot: word; when: word);
var
  scorer_side: shortint;
begin
  with pitch[scorer_slot] do
  begin
    if own_goal <> 0 then
      commentary_with_ball_slot(39)
    else
    begin
      commentary_with_ball_slot(38);
      inc(players^[player].goals);
      if fixture_kind_in_result_set(match^) then
        update_top_scorers(player, countries^[playing[side_index]].group);
    end;
    change_form(step[shortint(own_goal = 0)], 1);
    scorer_side := side_index;
    if own_goal <> 0 then
      side_index := shortint(side_index = 0);
    if scorer_count[side_index] < 11 then
      inc(scorer_count[side_index]);
    with match_scorers[side_index, scorer_count[side_index]] do
    begin
      player := countries^[playing[scorer_side]].squad[number];
      minute := when;
      if (shootout <> 0) or (own_goal <> 0) then
        inc(minute, 128);
      if own_goal = 0 then
        count_on_target(side_index);
    end;
  end;
end;

{ 65A4 }
procedure reset_pitch_states;
var
  i: word;
begin
  for i := 1 to 22 do
  begin
    with pitch[i] do
      if on_ball_side and not is_keeper_slot(i) then
        state := waiting
      else
        state := is_ready;
  end;
  repick_kickoff_keeper;
end;

{ 65FE }
procedure after_goal;
var
  i: word;
  was_own_goal: shortint;
begin
  in_play := 1;
  match_whistle(4);
  for i := 1 to 22 do
    pitch[i].target := pitch[i].at;
  was_own_goal := own_goal;
  if half_over = 0 then
  begin
    reset_pitch_states;
    update_computer_tactics(was_own_goal = 0);
    for i := 1 to 22 do
    begin
      with pitch[i] do
        if not unavailable then
          if own_goal = 0 then
            change_form(step[shortint(on_ball_side)], 0)
          else
            change_form(step[shortint(not on_ball_side)], 0);
    end;
  end;
  noise := byte(goals_scored[was_own_goal] >= goals_scored[shortint(was_own_goal = 0)]) * 50 + 50
      + byte(goals_scored[was_own_goal] > goals_scored[shortint(was_own_goal = 0)]) * 50;
  if quick <> 0 then
    lineup_changed := 1;
end;

{ 690C }
procedure ball_at_goal_mouth;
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
      dead_ball_goal_kick_or_free_kick(not ball_holder_is_side1, 0)
    else
      offside;
  end;

  { 67B6. A goal from an offside position is counted, shown, and taken back }
  procedure goal_scored;
  var
    unused_2: array[1..2] of byte;
    scoring_side: shortint;
    text_number: byte;
  begin
    clamp_shortint(ball.at.y, -38, 38);
    clamp_shortint(ball.at.x, -1, 1);
    if own_goal <> 0 then
      scoring_side := shortint(not ball_holder_is_side1)
    else
      scoring_side := shortint(ball_holder_is_side1);
    if own_goal <> 0 then
      text_number := 39
    else
      text_number := 38;
    with pitch[side_base[shortint(scoring_side = 0)] + 1] do
    begin
      if random_coin_flip then
        comment(36)
      else
        comment(37);
      inc(goals_scored[scoring_side]);
      draw_score(screen_holder(screen));
      if half_over <> 0 then
        commentary_with_ball_slot(text_number)
      else if offside_slot = 0 then
        record_goal(shortint(pitch[holder].side), holder, minute)
      else
      begin
        commentary_with_ball_slot(text_number);
        dec(goals_scored[scoring_side]);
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
  else if (own_goal <> 0) or (shot_is_good <> 0) or (ball_event in [3..4])
      and (random_1_to_n(pitch[holder].skill(saving_skill[ball_event])) > random_1_to_n(32)) then
    goal_scored
  else
    ball_over_goal_line;
  shootout := 0;
  shot_is_good := 0;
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
    ball_at_goal_mouth;
  end;
end;

{ 69BD }
procedure footballer.line_up_for_kick_off;
begin
  target := post;
  offset.y := kick_off_depth[players^[player].position];
  inc(target.y, offset.y);
  word(target) := mirrored(target);
  if slot = side_base[shortint(ball_holder_is_side1)] + 11 then
    word(target) := mirrored(kick_off_place_2);
  if holder = slot then
    word(target) := mirrored(kick_off_place_1);
  if (half_over = 0) and at_target then
    if holder = slot then
    begin
      state := kicking_off;
      ball.loose := 0;
      commentary_with_ball_slot(49);
    end
    else
      state := is_ready;
end;

{ 6AAD }
procedure footballer.kick_off;
begin
  if all_players_in_state(is_ready) then
  begin
    lineup_changed := 1;
    challenger := 0;
    taker_ready := 0;
    launch_ball(mirrored(kick_off_pass), 6);
    fill_pitch_state(playing_on);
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
    state := is_off;
    at := touchline;
    target := at;
    advance;
  end;
end;

{ 6B65 }
function taker_squad_index(side_index: shortint; role: word): word;
var
  i: word;
begin
  with countries^[playing[side_index]] do
  begin
    i := 1;
    while (i < 12) and (squad[i] <> taker[side_index, role]) do
      inc(i);
    taker_squad_index := i;
  end;
end;

{ 6BF1. Every restart: 3 leaving the pitch, 7 throw-in, 8 goal kick, 9 corner, 10 penalty, 11 free kick }
procedure restart_setup(taker_slot: word; new_state: byte);
begin
  holder := taker_slot;
  advance_unavailable_ball_slot;
  challenger := 0;
  nearest := 0;
  ball.loose := 1;
  ball.timer := 0;
  fill_pitch_state(new_state);
  if new_state in [at_throw_in..at_free_kick] then
    lineup_changed := 1;
  with pitch[holder] do
  begin
    case new_state of
      at_penalty:
      begin
        restart_place.x := 0;
        restart_place.y := direction_of_play * 28;
      end;
      at_corner:
      begin
        restart_place.x := step[shortint(ball.at.x > 0)] * 8;
        restart_place.y := step[shortint(ball.at.y > 0)] * 36;
      end;
      at_free_kick:
        restart_place := ball.at;
      at_goal_kick:
      begin
        restart_place.x := step[shortint(ball.at.x > 0)] * 2;
        restart_place.y := direction_of_play * (-33);
      end;
      at_throw_in:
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
procedure pick_dead_ball_taker(side_index: shortint; role: word; new_state: byte);
var
  chosen: word;
begin
  if is_managed(playing[side_index]) then
    taker[side_index, role] := choose_captain_or_taker(side_index, role)
  else
    pick_marker_by_skill(side_index, without_keeper[role], role);
  chosen := taker_squad_index(side_index, role);
  if chosen < 12 then
    chosen := side_base[side_index] + chosen
  else
    chosen := nearest_of_side[side_index];
  restart_setup(chosen, new_state);
end;

{ 6DEA }
procedure restart_line_and_count(statistic: shortint; text_number: byte);
begin
  commentary_with_ball_slot(text_number);
  inc(match_stats[shortint(ball_holder_is_side1), statistic]);
end;

{ 6E11 }
procedure dead_ball_throw_in;
begin
  if half_over = 0 then
  begin
    offside_slot := 0;
    check_substitutions;
    restart_setup(nearest_of_side[shortint(not ball_holder_is_side1)], at_throw_in);
    commentary_with_ball_slot(43);
    raise_flag(pitch[holder].direction_of_play > 0);
  end;
end;

{ 6E6E }
procedure dead_ball_corner;
begin
  if half_over = 0 then
  begin
    offside_slot := 0;
    check_substitutions;
    pick_dead_ball_taker(shortint(not ball_holder_is_side1), 2, at_corner);
    thrower := holder;
    restart_line_and_count(corners, 45);
    raise_flag(pitch[holder].direction_of_play > 0);
  end;
end;

{ 6ECF }
procedure dead_ball_penalty;
begin
  offside_slot := 0;
  match_whistle(2);
  check_substitutions;
  pick_dead_ball_taker(shortint(ball_holder_is_side1), 3, at_penalty);
  restart_line_and_count(penalties, 57);
  shootout := 1;
end;

{ 6F01 }
procedure dead_ball_goal_kick_or_free_kick(side_flag: boolean; free_kick: byte);
begin
  if half_over = 0 then
  begin
    offside_slot := 0;
    check_substitutions;
    pick_dead_ball_taker(shortint(side_flag), 5, at_goal_kick);
    if free_kick <> 0 then
      restart_line_and_count(free_kicks, 58)
    else
      commentary_with_ball_slot(56);
  end;
end;

{ 6F3E }
procedure dead_ball_free_kick(side_index: shortint);
begin
  offside_slot := 0;
  check_substitutions;
  if (ball.at.y * pitch[side_base[side_index] + 1].direction_of_play >= 18) and (abs(ball.at.x) <= 4) then
    pick_dead_ball_taker(side_index, 4, at_free_kick)
  else
    restart_setup(nearest_of_side[side_index], at_free_kick);
  restart_line_and_count(free_kicks, 58);
end;

{ 6FB6 }
procedure foul_restart;
begin
  if pitch[holder].in_own_goal_area(ball.at) then
    dead_ball_goal_kick_or_free_kick(ball_holder_is_side1, 1)
  else
    dead_ball_free_kick(shortint(ball_holder_is_side1));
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
        fill_pitch_state(playing_on);
      end
      else if timer > 0 then
        dec(timer)
      else
      begin
        ball.loose := 0;
        commentary_with_ball_slot(42);
        taker_ready := 1;
        lower_flag;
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
        fill_pitch_state(playing_on);
      end
      else if timer > 0 then
        dec(timer)
      else
      begin
        ball.loose := 0;
        commentary_with_ball_slot(44);
        taker_ready := 1;
        lower_flag;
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
    i: word;
    clear: byte;
  begin
    clear := 1;
    for i := 1 to 22 do
      if not is_keeper_slot(i) and (holder <> i) and pitch[holder].in_own_goal_strip(pitch[i].at) then
        clear := 0;
    goal_area_clear := boolean(clear);
  end;

  { 71E8. He goes to the ball, waits until the area is clear, takes a run-up, and kicks }
  procedure goal_kick_taker;
  begin
    if at_target then
      if word(at) = word(restart_place) then
      begin
        if taker_ready <> 0 then
        begin
          long_ball;
          fill_pitch_state(playing_on);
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
          fill_pitch_state(playing_on);
        end
        else if all_players_in_state(is_ready) then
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
      state := is_ready;
  end;
end;

{ 7621 }
procedure footballer.take_free_kick;
var
  wall_y: shortint;
  wall_x: shortint;
  step_y: shortint;
  step_x: shortint;

  { 74C2. He waits until the other goalkeeper is on his line. For the choice of shot or pass he counts as a sweeper }
  procedure free_kick_taker;
  var
    old_position: word;
  begin
    if at_target then
      if taker_ready <> 0 then
      begin
        if abs(pitch[side_base[shortint(not ball_holder_is_side1)] + 1].at.y) <> 37 then
          exit;
        old_position := players^[player].position;
        players^[player].position := sweeper;
        if random_coin_flip and in_attack_zone then
        begin
          players^[player].position := old_position;
          shoot(17, 4);
        end
        else
        begin
          players^[player].position := old_position;
          pass;
        end;
        fill_pitch_state(playing_on);
      end
      else if timer > 0 then
        dec(timer)
      else
      begin
        ball.loose := 0;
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
        step_x := 1
      else
        step_x := -1;
      if abs(restart_place.x) > 4 then
        step_y := pitch[holder].direction_of_play
      else
        step_y := 0;
      wall_x := restart_place.x div 2 - step_x * 2;
      wall_y := restart_place.y + pitch[holder].direction_of_play * 5 - step_y * 2;
    end
    else
    begin
      step_x := 0;
      step_y := 1;
      wall_x := restart_place.x + step[shortint(restart_place.x < 0)] * 3;
      wall_y := ((abs(restart_place.y) + (-26)) div 2 + 28) * step[shortint(restart_place.y < 0)];
    end;
    target.y := wall_y + step_y * (number - 7);
    target.x := wall_x + step_x * (number - 7);
    if at_target then
      state := is_ready;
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
procedure walk_player_off(slot_number: word);
var
  i: word;
  kept_in_play: byte;
  kept_answer: byte;
begin
  with pitch[slot_number] do
    if word(at) <> word(off_pitch) then
    begin
      ball.loose := 1;
      state := coming_off;
      target := tunnel;
      kept_in_play := in_play;
      in_play := 0;
      kept_answer := must_answer;
      must_answer := 0;
      if quick = 0 then
        repeat
          update;
          for i := 1 to 22 do
          begin
            speaker_noise;
            if key_waiting then
              read_key;
            if game_state^.pace = 0 then
              delay_ms(2)
            else if game_state^.pace = 1 then
              delay_ms(1);
            pitch[i].advance;
          end;
        until (quick <> 0) or at_target;
      must_answer := kept_answer;
      in_play := kept_in_play;
      at := off_pitch;
      if quick = 0 then
        advance;
      state := is_ready;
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
    include_bit(booked, status);
    inc(match_stats[shortint(side), bookings]);
    if added_time < 5 then
      inc(added_time);
    if not is_managed(players^[player].country) then
      force_tactic4_off(player);
  end;
end;

{ 7A43. Up to three players in all, and a computer team keeps eleven who can play }
function side_may_lose_a_player(side_index: shortint): boolean;
var
  i: word;
  count: word;
begin
  if is_managed(playing[side_index]) then
    side_may_lose_a_player := match_stats[side_index, injuries] + match_stats[side_index, red_cards] < 3
  else
  begin
    count := 0;
    for i := 1 to 20 do
    begin
      with countries^[playing[side_index]] do
        if not player_unavailable(squad[i]) then
          inc(count);
    end;
    side_may_lose_a_player := (count > 11)
        and (match_stats[side_index, injuries] + match_stats[side_index, red_cards] < 3);
  end;
end;

{ 7B24 }
procedure mark_sent_off(side_index: shortint; player_index: word);
begin
  with players^[player_index] do
  begin
    include_bit(sent_off, status);
    exclude_bit(booked, status);
    inc(match_stats[side_index, red_cards]);
  end;
end;

{ 7B77 }
procedure footballer.send_off;
var
  i: word;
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
      for i := 1 to 11 do
      begin
        with pitch[side_base[shortint(not side)] + i] do
          if not unavailable then
            change_form(2, 0);
      end;
      with players^[player] do
        if not is_managed(country) then
          remove_from_pitch(countries^[country].squad, slot)
        else if position = goalkeeper then
          may_substitute := 1;
    end;
end;

{ 7CC5. A lasting change is also kept for after the match }
procedure footballer.change_form(change: integer; lasting: byte);
begin
  with players^[player] do
  begin
    change := morale + change;
    clamp_integer(change, 1, 255);
    morale := change;
    if lasting <> 0 then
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
  inc(match_stats[shortint(side), injuries]);
  with players^[player] do
    if not is_managed(country) then
      substitute_player(countries^[country].squad, slot, shortint(side), 1)
    else if (position = goalkeeper) or (substitutes[shortint(side)] > 0) then
      may_substitute := 1;
end;

{ 7E60 }
procedure foul_whistle(at_once: byte);
var
  i: word;
begin
  in_play := 0;
  match_whistle(4);
  for i := 1 to 10 do
  begin
    pitch[holder].advance;
    match_delay(game_state^.pace * 4);
    pitch[challenger].advance;
    match_delay(game_state^.pace * 4);
    referee.follow(at_once);
  end;
  lower_flag;
  thrower := 0;
end;

{ 7EEF. A card one time in four, a second one sends off; an injury one time in sixteen, to the softer of the two }
procedure foul_dispatch;
begin
  with pitch[challenger] do
  begin
    if draw_table_byte < 4 then
    begin
      if test_bit(booked, players^[player].status) then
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
procedure timed_notice(urgent: shortint; side_index: shortint);
begin
  save_bottom_line;
  if urgent = 0 then
    unpack_to(packed_5B30, back_screen)
  else
  begin
    unpack_to(packed_5B66, back_screen);
    draw_country_name(playing[side_index], 25, 1);
  end;
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  wait_or_key(notice_time[urgent]);
  if key_waiting then
    read_key
  else
    last_key := #27;
  restore_bottom_line;
end;

{ 8062. A computer team replaces who plays worse than the clock allows; a managed one is asked }
procedure check_substitutions;
var
  side_index: shortint;
  i: word;
  keeper_out: boolean;
begin
  for side_index := 0 to 1 do
    if is_managed(playing[side_index]) then
    begin
      keeper_out := player_unavailable(pitch[side_base[side_index] + 1].player);
      if (may_substitute <> 0) and (keeper_out or (minutes_left + added_time > 0)
          and (substitutes[side_index] > 0)) then
      begin
        if substitutes[side_index] > 0 then
          must_answer := 1;
        speaker_off;
        timed_notice(shortint(keeper_out), side_index);
        if (last_key <> #27) or keeper_out then
          in_match_menu(1);
        must_answer := 0;
      end;
    end
    else if substitutes[side_index] > 0 then
      for i := 11 downto 1 do
      begin
        with pitch[side_base[side_index] + i] do
        begin
          with players^[player] do
            if not test_bit(sent_off, status) and (energy > 0) and (minutes_left > 1) and (i > 1)
                and (minutes_left < 35) and (performance < 90 - minutes_left) then
            begin
              substitute_player(countries^[playing[side_index]].squad, slot, side_index, 0);
              if substitutes[side_index] = 0 then
                i := 1;
            end;
        end;
      end;
end;

{ 8206 }
procedure watched_foul_sequence(offender: word);
var
  penalty: boolean;
begin
  challenger := offender;
  nearest := offender;
  with pitch[challenger] do
    if not in_own_goal_strip(at) or not random_coin_flip then
    begin
      commentary_with_ball_slot(55);
      commentary_with_both_slots(53);
      foul_whistle(1);
      inc(match_stats[shortint(challenger < 12), fouls]);
      penalty := pitch[challenger].in_own_goal_strip(ball.at);
      foul_dispatch;
      if penalty then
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
  raise_flag(pitch[challenger].direction_of_play < 0);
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

{ 83A2. One step of the ball. When it leaves the pitch: goal line, corner, goal kick or throw-in, or offside if that
  was open }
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
          ball_at_goal_mouth;
      end
      else if abs(at.y) < 38 then
        dead_ball_throw_in
      else if at.y * pitch[holder].direction_of_play < 0 then
        dead_ball_corner
      else
        dead_ball_goal_kick_or_free_kick(not ball_holder_is_side1, 0);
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
  ball.loose := 0;
  ball.flying := 0;
  ball_event := 0;
end;

{ 8AE9 }
procedure footballer.update;
var
  unused_1: array[1..1] of byte;
  was_flying: byte;

  { 8889 }
  procedure run;
  var
    way: point;

    { 86D0. Tries the step from where he was. During play nobody but the goalkeeper, the holder and his challenger
      runs into another player }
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
          or (players^[player].position = goalkeeper) or (picture^[at.x, at.y].attr = 13)
          or not (picture^[at.x, at.y].ch in line_letters));
    end;
  begin
    if ((ball.loose = 0) or (ball.at.y * direction_of_play <= at.y * direction_of_play)) and (slot <> holder)
        and (slot <> challenger) and ((target.y > 0) = (direction_of_play > 0))
        and (abs(target.y) >= abs(marker[shortint(not side)].at.y))
        and (state in [playing_on, at_throw_in..at_goal_kick, at_free_kick])
        and not is_keeper_slot(slot) then
      target.y := marker[shortint(not side)].at.y - direction_of_play;
    way := target;
    dec(way.x, at.x);
    dec(way.y, at.y);
    if at_target then
      direction := 5
    else if random_coin_flip then
    begin
      if abs(way.x) > 0 then
        direction := byte(way.x > 0) + 1
      else
        direction := byte(way.y > 0) + 3;
    end
    else if abs(way.y) > 0 then
      direction := byte(way.y > 0) + 3
    else
      direction := byte(way.x > 0) + 1;
    while not may_run do
      direction := random_1_to_n(5);
  end;
begin
  with players^[player] do
  begin
    case state of
      playing_on:
        play;
      recovering:
        recover;
      lining_up:
        line_up_for_kick_off;
      kicking_off:
        kick_off;
      walking_off:
        walk_off;
      waiting:
        wait_for_kick_off;
      at_throw_in:
        throw_in;
      at_goal_kick:
        take_goal_kick;
      at_corner:
        take_corner;
      at_penalty:
        take_penalty;
      at_free_kick:
        take_free_kick;
    end;
    run;
    inc(activity, byte(direction < 5));
    if (ball.loose <> 0) and (slot = nearest) and at_ball and (state <> coming_off) then
    begin
      was_flying := ball.flying;
      challenger := nearest;
      if (holder <> nearest) and (ball.flying = 0) then
        commentary_with_both_slots(25);
      take_possession;
      ball.flying := was_flying;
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
  procedure reset_offside_line(side_index: shortint);
  begin
    with marker[side_index] do
    begin
      at.x := pitch[side_base[side_index] + 1].direction_of_play * 8;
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

{ 8CF5. The last man in front of the goalkeeper }
procedure track_offside_line;
var
  side_index: shortint;
  i: integer;
  direction: integer;
begin
  for side_index := 0 to 1 do
  begin
    with marker[side_index] do
    begin
      at.y := 0;
      direction := pitch[side_base[side_index] + 1].direction_of_play;
      for i := side_base[side_index] + 2 to side_base[side_index] + 11 do
        if pitch[i].at.y * direction < at.y then
          at.y := pitch[i].at.y * direction;
      at.y := at.y * direction;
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
procedure sprite.place_flag(picture_of_flag: word; place: point);
begin
  word(look) := picture_of_flag;
  at.y := place.y + step[shortint(word(look) <> $EAE)];
  at.x := place.x;
  if quick = 0 then
    move;
end;

{ 9119 }
procedure referee_sprite.follow(at_once: byte);
begin
  if at_once <> 0 then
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
  i: word;

  { 92FC. Not in the middle of a restart: then the wish is kept and tried again at every poll }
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
  for i := 1 to 6 do
    cells^[i + $795].ch := pace_glyph[shortint(6 - game_state^.pace >= i)];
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

{ 94C9. The noise of the crowd has a seed of its own }
function speaker_rng_step(n: word): integer;
begin
  speaker_rng_step := random_step(noise_seed, n);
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

{ 9564. One round: every slot has a turn, and the ball moves in between when it is due }
procedure watched_match_engine;
var
  i: word;
  j: word;
begin
  for i := 1 to 22 do
  begin
    if (ball.loose <> 0) and (waiting_time[shortint((ball.flying <> 0)
        and not (ball_event in [1..4])), i] <= ball.timer) then
    begin
      if ball.at.y <> 0 then
        inc(half_count[shortint(step[shortint(ball.at.y > 0)] = pitch[1].direction_of_play)]);
      ball.roll;
      find_nearest_to_ball;
      with pitch[side_base[shortint(not ball_holder_is_side1)] + 1] do
      begin
        if (ball_event in [1..4]) and not at_ball and ((at.x <> ball.at.x) or in_own_goal_area(ball.at)) then
          update;
        if not check_woodwork then
          for j := 1 to 22 do
            if ball.loose <> 0 then
              pitch[j].meet_ball;
      end;
    end;
    with pitch[moving_order[i]] do
    begin
      if not unavailable then
        update;
      if moving_order[i] = holder then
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
procedure match_tick_loop(stay: byte);

  { 970C. A minute is 37 rounds. Minutes added for cards and injuries follow at the end of the match }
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
  until match_clock or (stay <> 0) and (tactics_locked = 0);
end;

{ 983F }
procedure run_one_half;
var
  side_index: shortint;
begin
  must_answer := 0;
  offside_slot := 0;
  check_substitutions;
  advance_unavailable_ball_slot;
  if quick = 0 then
  begin
    fill_pitch_state(lining_up);
    reset_offside_lines;
  end;
  ball.loose := 0;
  lineup_changed := 1;
  tactics_locked := 0;
  menu_wanted := 0;
  match_tick_loop(0);
  if quick = 0 then
  begin
    for side_index := 0 to 1 do
      marker[side_index].hide;
    referee.hide;
  end;
  in_play := 0;
  speaker_off;
end;

{ 98C4 }
procedure restart_and_sweep;
var
  i: word;
begin
  restart_setup(side_base[shortint(goals_scored[1] > goals_scored[0])] + (random_1_to_n(10) + 1), walking_off);
  in_play := 1;
  for i := 1 to 22 do
  begin
    with pitch[i] do
      if on_ball_side then
        state := waiting;
  end;
  repick_kickoff_keeper;
  if quick = 0 then
    repeat
      watched_match_engine;
    until all_players_in_state(lining_up);
  speaker_off;
end;

{ 9955 }
procedure half_end_sweeps;
begin
  in_play := 0;
  if quick = 0 then
    fill_pitch_state(walking_off);
  ball.loose := 0;
  if quick = 0 then
    repeat
      watched_match_engine;
    until all_players_in_state(is_off);
  speaker_off;
end;

{ 998C }
procedure first_half;
begin
  minutes_left := 91;
  half_length := 45;
  holder := side_base[first_kick_off] + 10;
  with countries^[playing[shortint(ball_holder_is_side1)]] do
  begin
    emit_commentary(shortint(ball_holder_is_side1), taker_squad_index(shortint(ball_holder_is_side1), 1), 0, 59);
    run_one_half;
    shootout_goals := goals_scored;
  end;
end;

{ 9A32 }
procedure pre_half_sequence;
var
  i: word;
begin
  for i := 1 to 22 do
  begin
    with pitch[i] do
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

{ A10A. Five kicks each, then one each while it is level }
procedure penalty_shootout;
var
  unused_2: array[1..2] of byte;
  takers: array[0..1] of string[11];
  kicks_left: array[0..1] of byte;
  next_taker: array[0..1] of byte;
  side: shortint;
  kept_pace: word;

  { 9B93. The manager puts his takers in order; Escape takes the last one back }
  procedure pick_shootout_takers_managed;
  var
    i: word;
    needed: word;
    line: word;
  begin
    with countries^[playing[side]] do
    begin
      copied_picture^ := picture^;
      line := 1;
      needed := 11;
      for i := 1 to 11 do
        if player_unavailable(squad[i]) then
          dec(needed);
      unpack_to(packed_4780, back_screen);
      draw_country_name(playing[side], 25, 1);
      unpack_to(packed_245E, back_screen);
      repeat
        unpack_to(packed_5FC4, back_screen);
        draw_player_screen(squad[line]);
        for i := 1 to 11 do
          if pos(chr(side_base[side] + i), takers[side]) = 0 then
            draw_squad_row(squad[i], i + 1, 65);
        highlight_back(line + 1, 65, 13);
        for i := 1 to length(takers[side]) do
        begin
          with pitch[ord(takers[side][i])] do
            draw_squad_row(player, i + 13, 65);
        end;
        show_and_move(line, 11);
        while (pos(chr(side_base[side] + line), takers[side]) > 0) or player_unavailable(squad[line]) do
          add_wrapped(line, 1, 11, step[shortint(key = #177)]);
        if key = #13 then
        begin
          takers[side] := takers[side] + chr(side_base[side] + line);
          push_back_key(#177);
        end
        else if (key = #27) and (length(takers[side]) > 0) then
          dec(takers[side][0]);
      until length(takers[side]) = needed;
      picture^ := copied_picture^;
    end;
  end;

  { 9ED3. By skill 12, the best first }
  procedure pick_shootout_takers;
  var
    j: word;
    i: word;
  begin
    for j := 1 to 11 do
      takers[side][j] := chr(side_base[side] + j);
    for i := 1 to 10 do
      for j := i + 1 to 11 do
        if pitch[ord(takers[side][j])].skill(penalty_kicks) > pitch[ord(takers[side][i])].skill(penalty_kicks) then
          swap_bytes(takers[side][j], takers[side][i], 1);
  end;

  { A006. One kick, then on until the ball lies still. A taker who cannot play is passed over }
  procedure play_shootout_kick;
  var
    unused_2: array[1..2] of byte;
  begin
    draw_big_digits(ticks, shirt_colour[side]);
    half_length := -byte(side);
    restart_setup(ord(takers[side][next_taker[side]]), at_penalty);
    repeat
      add_wrapped_byte(next_taker[side], 1, 11, 1);
    until not pitch[ord(takers[side][next_taker[side]])].unavailable;
    shootout := 1;
    in_play := 0;
    repeat
      watched_match_engine;
    until shootout = 0;
    fill_pitch_state(is_ready);
    repeat
      watched_match_engine;
    until ball.timer = 0;
  end;
begin
  kept_pace := game_state^.pace;
  increase_match_delay;
  fill_pitch_state(is_ready);
  if watched <> 0 then
    message_wait_key('penalty shoot out');
  quick := 0;
  fill_bytes(takers[0], 24, 0);
  for side := 0 to 1 do
  begin
    next_taker[side] := 1;
    kicks_left[side] := 5;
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
  while (goals_scored[1] + kicks_left[1] >= goals_scored[0]) and (goals_scored[0]
      + kicks_left[0] >= goals_scored[1]) do
  begin
    play_shootout_kick;
    if kicks_left[side] > 0 then
      dec(kicks_left[side]);
    if (side = first_kick_off) and (kicks_left[side] = 0) then
      kicks_left[shortint(side = 0)] := 1;
    if side <> first_kick_off then
      inc(ticks);
    side := shortint(side = 0);
  end;
  game_state^.pace := kept_pace;
  quick := result_only;
end;

{ A260 }
procedure footballer.bind(new_slot: word);
begin
  slot := new_slot;
  player := countries^[playing[shortint(side)]].squad[number];
  extra := manager_bonus(players^[player].country) + 32;
  misplaced := byte(out_of_place_flag(player));
end;

{ A2E6 }
procedure footballer.enter(new_slot: word);
begin
  bind(new_slot);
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
  loose := 0;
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
procedure prepare_computer_sides(var fixture: fixture_record);
var
  side_index: shortint;
begin
  with fixture do
  begin
    playing := team;
    needs_winner := byte(kind in decider_kinds);
    second_is_host := byte(second_team_is_host(fixture));
    group_number := score[1];
    match := @fixture;
    reseed_foul_draws;
    word(goals_scored) := 0;
    for side_index := 0 to 1 do
      if not is_managed(team[side_index]) then
      begin
        choose_computer_lineup(team[side_index]);
        reset_own_tactics(team[side_index]);
        computer_tactic_change(side_index);
      end;
  end;
end;

{ A4A1. Everything back to the beginning of a match, computer teams first }
procedure match_setup(var fixture: fixture_record);
var
  i: word;
  side_index: shortint;
begin
  prepare_computer_sides(fixture);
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
  competitive := shortint(fixture.kind <> friendly);
  first_kick_off := shortint(random_coin_flip);
  challenger := 0;
  offside_slot := 0;
  nearest := 0;
  exact_pass := 0;
  own_goal := 0;
  ball.reset;
  referee.reset;
  flag.reset;
  for i := 1 to 22 do
    pitch[i].enter(i);
  match_begun := false;
  half_over := 0;
  must_answer := 1;
  for side_index := 0 to 1 do
  begin
    scorer_count[side_index] := 0;
    marker[side_index].reset;
    substitutes[side_index] := substitutes_allowed[competitive];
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
procedure save_pitch_copy_and_unpack(var packed_text);
begin
  if match_begun then
    kept_picture^ := copied_picture^
  else
    kept_picture^ := field^;
  unpack_to(packed_text, back_screen);
end;

{ A6E4 }
function host_country(var fixture: fixture_record): word;
var
  index: word;
begin
  with fixture do
  begin
    with game_state^ do
      if fixture_kind_in_result_set(fixture) then
      begin
        if world_cup <> 0 then
          index := 5
        else
          index := countries^[team[1]].group;
        host_country := host[index];
      end
      else
        host_country := team[1];
  end;
end;

{ A75D }
procedure draw_match_lineups;
var
  side_index: shortint;
  i: word;
begin
  save_pitch_copy_and_unpack(packed_534A);
  for side_index := 0 to 1 do
  begin
    with countries^[playing[side_index]] do
    begin
      draw_country_name(playing[side_index], 8, line_up_column[side_index]);
      write_right_attr(7, formation_label(playing[side_index]), 11, line_up_formation_column[side_index],
          back_screen);
      for i := 1 to 11 do
        draw_squad_row(squad[i], i + 12, line_up_player_column[side_index]);
    end;
  end;
  draw_country_name(host_country(match^), 7, 38);
end;

{ A841 }
procedure draw_setup_screen;
var
  side_index: shortint;
begin
  unpack_to(packed_6192, back_screen);
  unpack_to(packed_613E, back_screen);
  unpack_to(packed_5796, back_screen);
  for side_index := 0 to 1 do
    write_at_attr(shirt_colour[side_index], upcase_string(country_names^[playing[side_index]]),
        line_up_name_row[side_index], 14, back_screen);
  write_at_attr(5, upcase_string(fixture_kind_title(match^.kind)), 1, 33, back_screen);
  draw_score(screen_holder(back_screen));
  move_bytes(back_screen^, field^, $FA0);
end;

{ A920 }
function pitch_slot_of_player(player_index: word): word;
var
  i: word;
  found: word;
begin
  with countries^[players^[player_index].country] do
  begin
    found := 0;
    for i := 1 to 11 do
      if squad[i] = player_index then
        found := i;
    if found <> 0 then
      inc(found, side_base[shortint(players^[player_index].country = playing[1])]);
    pitch_slot_of_player := found;
  end;
end;

{ A9B8. Also for other positions. Before the third in the list a left foot is wanted, after it a right one }
function pick_best_bench_keeper(country_index: word; wanted: word; last: word): word;
var
  chosen: word;
  i: word;
  best_value: word;
  value: word;
  foot_matters: word;
begin
  with countries^[country_index] do
  begin
    chosen := 0;
    best_value := 0;
    foot_matters := pos(chr(wanted), defenders_text);
    for i := 12 to last do
      if not player_unavailable(squad[i]) then
      begin
        with players^[squad[i]] do
        begin
          value := position_choice[wanted, club_position];
          if (foot_matters > 0) and not is_two_footed(squad[i])
              and ((foot_matters > 3) <> boolean(foot_index(squad[i]))) then
            value := value div 2;
          if value > best_value then
          begin
            chosen := i;
            best_value := value;
          end;
        end;
      end;
    pick_best_bench_keeper := chosen;
  end;
end;

{ AAE8. The bench is searched by a list of positions that can stand in; the last one found is taken }
function pick_bench_by_formation(player_index: word; var squad_list: squad_array): word;
var
  row: ^bench_row;
  i: word;
  found: word;
  foot_matters: word;
  right_side: boolean;
begin
  with players^[player_index] do
  begin
    row := @bench_choice[position];
    found := 0;
    foot_matters := pos(chr(position), defenders_text);
    if foot_matters > 0 then
    begin
      right_side := foot_matters > 3;
      for i := 1 to row^[0] do
        if (bench_role[row^[i]] <> 0) and (is_two_footed(squad_list[bench_role[row^[i]]])
            or (boolean(foot_index(squad_list[bench_role[row^[i]]])) = right_side)) then
          found := bench_role[row^[i]];
    end
    else
      for i := 1 to row^[0] do
        if bench_role[row^[i]] <> 0 then
          found := bench_role[row^[i]];
    pick_bench_by_formation := found;
  end;
end;

{ B11F }
procedure choose_computer_lineup(country_index: word);
var
  chosen: word;
  i: word;
  unused_6: array[1..2] of byte;

  { AC67 }
  procedure bench_best_for_position(place: word);
  var
    candidate: word;
  begin
    with countries^[country_index] do
    begin
      candidate := squad[place];
      with players^[candidate] do
        if not player_unavailable(candidate) and ((bench_role[club_position] = 0)
            or (player_strength(candidate) > player_strength(squad[bench_role[club_position]]))) then
          bench_role[club_position] := place;
    end;
  end;

  { AD8F }
  procedure swap_bench_into_slot(place: word);
  begin
    with countries^[country_index] do
    begin
      bench_role[players^[squad[chosen]].club_position] := 0;
      swap_bytes(squad[chosen], squad[place], 2);
      with players^[squad[chosen]] do
      begin
        if (position in [defensive_midfield..central_midfield])
            and (players^[squad[place]].club_position in [defensive_midfield..central_midfield])
            or (position in [left_midfield, left_winger])
            and (players^[squad[place]].club_position in [left_midfield, left_winger])
            or (position in [right_midfield, right_winger])
            and (players^[squad[place]].club_position in [right_midfield, right_winger])
            or (position in [centre_forward..striker])
            and (players^[squad[place]].club_position in [centre_forward..striker]) then
          players^[squad[place]].position := players^[squad[place]].club_position
        else
          players^[squad[place]].position := position;
        position := club_position;
        bench_best_for_position(chosen);
      end;
    end;
  end;

  { AFA3. A substitute comes in for a weaker player, or for one out of position whose position is his own. If a
    starter cannot play, or the goalkeeper is none, anybody will do }
  procedure fill_starters_from_bench;
  var
    place: word;
    starter: word;
  begin
    with countries^[country_index] do
      for place := 1 to 11 do
      begin
        starter := squad[place];
        chosen := pick_bench_by_formation(starter, squad);
        if (chosen <> 0) and ((player_strength(squad[chosen]) > player_strength(starter))
            or (players^[starter].club_position <> players^[starter].position)
            and (players^[squad[chosen]].club_position = players^[starter].position)) then
          swap_bench_into_slot(place)
        else if player_unavailable(starter) or out_of_place_flag(starter) or (place = 1)
            and (players^[starter].club_position <> goalkeeper) then
          if chosen <> 0 then
            swap_bench_into_slot(place)
          else
          begin
            chosen := pick_best_bench_keeper(country_index, players^[starter].position, 20);
            if chosen <> 0 then
              swap_bench_into_slot(place);
          end;
      end;
  end;
begin
  fill_bytes(bench_role[0], 14, 0);
  for i := 12 to 20 do
    bench_best_for_position(i);
  fill_starters_from_bench;
  sort_squad_by_position(country_index);
end;

{ B15F }
function result_needs_winner(var fixture: fixture_record): boolean;
begin
  with fixture do
    result_needs_winner := (kind in decider_kinds) and (goals_scored[0] = goals_scored[1]);
end;

{ B19D. Line strengths against each other: midfield, then attack against defence, then against the goalkeeper }
procedure roll_quick_goals(rounds: word);
var
  side_index: shortint;
  i: word;
begin
  for side_index := 0 to 1 do
    for i := 1 to rounds do
      if (random_1_to_n(line_strength[2, side_index]) > random_1_to_n(line_strength[2,
          shortint(side_index = 0)])) and (random_1_to_n(line_strength[3,
          side_index]) > random_1_to_n(line_strength[1, shortint(side_index = 0)] * 2))
          and (random_1_to_n(line_strength[3, side_index]) > random_1_to_n(line_strength[0,
          shortint(side_index = 0)])) then
        inc(goals_scored[side_index]);
end;

{ B27F }
procedure post_fixture_status_update(player_index: word);
begin
  with players^[player_index] do
  begin
    exclude_bit(suspended, status);
    if test_bit(sent_off, status) then
      include_bit(suspended, status);
    exclude_bit(sent_off, status);
    if test_bit(booked, status) then
      if not test_bit(booked_before, status) then
        include_bit(booked_before, status)
      else
      begin
        include_bit(suspended, status);
        exclude_bit(booked_before, status);
      end;
    exclude_bit(booked, status);
  end;
end;

{ B364 }
procedure adjust_player_confidence(player_index: word; change: word);
var
  value: integer;
begin
  with players^[player_index] do
  begin
    value := morale;
    inc(value, change);
    if value < 1 then
      value := 1
    else if value > 32 then
      value := 32;
    morale := value;
  end;
end;

{ B3B7. Three places in each table, sorted by goals; table 5 is the World Cup }
procedure update_top_scorers(player_index: word; table: word);
var
  table_number: word;
  i: word;
  found: word;
begin
  with players^[player_index] do
  begin
    if game_state^.world_cup <> 0 then
      table_number := 5
    else
      table_number := table;
    inc(scored);
    found := 0;
    for i := 1 to 3 do
    begin
      with scorers^[table_number, i] do
        if player = player_index then
          found := i;
    end;
    if found <> 0 then
    begin
      scorers^[table_number, found].goals := scored;
      i := found;
      while (i > 1) and (scorers^[table_number, i].goals > scorers^[table_number, i - 1].goals) do
      begin
        swap_bytes(scorers^[table_number, i], scorers^[table_number, i - 1], 16);
        dec(i);
      end;
    end
    else
      for i := 1 to 3 do
      begin
        with scorers^[table_number, i] do
          if scored > goals then
          begin
            if i < 3 then
              move_bytes(scorers^[table_number, i], scorers^[table_number, i + 1], (3 - i) * 16);
            player := player_index;
            initial := initials^[player_index];
            name := player_names^[player_index];
            goals := scored;
            exit;
          end;
      end;
  end;
end;

{ B602 }
procedure credit_silent_match_scorers(var fixture: fixture_record);
var
  side_index: shortint;
  counts: boolean;
  scorer: word;
  left: word;
begin
  with fixture do
  begin
    counts := fixture_kind_in_result_set(fixture);
    for side_index := 0 to 1 do
    begin
      with countries^[team[side_index]] do
      begin
        left := score[side_index];
        while left > 0 do
        begin
          scorer := squad[scoring_slot[random_1_to_n(30)]];
          with players^[scorer] do
          begin
            inc(goals);
            if counts then
              update_top_scorers(scorer, group);
            adjust_player_confidence(scorer, 1);
            dec(left);
          end;
        end;
      end;
    end;
  end;
end;

{ B6CC }
procedure add_manager_delta(manager_index: word; change: integer);
var
  value: integer;
begin
  with team_table^[manager_index] do
  begin
    value := standing + change;
    if value < -127 then
      value := -127
    else if value > 127 then
      value := 127;
    standing := value;
  end;
end;

{ B71C. From the ratings and the margin; double for an away win and in the important matches }
function fixture_confidence_delta(var fixture: fixture_record; side_index: shortint): integer;
var
  change: word;
begin
  with fixture do
  begin
    change := (country_rating(team[shortint(side_index = 0)]) - country_rating(team[side_index])) div 32;
    if winner <> no_winner then
      if winner = side_index then
        inc(change, fixture_absolute_margin(fixture))
      else
        inc(change, -fixture_absolute_margin(fixture));
    if (winner <> no_winner) and ((winner = side_index) = (side_index = 0)
        or fixture_kind_in_result_set(fixture)) then
      change := change * 2;
    fixture_confidence_delta := change;
  end;
end;

{ B7FA. After every match, for the whole squad: caps, fitness and energy, confidence from the result, cards. Computer
  teams also get back the positions of their substitutes }
procedure update_fixture_player_state(var fixture: fixture_record);
var
  i: word;
  unused_4: array[1..2] of byte;
  any_managed: boolean;
  gradual: boolean;
  side_index: shortint;
  change: word;
begin
  with fixture do
  begin
    any_managed := is_managed(team[0]) or is_managed(team[1]);
    for side_index := 0 to 1 do
    begin
      with countries^[team[side_index]] do
      begin
        change := fixture_confidence_delta(fixture, side_index);
        if not any_managed and (kind <> friendly) then
          add_manager_delta(manager, change);
        gradual := recovery_route_gradual(team[side_index], fixture);
        for i := 1 to 20 do
          if squad[i] <> 0 then
          begin
            with players^[squad[i]] do
            begin
              if (i < 12) or test_bit(substituted, status) then
              begin
                inc(caps);
                if gradual then
                  recover_fitness_energy(squad[i], 1)
                else
                  roll_fitness_energy(squad[i]);
                adjust_player_confidence(squad[i], change);
                if i > 11 then
                begin
                  exclude_bit(substituted, status);
                  adjust_player_confidence(squad[i], random_1_to_n(2) - random_1_to_n(2));
                end;
              end
              else
              begin
                adjust_player_confidence(squad[i], random_1_to_n(2) - random_1_to_n(4));
                if gradual then
                  recover_fitness_energy(squad[i], 0)
                else
                  roll_fitness_energy(squad[i]);
              end;
              post_fixture_status_update(squad[i]);
              if (i > 11) and not any_managed then
              begin
                with players^[squad[i]] do
                  position := club_position;
              end;
            end;
          end;
      end;
    end;
  end;
end;

{ BA4E }
procedure update_pool_player_state(country_index: word);
var
  i: word;
  first: word;
  gradual: boolean;
begin
  with countries^[country_index] do
  begin
    first := pool_base[manager - 128];
    gradual := recovery_route_gradual(country_index, match^);
    for i := first to first + 79 do
    begin
      if gradual then
        recover_fitness_energy(pool^[i], 0)
      else
        roll_fitness_energy(pool^[i]);
      adjust_player_confidence(pool^[i], random_1_to_n(4) - random_1_to_n(4));
      if match^.kind <> cancelled then
        post_fixture_status_update(pool^[i]);
    end;
  end;
end;

{ BB2F }
procedure prepare_unplayed_match(var fixture: fixture_record);
var
  side_index: shortint;
  i: word;
begin
  match_setup(fixture);
  for side_index := 0 to 1 do
  begin
    with countries^[playing[side_index]] do
    begin
      for i := 1 to 20 do
      begin
        roll_fitness_energy(squad[i]);
        adjust_player_confidence(squad[i], random_1_to_n(2) - random_1_to_n(4));
      end;
      if is_managed(playing[side_index]) then
        update_pool_player_state(playing[side_index])
      else
        reset_team_tactics(playing[side_index]);
    end;
  end;
  fixture.score[0] := 0;
  in_match := false;
end;

{ BBFF }
procedure set_team_tactics(country_index: word; tactics_set: byte);
var
  i: word;
begin
  with countries^[country_index] do
  begin
    team_tactics := tactics_set;
    for i := 1 to 20 do
      if squad[i] <> 0 then
        set_player_tactics(squad[i]);
  end;
end;

{ BC5D }
procedure reset_team_tactics(country_index: word);
var
  i: word;
begin
  with countries^[country_index] do
  begin
    for i := 1 to 20 do
      players^[squad[i]].tactics := 0;
    set_team_tactics(country_index, start_tactics[country_index]);
    sort_squad_by_position(country_index);
    for i := 1 to 11 do
      players^[squad[i]].position := start_position[country_index, i];
  end;
end;

{ BD03 }
function team_strength_greater(country_1: word; country_2: word): boolean;
var
  i: word;
  total_1: word;
  total_2: word;
begin
  total_1 := 0;
  total_2 := 0;
  for i := 1 to 11 do
  begin
    inc(total_1, player_strength(countries^[country_1].squad[i]));
    inc(total_2, player_strength(countries^[country_2].squad[i]));
  end;
  team_strength_greater := total_1 > total_2;
end;

{ BD83 }
procedure computer_tactic_change(side_index: shortint);
var
  i: word;
begin
  with countries^[playing[side_index]] do
  begin
    set_team_tactics(playing[side_index], start_tactics[playing[side_index]]);
    if (side_index = 1) and (second_is_host <> 0) and team_strength_greater(playing[side_index],
        playing[shortint(side_index = 0)]) then
    begin
      include_bit(push_forward, team_tactics);
      set_team_tactics(playing[side_index], team_tactics);
    end;
    if team_strength_greater(playing[side_index], playing[shortint(side_index = 0)]) then
    begin
      for i := 1 to 2 do
        include_bit(random_1_to_n(6), team_tactics);
      set_team_tactics(playing[side_index], team_tactics);
    end;
    defending[side_index] := 0;
    attacking[side_index] := 0;
  end;
end;

{ BEC7. The first wing or attacking player goes to a forward position, by height }
procedure convert_forward_to_striker(var squad_list: squad_array);
var
  i: word;
begin
  for i := 1 to 11 do
    if (players^[squad_list[i]].position in [forward_midfield..right_winger])
        and not player_unavailable(squad_list[i]) then
    begin
      players^[squad_list[i]].position := forward_position[shortint(player_height(squad_list[i]) >= 72)];
      exit;
    end;
end;

{ C173. A lead or arrears of two or more makes a computer team change its tactics }
procedure update_computer_tactics(scored: boolean);
var
  lead: shortint;
  side_index: shortint;

  { BF6B }
  procedure computer_tactic_shift(adding: byte; side_of_team: shortint);
  var
    i: word;
  begin
    with countries^[playing[side_of_team]] do
    begin
      computer_tactic_change(side_of_team);
      for i := 1 to 3 do
        if adding <> 0 then
          include_bit(random_1_to_n(6), team_tactics)
        else
          exclude_bit(random_1_to_n(6), team_tactics);
      set_team_tactics(playing[side_of_team], team_tactics);
    end;
  end;

  { C01A }
  procedure computer_include_tactics(side_of_team: shortint);
  var
    i: word;
  begin
    with countries^[playing[side_of_team]] do
      if defending[side_of_team] = 0 then
      begin
        for i := 1 to 5 do
          include_bit(random_1_to_n(5), team_tactics);
        include_bit(stand_ground, team_tactics);
        set_team_tactics(playing[side_of_team], team_tactics);
        defending[side_of_team] := 1;
        if players^[squad[9]].position in [centre_forward..striker] then
          exit;
        convert_forward_to_striker(squad);
        resort_pitch_and_bench;
      end;
  end;

  { C0DF. Once in a match a team that leads by three or more drops "stand ground" and up to five of the other tactics
    }
  procedure computer_exclude_tactics(side_of_team: shortint);
  var
    i: word;
  begin
    with countries^[playing[side_of_team]] do
    begin
      if attacking[side_of_team] <> 0 then
        exit;
      for i := 1 to 5 do
        exclude_bit(random_1_to_n(5), team_tactics);
      exclude_bit(stand_ground, team_tactics);
      set_team_tactics(playing[side_of_team], team_tactics);
      attacking[side_of_team] := 1;
    end;
  end;
begin
  lead := shortint(goals_scored[0]) - shortint(goals_scored[1]);
  for side_index := 0 to 1 do
    if not is_managed(playing[side_index]) then
      if abs(lead) < 2 then
        computer_tactic_change(side_index)
      else if abs(lead) = 2 then
      begin
        if goals_scored[side_index] > goals_scored[shortint(side_index = 0)] then
          computer_tactic_shift(0, side_index)
        else
          computer_tactic_shift(1, side_index);
      end
      else if goals_scored[side_index] > goals_scored[shortint(side_index = 0)] then
        computer_exclude_tactics(side_index)
      else
        computer_include_tactics(side_index);
end;

{ C48D }
procedure remove_from_pitch(var squad_list: squad_array; slot_number: word);

  { C24D }
  procedure assign_emergency_keeper;
  var
    i: word;
  begin
    for i := 2 to 11 do
      if not player_unavailable(squad_list[i]) then
      begin
        players^[squad_list[i]].position := goalkeeper;
        exit;
      end;
  end;

  { C2A8 }
  procedure replace_lost_defender_role(lost: word);
  var
    i: word;
    code: word;
    count: array[0..13] of byte;
  begin
    fill_bytes(count, 14, 0);
    for i := 1 to 11 do
      if not player_unavailable(squad_list[i]) then
        inc(count[players^[squad_list[i]].position]);
    code := 0;
    for i := byte(lost = 2) + 1 to 5 do
      if count[line_code[i]] > line_least[i] then
      begin
        code := line_code[i];
        i := 5;
      end;
    if code <> 0 then
      for i := 1 to 11 do
        if (players^[squad_list[i]].position = code) and not player_unavailable(squad_list[i]) then
        begin
          players^[squad_list[i]].position := lost;
          exit;
        end;
  end;

  { C406 }
  procedure convert_fullbacks_to_centre_back;
  var
    i: word;
  begin
    for i := 1 to 11 do
      if not player_unavailable(squad_list[i]) and (players^[squad_list[i]].position in [left_back..right_back]) then
        players^[squad_list[i]].position := centre_back;
  end;
begin
  case players^[pitch[slot_number].player].position of
    0:
      assign_emergency_keeper;
    1, 2:
      replace_lost_defender_role(players^[pitch[slot_number].player].position);
    3, 4:
      convert_fullbacks_to_centre_back;
    13, 12:
      convert_forward_to_striker(squad_list);
  end;
  resort_pitch_and_bench;
end;

{ C50C }
procedure show_computer_substitution_notice(player_out: word; player_in: word);
begin
  save_bottom_line;
  unpack_to(packed_5F8C, back_screen);
  write_right_attr(player_name_colour(player_out, players^[player_out].position), player_names^[player_out], 25,
      29, back_screen);
  write_at_attr(player_name_colour(player_in, players^[player_in].position), player_names^[player_in], 25, 38,
      back_screen);
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  wait_or_key(300);
  if key_waiting then
    read_key;
  restore_bottom_line;
end;

{ C5DC. The new player enters where the old one was. If a captain had to leave, the place stays open, so that the
  manager is asked }
procedure refresh_pitch_slot(side_index: shortint; slot_number: word; bench_place: word);
var
  old_place: word;
  managed: boolean;
  i: shortint;
  was_captain: array[0..1] of byte;
begin
  with pitch[slot_number] do
  begin
    include_bit(substituted, players^[player].status);
    managed := is_managed(playing[side_index]);
    if not managed then
    begin
      speaker_off;
      if is_managed(playing[shortint(side_index = 0)]) and (quick = 0) then
        show_computer_substitution_notice(countries^[playing[side_index]].squad[slot_number
            - side_base[side_index]], player);
      emit_commentary(side_index, slot_number - side_base[side_index], bench_place, 0);
    end;
    if word(was) = word(off_pitch) then
      old_place := word(touchline)
    else
      old_place := word(was);
    enter(slot_number);
    players^[player].performance := $2747;
    if not managed then
    begin
      players^[player].tactics := 0;
      set_player_tactics(player);
    end;
    word(was) := old_place;
    word(was_captain) := 0;
    for i := 0 to 1 do
      if is_managed(playing[i]) and player_unavailable(taker[i, 1]) then
      begin
        was_captain[i] := 1;
        taker[i, 1] := countries^[playing[i]].squad[1];
      end;
    resort_pitch_and_bench;
    for i := 0 to 1 do
      if was_captain[i] <> 0 then
        taker[i, 1] := 0;
    dec(substitutes[side_index]);
    lineup_changed := 1;
  end;
end;

{ C88D }
procedure substitute_player(var squad_list: squad_array; slot_number: word; side_index: shortint; forced: byte);
var
  chosen: word;

  { C7EB. The last one on the bench with a position is its candidate }
  procedure map_bench_roles;
  var
    i: word;
  begin
    for i := 12 to 20 do
      if (squad_list[i] <> pitch[slot_number - side_base[side_index]].player)
          and not player_unavailable(squad_list[i]) then
        bench_role[players^[squad_list[i]].club_position] := i;
  end;
begin
  if (substitutes[side_index] = 0) and (players^[squad_list[slot_number - side_base[side_index]]].energy < 1) then
    remove_from_pitch(squad_list, slot_number)
  else
  begin
    fill_bytes(bench_role[0], 14, 0);
    map_bench_roles;
    chosen := pick_bench_by_formation(pitch[slot_number].player, squad_list);
    if (chosen = 0) and ((forced <> 0) or (players^[pitch[slot_number].player].position = goalkeeper)) then
      chosen := pick_best_bench_keeper(playing[side_index], players^[pitch[slot_number].player].position, 20);
    if chosen <> 0 then
    begin
      with countries^[playing[side_index]] do
      begin
        players^[squad[chosen]].position := players^[pitch[slot_number].player].position;
        swap_bytes(squad[chosen], squad[slot_number - side_base[side_index]], 2);
        swap_bytes(marking[side_index, chosen], marking[side_index, slot_number - side_base[side_index]], 2);
        swap_bytes(morale_before[side_index, chosen], morale_before[side_index, slot_number
            - side_base[side_index]], 1);
        refresh_pitch_slot(side_index, slot_number, chosen);
      end;
    end;
  end;
end;

{ CAB0. Best performance of those who played }
procedure select_man_of_the_match;
var
  side_index: shortint;
  i: integer;
  highest: integer;
  value: integer;
begin
  highest := 1;
  for side_index := 0 to 1 do
  begin
    with countries^[playing[side_index]] do
      for i := 1 to 20 do
      begin
        with players^[squad[i]] do
          if ((i < 12) or test_bit(substituted, status)) and (performance <> $7FFF) then
          begin
            value := performance;
            if value > $1388 then
              dec(value, $2710);
            if value > highest then
            begin
              man_of_the_match := squad[i];
              highest := value;
            end;
          end;
      end;
  end;
end;

{ CB7D }
procedure restore_match_player_state;
var
  side_index: shortint;
  i: word;
begin
  for side_index := 0 to 1 do
    for i := 1 to 20 do
    begin
      with countries^[playing[side_index]] do
        if squad[i] <> 0 then
        begin
          with players^[squad[i]] do
          begin
            morale := morale_before[side_index, i];
            if energy > 0 then
              energy := fitness;
          end;
        end;
    end;
end;

{ CC2E }
procedure wait_or_key(hundredths: word);
var
  i: word;
begin
  speaker_off;
  for i := 1 to hundredths do
  begin
    if key_waiting then
      exit
    else
      delay_ms(10);
  end;
end;

{ CC7B. Proposes the present one or the best; "C" takes the best, and after ten seconds the proposal stands }
function choose_captain_or_taker(side_index: shortint; role: byte): word;
var
  done: boolean;
  line: word;
  chosen: word;
  i: word;
begin
  with countries^[playing[side_index]] do
  begin
    spare_screen^ := screen^;
    line := 0;
    if (role = 1) and (player_unavailable(taker[side_index, role]) or (taker_squad_index(side_index, 1) > 11)) then
      taker[side_index, 1] := best_leader_available(side_index);
    if player_unavailable(taker[side_index, role]) or (taker_squad_index(side_index, role) > 11) then
      pick_marker_by_skill(side_index, without_keeper[role], role);
    for i := 1 to 11 do
      if (taker[side_index, role] = squad[i]) and not player_unavailable(squad[i]) then
        line := i;
    if line <> 0 then
      chosen := squad[line]
    else
    begin
      chosen := 0;
      line := 1;
    end;
    repeat
      key := #0;
      save_pitch_copy_and_unpack(packed_1ECC);
      clear_row(6);
      unpack_to(packed_60EC, back_screen);
      if role <> 1 then
        unpack_to(packed_60D6, back_screen);
      draw_country_name(playing[side_index], 23, 65);
      for i := 1 to 11 do
        draw_squad_row(squad[i], i + 7, 65);
      draw_player_screen(squad[line]);
      highlight_back(line + 7, 65, 13);
      write_at_attr(3, role_name[role], 25, 11, back_screen);
      if role = 1 then
        write_at('       ', 25, 19, back_screen);
      screen^ := back_screen^;
      wait_or_key($3E8);
      if not key_waiting then
        done := true
      else
      begin
        read_key;
        done := (key = #27) or (key = #13);
      end;
      if (key = ' ') and (role <> 1) then
      begin
        screen^ := spare_screen^;
        unpack_to(packed_14A6, screen);
        read_key;
      end
      else if upcase(key) = 'C' then
      begin
        if role = 1 then
          taker[side_index, 1] := best_leader_available(side_index)
        else
          pick_marker_by_skill(side_index, without_keeper[role], role);
        chosen := taker[side_index, role];
        done := true;
      end
      else if (key = #13) and not player_unavailable(squad[line]) then
      begin
        chosen := squad[line];
        done := true;
      end;
      move_word_wrap(line, 11);
    until done;
    screen^ := spare_screen^;
    choose_captain_or_taker := chosen;
  end;
end;

{ D050. Season, streaks at home, away and in all, and the best and the worst results }
procedure update_country_match_records(var fixture: fixture_record);
var
  side_index: shortint;
  place: word;
  home: word;

  { D016 }
  procedure increment_match_streak(var run: streak; place_index: word);
  begin
    inc(run[1, place_index]);
    inc(run[1, 2]);
  end;

  { D032 }
  procedure clear_match_streak(var run: streak; place_index: word);
  begin
    run[1, place_index] := 0;
    run[1, 2] := 0;
  end;
begin
  with fixture do
  begin
    for side_index := 0 to 1 do
    begin
      with countries^[team[side_index]].season[1] do
      begin
        if winner = no_winner then
          inc(drawn)
        else if winner = side_index then
          inc(won)
        else
          inc(lost);
        inc(goals_for, score[side_index]);
        inc(goals_against, score[shortint(side_index = 0)]);
      end;
    end;
    for side_index := 0 to 1 do
    begin
      with countries^[team[side_index]] do
      begin
        home := byte((side_index = 1) and second_team_is_host(fixture));
        if (winner = no_winner) or (winner = side_index) then
        begin
          increment_match_streak(unbeaten, home);
          clear_match_streak(losing, home);
        end;
        if (winner = no_winner) or (winner <> side_index) then
        begin
          increment_match_streak(winless, home);
          clear_match_streak(winning, home);
        end;
        if winner = side_index then
        begin
          increment_match_streak(winning, home);
          clear_match_streak(winless, home);
        end
        else if winner <> no_winner then
        begin
          increment_match_streak(losing, home);
          clear_match_streak(unbeaten, home);
        end
        else
        begin
          clear_match_streak(losing, home);
          clear_match_streak(winning, home);
        end;
      end;
    end;
    if winner <> no_winner then
      for side_index := 0 to 1 do
      begin
        with countries^[team[side_index]] do
        begin
          if fixture_kind_in_result_set(fixture) and (team[side_index] <> host_country(fixture)) then
            place := 2
          else
            place := byte(side_index);
          if fixture_absolute_margin(fixture) >= fixture_absolute_margin(best[shortint(winner = side_index),
              place]) then
            best[shortint(winner = side_index), place] := fixture;
        end;
      end;
    for side_index := 0 to 1 do
      for place := 0 to 2 do
      begin
        with countries^[team[side_index]] do
        begin
          if winning[1, place] > winning[0, place] then
            winning[0, place] := winning[1, place];
          if losing[1, place] > losing[0, place] then
            losing[0, place] := losing[1, place];
          if winless[1, place] > winless[0, place] then
            winless[0, place] := winless[1, place];
          if unbeaten[1, place] > unbeaten[0, place] then
            unbeaten[0, place] := unbeaten[1, place];
        end;
      end;
  end;
end;

{ D44C }
function second_team_is_host(var fixture: fixture_record): boolean;
begin
  with fixture do
    second_team_is_host := host_country(fixture) = team[1];
end;

{ D47E. A result only, for matches nobody watches }
procedure quick_result_silent(var fixture: fixture_record);
var
  side_index: shortint;
  i: word;
begin
  with fixture do
  begin
    prepare_computer_sides(fixture);
    compute_team_line_strengths(team[1], 1, second_is_host);
    compute_team_line_strengths(team[0], 0, 0);
    roll_quick_goals(12);
    score := goals_scored;
    if score[0] = score[1] then
      winner := no_winner
    else
      winner := shortint(score[1] > score[0]);
    if result_needs_winner(fixture) then
    begin
      roll_quick_goals(4);
      score := goals_scored;
      if score[0] = score[1] then
        winner := shortint(random_coin_flip)
      else
        winner := shortint(score[1] > score[0]);
    end;
    for side_index := 0 to 1 do
    begin
      with countries^[team[side_index]] do
        for i := 1 to 11 do
        begin
          with players^[squad[i]] do
            performance := $7FFF;
        end;
    end;
  end;
end;

{ D733. One minute of a match that is only calculated. New totals are drawn from the strengths; goals beyond the old ones
  are given a minute each, and count if it is the present one }
procedure quick_match_engine;
var
  before: side_bytes;
  kept: side_bytes;
  minute_of: array[0..1, 1..16] of byte;
  i: word;
  unused_28: array[1..2] of byte;
  scorer_place: word;
  unused_2B: array[1..1] of byte;
  scoring_side: shortint;
  side_index: shortint;
  scored_now: byte;

  { D5C1. One pair of players at random. One commits a foul if he is the less skilled, goes in hard or by a chance of
    1 in 20, and wins a draw of hardness }
  procedure roll_quick_foul;
  var
    fouling_side: shortint;
    slots: array[0..1] of word;
  begin
    slots[1] := random_1_to_n(10) + 1;
    slots[0] := attack_chance[slots[1]];
    for fouling_side := 0 to 1 do
      inc(slots[fouling_side], side_base[fouling_side]);
    if not pitch[slots[1]].unavailable and not pitch[slots[0]].unavailable then
    begin
      fouling_side := shortint(random_coin_flip);
      with pitch[slots[fouling_side]] do
        if (skill(tackling) < pitch[slots[shortint(fouling_side = 0)]].skill(dribbling)) and (tactic(go_in_hard)
            or random_is_one(20))
            and (random_1_to_n(player_hardness(player)) >
            random_1_to_n(player_hardness(pitch[slots[shortint(fouling_side = 0)]].player))) then
        begin
          challenger := slots[fouling_side];
          holder := slots[shortint(fouling_side = 0)];
          foul_dispatch;
        end;
    end;
  end;
begin
  in_play := 1;
  spare_screen^ := screen^;
  scored_now := 0;
  ticks := 0;
  kept := goals_scored;
  fill_bytes(minute_of, 32, 0);
  before := kept;
  word(goals_scored) := 0;
  compute_team_line_strengths(playing[1], 1, second_is_host);
  compute_team_line_strengths(playing[0], 0, 0);
  roll_quick_goals(first_goal_chance[shortint(half_length = 15)]);
  for side_index := 0 to 1 do
  begin
    if random_is_one(attack_chance[shortint(test_bit(full_pitch, countries^[playing[side_index]].team_tactics))]) then
      inc(match_stats[side_index, corners]);
    if random_is_one(defence_chance[shortint(test_bit(push_forward, countries^[playing[side_index]].team_tactics))]) then
    begin
      inc(match_stats[side_index, on_target]);
      inc(match_stats[shortint(side_index = 0), saves]);
    end;
  end;
  for side_index := 0 to 1 do
    if goals_scored[side_index] > before[side_index] then
    begin
      dec(goals_scored[side_index], before[side_index]);
      for scoring_side := 0 to 1 do
        for i := 1 to goals_scored[scoring_side] do
          minute_of[scoring_side, i] := random_1_to_n(second_goal_chance[shortint(half_length = 15)]);
      for scoring_side := 0 to 1 do
        for i := 1 to goals_scored[scoring_side] do
          if (scored_now = 0) and (minute_of[scoring_side, i] = minute) and (before[scoring_side] < 15) then
          begin
            repeat
              scorer_place := fouling_slot[random_1_to_n(30)];
            until not player_unavailable(countries^[playing[scoring_side]].squad[scorer_place]);
            inc(before[scoring_side]);
            with countries^[playing[scoring_side]] do
            begin
              holder := side_base[scoring_side] + squad_slot_of_player(squad[scorer_place], playing[scoring_side]);
              record_goal(scoring_side, holder, minute_of[scoring_side, i]);
              scored_now := 1;
              side_index := 1;
            end;
          end;
    end;
  goals_scored := before;
  draw_big_digits(minutes_left, 3);
  draw_score(screen_holder(screen));
  for i := 1 to 22 do
  begin
    with pitch[i] do
      if minutes_left mod 5 = 0 then
      begin
        with players^[player] do
          if energy > 1 then
            dec(energy);
      end;
  end;
  if (competitive <> 0) and (scored_now = 0) then
    roll_quick_foul;
  if scored_now = 0 then
    check_substitutions
  else
  begin
    draw_match_summary(0);
    after_goal;
  end;
  match_key_poll;
end;

{ DAF8 }
function next_fixture_is_tour(country_index: word): boolean;
begin
  next_fixture_is_tour := find_next_managed_fixture and friendly_continents_differ(country_index,
      fixtures^[managers_fixture]);
end;

{ DB38 }
function on_tour(country_index: word): boolean;
var
  i: word;
begin
  on_tour := false;
  if next_fixture_is_tour(country_index) then
  begin
    i := 36;
    while (i > 0) and (fixtures^[country_fixtures^[country_index, i]].score[0] >= to_watch) do
      dec(i);
    on_tour := (i > 0) and friendly_continents_differ(country_index, fixtures^[country_fixtures^[country_index,
        i]]);
  end;
end;

{ DBFA }
function squad_change_allowed(country_index: word): boolean;
begin
  with game_state^ do
    squad_change_allowed := not message_if(advised[turn], no_change + ' during finals')
        and not message_if(on_tour(country_index), no_change + ' whilst on tour');
end;

{ DC7E. Exchanges a man of the squad for any stronger one of the pool in the same position }
procedure assistant_recommend_squad;
var
  j: word;
  i: word;
  times: word;
  country_index: word;
begin
  with game_state^ do
  begin
    country_index := team_table^[turn + 128].country;
    if squad_change_allowed(country_index) then
      for times := 1 to 2 do
      begin
        with countries^[country_index] do
          for i := 1 to 20 do
            for j := pool_base[turn] to pool_base[turn] + 79 do
              if (players^[squad[i]].position = players^[pool^[j]].position)
                  and (player_strength(squad[i]) < player_strength(pool^[j])) then
                swap_bytes(squad[i], pool^[j], 2);
      end;
  end;
end;

{ E44F. Views: 1 the squad, 2 the pool. A man can be picked up in one and put down in the other }
procedure select_team_screen(country_index: word);
var
  holding: byte;
  leaving: byte;
  side_index: shortint;
  view: word;
  held_view: word;
  held_index: word;
  held_line: word;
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
    if view = 1 then
      select_team_cursor_index := squad_line
    else
      select_team_cursor_index := pool_selection_index;
  end;

  { DE51 }
  function select_team_word_pointer(which: word; index: word): word_ptr;
  begin
    if which = 1 then
      select_team_word_pointer := @countries^[country_index].squad[index]
    else
      select_team_word_pointer := @pool^[index];
  end;

  { DEA6 }
  procedure swap_select_screen_players;
  begin
    with game_state^ do
      if (view <> 2) or squad_change_allowed(country_index) then
        if holding <> 0 then
        begin
          holding := 0;
          held_line := 0;
          swap_bytes(word_ptr(select_team_word_pointer(view, select_team_cursor_index))^,
              word_ptr(select_team_word_pointer(held_view, held_index))^, 2);
          if in_match then
            resort_pitch_and_bench
          else
            sort_squad_by_position(country_index);
        end
        else if (holding = 0) and (word_ptr(select_team_word_pointer(view, select_team_cursor_index))^ <> 0) then
        begin
          held_index := select_team_cursor_index;
          held_view := view;
          if view = 2 then
            held_line := pool_line[turn] + pool_top[turn] - 1
          else
            held_line := 0;
          holding := 1;
        end;
  end;

  { E022. The first call picks a player up, the second exchanges him with another; one of the two has to be in the
    first team }
  procedure swap_in_match_squad_players;
  var
    later: word;
    earlier: word;
  begin
    if holding = 0 then
    begin
      if message_if(word_ptr(select_team_word_pointer(view, select_team_cursor_index))^ = 0,
          'There is no player here') then
        exit;
      held_index := select_team_cursor_index;
      held_view := view;
      holding := 1;
    end
    else
    begin
      holding := 0;
      if not message_if((squad_line < 12) = (held_index < 12), 'Illegal substitution') then
      begin
        later := max(squad_line, held_index);
        earlier := min(squad_line, held_index);
        with countries^[country_index] do
        begin
          if message_if(player_unavailable(squad[later]), player_names^[squad[later]] + ' cannot play')
              or message_if(test_bit(sent_off, players^[squad[earlier]].status), 'Nice try') then
            exit;
          swap_bytes(squad[later], squad[earlier], 2);
          swap_bytes(morale_before[side_index, later], morale_before[side_index, earlier], 1);
          marking[side_index, earlier] := 0;
          swap_bytes(marking[side_index, later], marking[side_index, earlier], 2);
          refresh_pitch_slot(side_index, side_base[side_index] + earlier, later);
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
    i: word;
    row: word;
  begin
    with game_state^ do
    begin
      with countries^[country_index] do
      begin
        unpack_to(packed_454C, back_screen);
        unpack_to(packed_26F2, back_screen);
        unpack_to(packed_57F0, back_screen);
        row := 2;
        for i := pool_top[turn] to pool_top[turn] + 20 do
        begin
          inc(row);
          draw_squad_row(pool^[pool_base[turn] + i - 1], row, 65);
          if i = held_line then
            fill_attr_bytes(back_screen^[row, 65], 143, 12);
        end;
        if tactics_locked = 0 then
        begin
          unpack_to(packed_269C, back_screen);
          unpack_to(packed_268A, back_screen);
        end;
        draw_player_screen(word_ptr(select_team_word_pointer(view, pool_selection_index))^);
        highlight_back(pool_line[turn] + 2, 65, 12);
      end;
    end;
  end;
begin
  with game_state^ do
  begin
    turn := countries^[country_index].manager - 128;
    if not in_match then
    begin
      tactics_locked := 0;
      sort_squad_by_position(country_index);
    end;
    holding := 0;
    view := 1;
    if in_match then
      side_index := shortint(playing[1] = country_index);
    held_line := 0;
    repeat
      if view = 1 then
        draw_squad_screen(country_index, squad_purpose[tactics_locked])
      else
        draw_pool_view;
      if tactics_locked <> 0 then
        unpack_to(packed_1AF6, back_screen);
      if not is_summary then
        if tactics_locked <> 0 then
          unpack_to(packed_2568, back_screen)
        else if not match_begun then
        begin
          unpack_to(packed_1B42, back_screen);
          if view = 1 then
            unpack_to(packed_58E6, back_screen);
        end
        else if substitutes[side_index] = 0 then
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
      if holding <> 0 then
      begin
        if not match_begun then
          unpack_to(packed_2672, back_screen);
        if (held_view = 1) and (view = 1) and (squad_line <> held_index) then
          fill_attr_bytes(back_screen^[held_index + 2 + byte(held_index > 11), 65], 143, 12);
      end;
      screen^ := back_screen^;
      read_key;
      leaving := 0;
      if (key = #27) and (holding = 0) then
        if view = 1 then
          leaving := 1
        else
          key := #174;
      if (holding <> 0) and (key = #27) then
      begin
        holding := 0;
        held_line := 0;
      end
      else
        case upcase(key) of
          #13:
            if not match_begun then
              swap_select_screen_players
            else if tactics_locked = 0 then
              if (must_answer <> 0) and (substitutes[side_index] > 0) then
                swap_in_match_squad_players
              else if (may_substitute = 0) and (substitutes[side_index] > 0) then
                may_substitute := 1
              else
                may_substitute := 0;
          #174, #175:
            if not match_begun then
              if view = 1 then
                view := 2
              else
                view := 1;
          #160:
            edit_player_name(word_ptr(select_team_word_pointer(view, select_team_cursor_index))^, 8, 2);
          'R', 'C':
            if tactics_locked = 0 then
              edit_player_position(word_ptr(select_team_word_pointer(view, select_team_cursor_index))^);
          'T':
            if tactics_locked = 0 then
              edit_own_tactics(word_ptr(select_team_word_pointer(view, select_team_cursor_index))^, view = 1);
          #182:
            if (view = 1) and not gone[turn] and not match_begun then
              assistant_recommend_squad;
        else
          if view = 1 then
            move_word_wrap(squad_line, 20)
          else
            scroll_list(pool_line[turn], pool_top[turn], 21, 80);
        end;
    until leaving <> 0;
    sort_pool_by_position;
  end;
end;

{ E80D }
function ask_watch_match(var fixture: fixture_record): boolean;
var
  side_index: shortint;
begin
  match_setup(fixture);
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
  for side_index := 0 to 1 do
    reset_team_tactics(playing[side_index]);
  if chosen_list = 1 then
    exit;
  fixture.score[0] := to_watch;
  in_match := false;
end;

{ E929 }
procedure show_updated_group_tables(country_index: word; browsing: byte);
begin
  update_group_tables;
  competition_table_view(browsing, group_number, country_index);
end;

{ ED8A }
procedure in_match_menu(may_leave: byte);
var
  done: boolean;
  side_index: shortint;
  unused_3: array[1..1] of byte;
  country_index: word;
  item: word;
  unused_9: array[1..2] of byte;
  old_tactics: word;

  { E949 }
  procedure open_selected_team_screen;
  begin
    if not is_managed(country_index) then
      view_squad_screen(country_index, 1)
    else
    begin
      game_state^.turn := countries^[country_index].manager - 128;
      select_team_screen(country_index);
    end;
  end;

  { EA09. fill_bytes clears one byte more than count has; it is vacancies, which nothing else sets to 0 }
  function first_team_valid: boolean;
  var
    vacancies: byte;
    count: array[0..13] of byte;
    i: word;
    side_number: shortint;
    kept_country: word;
    valid: array[0..1] of byte;
  begin
    kept_country := country_index;
    for side_number := 0 to 1 do
      valid[side_number] := byte(not is_managed(playing[side_number]));
    for side_number := 0 to 1 do
      if is_managed(playing[side_number]) then
      begin
        country_index := playing[side_number];
        fill_bytes(count, 15, 0);
        valid[side_number] := 1;
        for i := 1 to 11 do
        begin
          with countries^[country_index] do
          begin
            if squad[i] = 0 then
              inc(vacancies)
            else if not player_unavailable(squad[i]) then
              inc(count[players^[squad[i]].position]);
            if not match_begun and player_unavailable(squad[i]) then
              valid[side_number] := 0;
          end;
        end;
        if not message_if(valid[side_number] = 0, country_names^[country_index]
            + ' has an ineligible player in the first team') then
          valid[side_number] := byte(not message_if(count[0] > 1, country_names^[country_index]
              + ' has too many ' + position_name[0] + 's') and not message_if(count[0] = 0,
              country_names^[country_index] + ' has no ' + position_name[0])
              and not message_if(vacancies <> 0, country_names^[country_index]
              + ' has a vacancy in the first team'));
        i := 1;
        while (valid[side_number] <> 0) and (i <= 13) do
        begin
          valid[side_number] := byte(not message_if(count[i] > 3, country_names^[country_index]
              + ' has too many ' + position_name[i] + 's'));
          inc(i);
        end;
      end;
    first_team_valid := (valid[0] <> 0) and (valid[1] <> 0);
    country_index := kept_country;
  end;
begin
  if may_leave <> 0 then
    spare_screen^ := screen^;
  resort_pitch_and_bench;
  if is_managed(playing[1]) then
    side_index := 1
  else if is_managed(playing[0]) then
    side_index := 0
  else
    side_index := 1;
  item := list_first_row[side_index];
  repeat
    repeat
      if not (item in [3..4, 8..9]) then
        side_index := shortint(item < 6);
      country_index := playing[side_index];
      draw_match_lineups;
      if is_summary then
        write_at_attr(7, 'exit', 20, 39, back_screen);
      unpack_to(packed_2598, back_screen);
      highlight_back(menu_item_row[item], menu_item_column[item], menu_item_width[item]);
      write_at_attr(7, on_off[game_state^.replays], 25, 61, back_screen);
      show_and_move(item, 10);
      done := (key = #27) and match_begun;
      case key of
        #171:
          item := list_step[shortint(is_managed(playing[1]))];
        #176:
          item := list_first_row[shortint(is_managed(playing[1]))];
        #174, #175:
          if item in [1..2, 6..7] then
            inc(item, step[shortint(item < 6)] * 5)
          else
            item := list_step[shortint(key = #174)];
        #182:
        begin
          with game_state^ do
            replays := byte(replays = 0);
        end;
        ' ':
          open_selected_team_screen;
      end;
      if key = #13 then
        case item of
          1, 6:
          begin
            unpack_to(packed_1E4C, back_screen);
            if is_managed(country_index) and (tactics_locked = 0) then
              unpack_to(packed_1EB4, back_screen);
            draw_country_name(country_index, 9, 64);
            old_tactics := countries^[country_index].team_tactics;
            edit_team_tactics(country_index);
            if countries^[country_index].team_tactics <> old_tactics then
              lineup_changed := 1;
          end;
          2, 7:
            open_selected_team_screen;
          4, 9:
            draw_match_summary(1);
          3, 8:
            if not message_if(viewing_file, 'Not available') then
              show_updated_group_tables(country_index, 1);
        else
          done := true;
        end;
    until done;
  until first_team_valid;
  if match_begun then
    screen^ := spare_screen^;
  match_begun := true;
  resort_pitch_and_bench;
end;

{ F1F6 }
procedure run_match(var fixture: fixture_record);
var
  side_index: shortint;
  i: word;
  unused_5: array[1..2] of byte;

  { F098 }
  procedure play_match;
  begin
    first_half;
    half_end_sweeps;
    pre_half_sequence;
    fixture.score := goals_scored;
    with fixture do
      if score[0] = score[1] then
        winner := no_winner
      else
        winner := shortint(score[1] > score[0]);
    if (needs_winner <> 0) and (fixture.winner = no_winner) then
    begin
      play_first_extra_time_half;
      play_second_extra_time_half;
      fixture.score := goals_scored;
      with fixture do
      begin
        if score[0] = score[1] then
          winner := no_winner
        else
          winner := shortint(score[1] > score[0]);
        taker_ready := 0;
        if fixture.winner = no_winner then
        begin
          penalty_shootout;
          fixture.winner := shortint(goals_scored[1] > goals_scored[0]);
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
  match_setup(fixture);
  in_match_menu(1);
  picture^ := field^;
  copied_picture^ := field^;
  for side_index := 0 to 1 do
    for i := 1 to 20 do
    begin
      with countries^[playing[side_index]] do
        if squad[i] <> 0 then
        begin
          morale_before[side_index, i] := players^[squad[i]].morale;
          if i < 12 then
            players^[squad[i]].performance := 55;
        end;
    end;
  play_match;
  copied_picture^ := picture^;
  select_man_of_the_match;
  if quick = 0 then
    snapshot_match_state;
  draw_match_summary(1);
  update_group_tables;
  is_summary := true;
  tactics_locked := 1;
  if last_key in [#13, #27] then
    in_match_menu(1);
  if (quick = 0) and ask_do_you_want('to save the match summary to disk') then
    save_goal_file;
  restore_match_player_state;
  is_summary := false;
  if fixture.kind <> friendly then
    show_updated_group_tables(playing[1], 0);
  for side_index := 0 to 1 do
    if not is_managed(playing[side_index]) then
      reset_team_tactics(playing[side_index]);
  match_begun := false;
  in_match := false;
  tactics_locked := 0;
  update_country_match_records(fixture);
  for side_index := 0 to 1 do
    if is_managed(playing[side_index]) then
      update_pool_player_state(playing[side_index]);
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
