; Names used by the committed sources. Routine names start from goal2-archaeology's annotations at 272639d4
; (static/goal-exe/annotations/); the committed file that uses a name states what was checked here.
%define main_menu_loop         r_000E_7439
%define announce_stage         r_000E_60CB
%define welcome_new_manager    r_000E_68A4
%define unit_0791_init         r_0791_F3F2
%define ask_load_saved_game    r_1771_080C
%define country_rating         r_1771_10E7
%define set_managed_countries  r_1771_2D15
%define run_stage              r_1771_76B1
%define init_new_game          r_1771_9B85
%define unit_2138_init         r_2138_0000
%define allocate_arrays        r_2139_0000
%define random_step            r_214B_0688
%define random_1_to_n          r_214B_06B1
%define random_is_one          r_214B_06D0
%define random_coin_flip       r_214B_06FA
%define get_mem_zeroed         r_214B_0A62
%define draw_title_screen      r_214B_179C
%define unit_214b_init         r_214B_206A
%define crt_init               r_2382_0000
%define system_init            r_23E4_0000
%define system_halt            r_23E4_00D8
%define set_load               r_23E4_0831
%define set_union              r_23E4_0900
%define set_store              r_23E4_08BF

; Data-segment offsets (DS = 2581)
manager_loop           equ 0x7B68   ; word: loop variable of the main program
country_names            equ 0x9B68   ; far ptr, 0x810 bytes
player_names            equ 0x9B6C   ; far ptr, 0x8387 bytes
initials            equ 0x9B70   ; far ptr, 0xBF5 bytes
manager_names            equ 0x9B74   ; far ptr, 0x6DB bytes
manager_initials            equ 0x9B78   ; far ptr, 0x87 bytes
countries              equ 0xA917   ; far ptr to 191-byte records, index 1..128
players                equ 0xA91B   ; far ptr to 20-byte records
team_table             equ 0xA91F   ; far ptr to 3-byte records; byte 0 of record 128+m is manager m's country
game_state             equ 0xA923   ; far ptr; byte 0 is the number of managers
pool        equ 0xA927   ; far ptr, purpose not established here
fixtures        equ 0xA92B   ; far ptr, purpose not established here
country_fixtures        equ 0xA92F   ; far ptr, purpose not established here
group_tables        equ 0xA933   ; far ptr, purpose not established here
honours                equ 0xA937   ; far ptr, purpose not established here
records                equ 0xA93B   ; far ptr, purpose not established here
scorers        equ 0xA93F   ; far ptr, purpose not established here
set_const_695A         equ 0x695A   ; 32-byte set constant
set_const_697A         equ 0x697A   ; 32-byte set constant
set_union_A943         equ 0xA943   ; 32-byte set variable

; Globals of unit 214B (declared and explained in src/pascal/u214b.pas)
message_attr           equ 0x7922
highlight_attr         equ 0x7923
alert_attr             equ 0x7924
cursor_keys            equ 0x7926
yes_no_keys            equ 0x7946
tempo                  equ 0x7966
transpose              equ 0x7968
blank_screen           equ 0x796A
blank_row              equ 0x79A4
key_pushed             equ 0x79AE
printer_errors         equ 0x79B0
crlf                   equ 0x79D0
edit_help              equ 0x79D2
insert_mode            equ 0x7A24
goodbye_screen         equ 0x7A26
wait_screen            equ 0x7AEC
monochrome             equ 0xA964
dos_error              equ 0xA965
bytes_read             equ 0xA967
screen                 equ 0xA96A
back_screen            equ 0xA96E
spare_screen           equ 0xA972
key                    equ 0xA976
last_key               equ 0xA977
rng_word_ptr           equ 0xA978
unused_A97C            equ 0xA97C
muted                  equ 0xA9FC
this_year                   equ 0xA9FD
delay_count            equ 0xA9FF

; Globals of unit 16D6 (src/pascal/u16d6.pas)
line_end               equ 0x0AEC
top_line               equ 0x0AEE
top_offset             equ 0x0AF0
row                    equ 0x0AF2
column                 equ 0x0AF3
status_line            equ 0x0AF4
ask_word_line          equ 0x0B50
found_line             equ 0x0B9A
not_found_line         equ 0x0BD4
search_text            equ 0x0C04
buffer                 equ 0x99B0
size                   equ 0x99B4
line_count             equ 0x99B6
unused_99B8            equ 0x99B8
draw_row               equ 0x99BA
help_file              equ 0x99BB

order                  equ 0x9B56
start_tactics          equ 0x9B7C
world_order            equ 0x9BFD
continent_order        equ 0x9C7E
draw_order             equ 0x9CFF
strip                  equ 0x9D80
start_position         equ 0x9F03
playing                equ 0x9B34
substitutes            equ 0x9B3A
marking                equ 0x9A40

; Globals of units not recovered yet, used by unit 000E
managers_fixture       equ 0x9B43
match_stats            equ 0x7B7E
match_scorers          equ 0x7BD1
pool_base              equ 0x6D18
class_first_fixture    equ 0x6936
continent_colour       equ 0x6906
continent_adjective    equ 0x690A
position_name          equ 0x69B6
continent_name         equ 0x6E9A
home_or_away           equ 0x6EBA

; Globals of unit 000E (src/pascal/u000e.pas)
tune                   equ 0x0002
wanted_position        equ 0x0022
advice                 equ 0x0024
expected_place         equ 0x0074
young_age              equ 0x0076
replacement_age        equ 0x0078
congratulation         equ 0x007A
speed_bar              equ 0x00AA
menu_line              equ 0x00B0
menu_row               equ 0x00B2
menu_width             equ 0x00B8

mark_table             equ 0x0EE6
tactic_name            equ 0x6AC0
tactic_order           equ 0x6BC0
name_colour            equ 0x699A
position_glyph         equ 0x69A8
status_label           equ 0x7884
skill_label            equ 0x7894
morale_label           equ 0x78A3
hardness_label         equ 0x78C4
fitness_label          equ 0x78D5
energy_label           equ 0x78F6
leadership_label       equ 0x7917
skill_curve            equ 0x6DD9
skill_order            equ 0x6D26
descriptor             equ 0x6EB4
step                   equ 0x7920
line_strength          equ 0x9B45
lineup_changed         equ 0x9B55
mean_morale            equ 0x9B5A
mean_fitness           equ 0x9B5C
mean_hardness          equ 0x9B5E
mean_energy            equ 0x9B60
mean_age               equ 0x9B62
mean_caps              equ 0x9B64
chosen_country         equ 0x9B66
packed_continent       equ 0x1296
game_changed           equ 0x0C1A
squad_line             equ 0x0C1B
in_match               equ 0x0C1E
match_begun            equ 0x0C1F
transfer_name          equ 0x0C22
initial_letters        equ 0x0C38
manager_count          equ 0x0C4E
count_column           equ 0x0C50
saved_name             equ 0x0C72
file_line              equ 0x0D02
file_top               equ 0x0D04
melody                 equ 0x0D06
line_of_position       equ 0x0D4E
class_of_position      equ 0x0D5C
dashes                 equ 0x0D6A
dash_colour            equ 0x0D7A
role_of_position       equ 0x0D7C
strip_column           equ 0x0D8A
tactic_line            equ 0x0D8E
tactic_row             equ 0x0D90
usable_colour          equ 0x0D92
reached_row            equ 0x0DA2
reached_column         equ 0x0DA4
best_column            equ 0x0DA8
best_row               equ 0x0DAA
run_shift              equ 0x0DAD
run_column             equ 0x0DAF
cup_letter             equ 0x0DB2
list_top               equ 0x0DB4
list_line              equ 0x0DB6
difficulty             equ 0x0DB7
base_height            equ 0x0E46
extra_height           equ 0x0E54
foot_table             equ 0x0E60
foot_row               equ 0x0E7C
peak_base              equ 0x0E80
fitness_base           equ 0x0E82
fitness_cap            equ 0x0E84
stars                  equ 0x0E86
marking_name           equ 0x0E90
keeper_option_1        equ 0x0EA6
keeper_option_2        equ 0x0EC6
position_letter        equ 0x0EE6
mark_order             equ 0x0EF4
foot_name              equ 0x0F2C
own_tactic_line        equ 0x0F38
sort_from              equ 0x0F3A
sort_to                equ 0x0F3C
table_kinds            equ 0x0F3E
stage_name             equ 0x0F5E
stage_name_row         equ 0x0F74
draw_slots             equ 0x0F76
round_pairs            equ 0x0F86
friendly_group         equ 0x108E
single_round           equ 0x10BE
finals_slots           equ 0x10CA
finals_order           equ 0x10DA
order_start            equ 0x10FA
final_places           equ 0x10FE
player_age             equ 0x118A
pool_age               equ 0x118C
first_stage            equ 0x118E
finals_groups          equ 0x1102
group_rounds           equ 0x1104
friendly_rounds        equ 0x1106
score_colour           equ 0x1108
kind_colour            equ 0x110A
reborn_age             equ 0x110C
retirement_age         equ 0x110E
table_continents       equ 0x1110
table_groups           equ 0x1112
view_column            equ 0x1114
view_width             equ 0x1117
continent_column       equ 0x111A
continent_row          equ 0x111E
continent_width        equ 0x1122
playoff_row            equ 0x1126
playoff_score_row      equ 0x112E
playoff_winner_row     equ 0x1132
finals_group_count     equ 0x1136
finals_row             equ 0x1138
finals_column          equ 0x1142
finals_score_row       equ 0x1144
finals_score_column    equ 0x1148
knockout_row           equ 0x114A
knockout_column        equ 0x115A
knockout_score_row     equ 0x116A
knockout_score_column  equ 0x117A
tactics_locked         equ 0x0C20
; Fields of the 191-byte country record
COUNTRY_SIZE           equ 0xBF
COUNTRY_GROUP_RANK     equ 0x2A   ; 1..32 inside its group of 32
COUNTRY_WORLD_RANK     equ 0x2B   ; 1..128
COUNTRY_GROUP          equ 0x2C   ; 1..4

; Global data of the run-time library, as the compiler's linker lays it out
library_constants      equ 0x7B2C   ; System's typed constants, from OVRCODELIST
library_variables      equ 0xAAA6   ; the variables of Dos, Crt and System, from DOSERROR
