# Architecture of Goal (version 2)

How the 1993 program is built, read from the source in `src/pascal`. It describes the original as it is; the names are ours. A number such as
`9564` is the offset of a routine in its unit, as in the comments of the source. Numbers in the text are those of the code.

- [The program](#the-program)
- [The world and its calendar](#the-world-and-its-calendar)
- [One match, three ways to play it](#one-match-three-ways-to-play-it)
- [The watched match](#the-watched-match)
- [The calculated match](#the-calculated-match)
- [After the match](#after-the-match)
- [Random numbers](#random-numbers)
- [What to know before porting it](#what-to-know-before-porting-it)

## The program

A 16-bit DOS program in text mode, 80 x 25 cells, written in Turbo Pascal 5.5. It has no threads and no events: one
routine calls the next, and whoever wants a key waits for it.

```mermaid
graph TD
  goal[goal: start] --> news[news: main menu, playing the fixtures, news pages]
  news --> matchday[matchday: the match and its screens]
  news --> manage[manage: countries, players, competitions, saved games]
  matchday --> manage
  matchday --> helpview[helpview: help]
  news --> helpview
  manage --> globals[globals: types, tables, screens, state]
  matchday --> globals
  news --> globals
  globals --> utility[utility: screen, keys, files, sound, random numbers]
  helpview --> utility
```

`memory` allocates the arrays when the program starts; `empty` does nothing. A unit uses only units further down, so there are no cycles.

| Data | Where | What |
| --- | --- | --- |
| `countries` | heap | 128 countries: squad of 20, ranks, team tactics, records |
| `players` | heap | 3,060 players of 20 bytes: age, ability, position, condition, cards |
| `pool` | heap | 80 more players for each of up to 6 managers |
| `fixtures`, `country_fixtures` | heap | every match of the cycle, and for each country the numbers of its own |
| `group_tables`, `scorers`, `honours`, `records` | heap | the competitions and the lists |
| `team_table` | heap | for each manager, human or not: country, skill, standing with the board |
| `game_state` | heap | year, stage, next fixture, whose turn it is, options |
| everything of the match | data segment of `matchday` | 22 footballers, the ball, the commentary, the copies for a replay |

A saved game (`.GL`) is these heap arrays and some tables, one after the other (`save_or_load_game`); there is no other format and no version number.

**Screens.** `screen` points to the memory of the video card. A page is put together in `back_screen` and then copied as a whole. The 104 fixed screens and
overlays are packed constants in `globals`, unpacked by `unpack_to`. During a watched match the program draws straight on the screen.

**Little is stored about a player.** Skills, hardness, leadership and whether he is two-footed are calculated each time from his `ability`,
`profile`, `rating` and `peak_age`. The twelve skills are `skill_curve[profile, ...]`, in the order that suits his club position, times his ability (`derived_skill`).

## The world and its calendar

`main_menu_loop` gives every manager a turn. After the last one, `play_round` plays on:

```mermaid
graph LR
  menu[main_menu_loop] --> round[play_round] --> fixtures[play_fixtures]
  fixtures -->|a managed team has played| menu
  fixtures -->|no fixture left| end_[stage_end] --> run[run_stage: draws the next fixtures] --> menu
```

There is no date. The calendar is the list `fixtures`, and `next_fixture` is the present. A stage draws all its fixtures at once, and knock-out stages do it round by
round (`rounds_left`). The stages follow each other for ever:

| Stage | Drawn by | Rounds |
| --- | --- | --- |
| 2 continental qualifying | `stage_qualifying` | 1 |
| 3 continental finals, groups | `stage_continental_finals` | 1 |
| 4 continental semi-finals, final and third place | `stage_continental_knockout` | 2 |
| 5 World Cup qualifying | `stage_qualifying` | 1 |
| 6 play-offs between continents 3 and 4 | `stage_playoffs` | 1 |
| 7 World Cup, groups | `stage_world_cup_groups` | 1 |
| 8 World Cup, last sixteen to the final | `stage_world_cup_knockout` | 4 |

At 2 and 5 `years` goes up and the countries are ranked anew; at 2, 3, 5 and 7 all players get older. The number of a stage is also the `kind` of its
matches, except in knock-out rounds (see `globals`).

## One match, three ways to play it

| | Routine | Players act | When |
| --- | --- | --- | --- |
| **Watched** | `watched_match_engine` (9564) | one by one, on the pitch | the user has chosen to watch |
| **Calculated by the minute** | `quick_match_engine` (D733) | only as sums, except scorers and fouls | the user presses R during a watched match |
| **Result only** | `quick_result_silent` (D47E) | only as sums | all other matches |

The first two share everything around them: `run_match` (F1F6), the clock, the commentary, cards, injuries and substitutions. That is why R works in the
middle of a match: only the inside of `match_tick_loop` changes. The third shares only the arithmetic of the second.

The two kinds of engine do not have a common model. The watched one has no notion of the strength of a team: its result comes out of 22 single players. The
others know only four sums for each team.

## The watched match

### From the whistle to the end

```mermaid
graph TD
  setup[match_setup: line-ups, computer teams, everything to 0] --> menu[in_match_menu]
  menu --> first[first_half: 91 to 45 minutes left]
  first --> half[pre_half_sequence: summary, menu, second half to 0, then added time]
  half --> draw{level, and a winner is needed?}
  draw -->|yes| extra[two halves of extra time, 31 to 15 to 0]
  extra --> still{still level?}
  still -->|yes| pens[penalty_shootout]
  draw -->|no| after[man of the match, summary, tables, records]
  still -->|no| after
  pens --> after
```

Every half is `run_one_half`, and that is one loop, `match_tick_loop` (97D0). Each pass does this:

1. After a goal: the replay. After a change or at a restart: `snapshot_match_state`, for the next replay.
2. `watched_match_engine`: one round, in which every player has a turn.
3. `track_offside_line` and the referee.
4. `match_clock`: 37 rounds are a minute. The clock stands while the ball is out of play (`in_play` = 0).

Cards, red cards and injuries each add a minute, at most five, played after the 90th.

### The pitch is the screen

The pitch has 17 x 75 cells: `x` from -8 to 8 across, `y` from -37 to 37 along, the goals at `y` = 38 and -38 between `x` = -1 and 1. A `point` is two bytes,
often compared as one word. The team that attacks towards positive `y` changes at half-time (`direction_of_play`), and `mirrored` turns a place round
for the other team, so all tactics are written for one direction.

`picture` is this pitch *and* the video memory. A player finds out whether a cell is taken by looking at the character on the screen there (`may_run`, 86D0). So the screen
is part of the state of the match.

### The objects

```mermaid
classDiagram
  sprite <|-- footballer
  sprite <|-- match_ball
  sprite <|-- referee_sprite
  class sprite { at, was: point; look: cell; move; hide }
  class footballer { slot, player; target, post, offset; state, timer; extra, misplaced; update }
  class match_ball { dx, dy; timer; loose, flying; roll }
```

`pitch[1..22]` are the footballers. Slots 1 to 11 are side 1, `team[1]` of the fixture, which has the advantage of the home team if it is the host;
12 to 22 are side 0. Slots 1 and 12 keep goal. A few variables say who has to do with the ball:

| Variable | Slot of |
| --- | --- |
| `holder` | the player who has it, or played it last |
| `challenger` | the player it is meant for, or who fights for it |
| `nearest_of_side`, `nearest_behind` | for each team, the nearest to it, and the nearest between it and his own goal |
| `offside_slot` | the player who will be offside if he gets it |

`ball.loose` is 1 while the ball is on its way, and until the taker of a restart is ready; at a player's feet it is 0.

### One round

`watched_match_engine` has 22 steps. In each step

- the ball may move by one step (`match_ball.roll`), if it is loose and `waiting_time` allows it here. The more way it still has to go, the more often it
  moves: usually up to 6 steps a round at first, and 1 at the end. High balls are slower, shots count as low;
- then every player who is at the ball may react (`meet_ball`), the goalkeeper first if it is a shot;
- one player has his turn (`footballer.update`), in the fixed order `moving_order`, which alternates between the teams;
- noise, a look at the keyboard, and the pause of the chosen speed. **Speed is only waiting**: it changes nothing in the match.

### A player's turn

`update` (8AE9) chooses the method by his `state`, moves him one cell towards `target`, and tires him: about 180 rounds on the move cost one point of energy.

```mermaid
stateDiagram-v2
  lining_up --> is_ready: in his place
  lining_up --> kicking_off: the holder
  is_ready --> playing_on: the ball is kicked
  kicking_off --> playing_on
  playing_on --> recovering: beaten, or has thrown, crossed or tackled in vain
  recovering --> playing_on: timer over
  playing_on --> restart: ball out, foul
  restart --> playing_on: taken
  playing_on --> waiting: goal
  waiting --> lining_up
  playing_on --> walking_off: end of a half
  walking_off --> is_off
  is_off --> lining_up: second half
```

`restart` stands for `at_throw_in`, `at_goal_kick`, `at_corner`, `at_penalty` and `at_free_kick`. All 22 are put into it together by `restart_setup` (6BF1), and each
has a method that says what the taker, his team and the others do.

In open play `footballer.play` (57AC) tries these in turn, and the first that applies is his turn:

1. **He has the ball** (`on_the_ball`): see below.
2. **The ball is meant for him:** he runs to where it lands.
3. **He is at the ball of an opponent:** `challenge_duel`, a tackle.
4. **Otherwise** he runs for the ball if he is the nearest, or follows his opponent, or goes to his place.

**His place** is the `post` of his position (`start_post`) plus an `offset` that moves forward when his team has the ball and back when it has not. How far depends on
his line and on three tactics: full pitch, stand ground and offside trap (`attack_depth`, `defence_depth`). A marker stays goal side of his man, and further
away the more the man's feinting is better than his marking.

**With the ball**

- near the goal he shoots: each round with a chance of 1 in 1 to 3, by position (`shot_chance`), and certainly if the goalkeeper is still recovering;
- far back he may give it a long kick, one time in four;
- otherwise he keeps it for a while, a shorter one with "quick pass" or when he is tired, and then crosses from the wing, passes, or runs with the ball
  (`holder_action_choice`). Wingers run, forwards mostly; full-backs and wide midfielders only with "push forward"; in his own half everybody passes.

A run with the ball is a pass to himself (`move_ball_to`). A pass goes to a near or a far team mate, by the tactic "long passes".

### How chance and skill meet

`footballer.skill` (278A) is the only place where a player's condition counts:

    condition = morale + 1 (0 if morale is 32 or more) + energy (always 32 for penalties)
    value     = the skill from ability, profile and club position; half if he plays out of position
    skill     = condition * value / 256 + value / 4
              + extra, for kicking, heading, shooting and penalties, and for keeping against a penalty or free kick
              + 1/16 at home

`extra` comes from the skill of the manager and the leadership of the captain. Morale of 32 and more, "over-confident", counts as none.

There are two kinds of test:

- **alone:** `succeeds(skill)` fails one time in `skill div 32 + 1`;
- **against another:** both draw a number up to their value, and the higher one wins.

| Event | Test |
| --- | --- |
| Pass, cross, long ball | alone, with the skill in `event_skill`; if it fails, it goes astray or is too short |
| Tackle on the ground | tackling (four times as much in the own half) against dribbling |
| Tackle in the air | heading against heading |
| Foul | only after a tackle that failed: a chance of 1 in (18 - hardness), or always with "go in hard"; then hardness against hardness. Half of them are given as fouls, and in the own penalty area only half of those; the other half win the ball |
| Card | 1 in 4 of the fouls; the second one is red. Otherwise 1 in 32 red at once |
| Injury | 1 in 16 of the fouls, to the one who is less hard |

### A goal

It is decided in two parts. **When the ball is struck** (`shoot`, 3C3F) `shot_is_good` is drawn: shooting, or heading for a header, or 1 in 4 anyway, or always
if the shooter is past the goalkeeper. **On its way** the ball can still be stopped:

- by a defender it passes, who deflects it;
- by the goalkeeper (`duel`, 5B36): keeping against up to four times the way the ball could still go, so hard shots are difficult, and shots from far away are easier. He holds it or it rebounds;
- by the post or the bar, 1 in 12, just before the line.

If it reaches the goal line between the posts, `ball_at_goal_mouth` (690C) looks at what was drawn at the start: goal, or over the bar or wide. If the scorer was offside, the goal is
shown and taken back.

A penalty has no such draw. Each time he could react the goalkeeper does nothing two times in three; if the ball arrives, the taker's skill in penalties against a
number up to 32 decides. A direct shot from a free kick can score either way.

**Offside.** When the ball is played, `launch_ball` remembers the first team mate beyond the last defender (`offside_slot`), and the flag goes up.
The whistle comes later: at the next pass or tackle, whoever makes it, when the ball leaves the pitch, or instead of a goal.

### Replays and saved goals

A replay is not a recording. At every restart, substitution and change of tactics `snapshot_match_state` (15B9) copies the match, both teams
and **the random seed**. `action_replay` puts the copy back and
lets the engine run on: the same numbers give the same play, up to the same goal. A saved goal (`.HIL`) is this copy in a file, and a saved summary (`.SUM`) is the copy from the end.

### The computer as a manager

- **Before the match** `choose_computer_lineup` (B11F) brings in stronger substitutes and replaces who cannot play.
- **Tactics** start from those of the country in `GOAL.DAT`; the stronger team gets up to two more, drawn at random (`computer_tactic_change`, BD83).
- **After each goal** `update_computer_tactics` (C173): up to one goal apart it plays as at the start; two behind it takes up as many as three more, drawn at
  random, two ahead it drops as many; three behind it takes up most of them and may turn a midfielder or winger into a forward, three ahead it drops most.
- **Substitutions** (`check_substitutions`, 8062), at restarts in the last 35 minutes: whoever has a performance below 90 less the minutes left. Every player starts with 55, and
  each line of commentary about him adds or takes away points (`line_performance`). So **the commentary is not only text**: it decides who is taken off, and the man of the match.
- Five substitutes in a friendly, two otherwise.

## The calculated match

`compute_team_line_strengths` (0BC4) reduces a team to four sums: goalkeeper, defence, midfield and attack.

    strength of a player = ability - 62 + energy + morale      (0 if he cannot play, at most 256)
                         + manager's skill / 8 + 16

Left and right backs count half for defence and half for midfield, forward midfielders and wingers half for midfield and half for attack. "Push forward", "full pitch" and "stand ground" move a little from defence to attack. The team at home gets an eighth more.

`roll_quick_goals` (B19D) then gives each team a number of chances. A chance is a goal if three draws are won, one after the other:

1. midfield against midfield,
2. attack against **twice** the defence,
3. attack against the goalkeeper.

- **Result only:** 12 chances each. If a winner is needed, 4 more, and then a coin.
- **By the minute:** each minute a whole match of 12 chances (16 in extra time) is drawn. If it has more goals than there are so far, each goal gets a minute at random, and it counts only if that is the
  present one; one goal a minute at most. Fouls are drawn between one pair of players a minute, not in friendlies. Scorers are drawn from `fouling_slot`, a table in which
  forwards stand more often.

A penalty shoot-out is always played by the engine of the watched match, also after R.

The other tactics (quick pass, long passes, go in hard, offside trap, man to man) play no part in the result, except that "go in hard" leads to fouls when a match is calculated by the minute.

## After the match

`update_fixture_player_state` (B7FA) for both teams, and `update_pool_player_state` for the pool of a manager:

- **caps** for who played;
- **fitness and energy**: in the finals and on tour they recover little by little (`recover_fitness_energy`), at other times they are drawn anew, because much time has passed;
- **morale** by `fixture_confidence_delta` (B71C), from the ratings and the margin; the same number moves the manager's `standing`. A defeat with -11 or less costs him his job (`manager_standing` in `news` has the exceptions);
- **cards**: a second booking or a red card means one match suspended.

`report_match` in `news` then writes the papers from the result, the statistics and the standing.

## Random numbers

One generator, `random_step` (214B:0688): `seed = seed * 31421 + 6927` modulo 65,536; the result is `seed * n / 65536 + 1`, from 1 to n. It has only 65,536 states.

- **A new game** starts with a seed from the clock: the hour and the minute.
- **Every match** sets the seed to `(years + 1) * next_fixture` (`reseed_foul_draws`, 2648). The same fixture, with the same teams in the same state and the same decisions, always ends the same way.
- The match first draws 255 numbers from 0 to 15 and uses them in turn where a player decides something small (`draw_table_byte`); the rest is drawn when needed.
- The noise of the crowd has its own seed, so sound does not disturb the match.
- The celebration after a success draws until a key is pressed, so waiting there changes the seed until the next match sets it.

## What to know before porting it

- **The order of the draws is the game.** One draw more or less, or in another order, and everything after it is different. `make scenarios` compares this with the original.
- **Conditions are evaluated from left to right and stop early.** A `random_...` on the right of an `and` is often not drawn.
- **Widths matter.** Bytes and words wrap round; there are no checks of range or overflow. Morale over 32 is a case the code uses.
- **The screen is state** in a watched match (above), and so is the commentary.
- **Known quirks**, kept in the source: `first_team_valid` clears one byte too many; the check for a legal first team is compiled but never reached; help fails after 15 visits, because the file stays
  open; a limit of two years, presumably for a trial version, is switched off.

Not known: what two bytes of the country record mean (`unknown_31`), what the author called anything, and why he chose the numbers in the tables.
