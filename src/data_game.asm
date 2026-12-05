hero_x              dw HERO_START_X
hero_x_frac         db 0
hero_y              dw HERO_START_Y*256
hero_prev_feet_y    dw (HERO_START_Y+SMALL_HEIGHT)*256

hero_vx             dw 0
hero_vy             dw 0

hero_facing         db FACING_RIGHT
hero_pose           db POSE_STAND
on_ground           db 1
form                db FORM_SMALL
hp                  db HP_SMALL
invuln_timer        dw 0
stomp_chain         db 0

hero_box_left       dw 0
hero_box_right      dw 0
hero_box_top        dw 0
hero_box_bottom     dw 0

head_hit            db 0
head_hit_x          dw 0
head_hit_y          dw 0

score_lo            dw 0
score_hi            dw 0
coins               db 0
lives               db START_LIVES

enemy_table         times MAX_ENEMIES*ENEMY_RECORD_SIZE db 0

enemy_start_table:
        dw ENEMY_GOOMBA, 160
        dw ENEMY_GOOMBA, 288
        dw ENEMY_GOOMBA, 384
        dw ENEMY_KOOPA,  672
        dw ENEMY_KOOPA,  752
        dw ENEMY_GOOMBA, 784

stomp_points:
        dw 100, 200, 400, 500, 800, 1000, 2000, 4000, 5000, 8000

mushroom_table      times MAX_MUSHROOMS*ENEMY_RECORD_SIZE db 0

coin_pop_timer      db 0
coin_pop_x          dw 0
coin_pop_y          dw 0

hud_text_score      db 'SCORE', 0
hud_text_coins      db 'COINS', 0
hud_text_world      db 'WORLD', 0
hud_text_time       db 'TIME', 0
hud_text_lives      db 'LIVES', 0
hud_text_health     db 'HEALTH', 0
hud_text_world_no   db '1-1', 0
hud_text_x          db 'x', 0

lc_score_lo         dw 0
lc_score_hi         dw 0
lc_bonus            dw 0
flag_touch_row      db 0

txt_title           db 'SUPER MARIO', 0
txt_engine          db 'E N G I N E', 0
txt_start_on        db '> START GAME', 0
txt_start_off       db '  START GAME', 0
txt_exit_on         db '> EXIT', 0
txt_exit_off        db '  EXIT', 0
txt_team            db 'Yahya Masood | Sami Ahsan', 0
txt_paused          db 'PAUSED', 0
txt_press_p         db 'Press P to resume', 0
txt_world_11        db 'WORLD 1-1', 0
txt_x               db 'x', 0
txt_lives_left      db 'LIVES LEFT', 0
txt_game_over       db 'GAME OVER', 0
txt_final_score     db 'Final Score:', 0
txt_coins           db 'Coins:', 0
txt_time            db 'Time:', 0
txt_enter_title     db 'Press ENTER for the title', 0
txt_level_complete  db 'LEVEL COMPLETE!', 0
txt_score           db 'SCORE', 0
txt_coins_label     db 'COINS', 0
txt_time_left       db 'TIME LEFT', 0
txt_x50             db 'x50=', 0
txt_time_bonus      db 'TIME BONUS', 0
txt_plus            db '+', 0
txt_final_label     db 'FINAL SCORE', 0
txt_enter_continue  db 'Press ENTER to continue', 0

space_was_down      db 0
win_phase           db 0
hero_hidden         db 0

decor_table:
        dw sprite_cloud_left, 40, 40
        dw sprite_cloud_mid, 56, 40
        dw sprite_cloud_right, 72, 40
        dw sprite_cloud_left, 150, 56
        dw sprite_cloud_mid, 166, 56
        dw sprite_cloud_right, 182, 56
        dw sprite_cloud_left, 264, 32
        dw sprite_cloud_mid, 280, 32
        dw sprite_cloud_right, 296, 32
        dw sprite_cloud_left, 380, 48
        dw sprite_cloud_mid, 396, 48
        dw sprite_cloud_right, 412, 48
        dw sprite_cloud_left, 500, 36
        dw sprite_cloud_mid, 516, 36
        dw sprite_cloud_right, 532, 36
        dw sprite_cloud_left, 610, 56
        dw sprite_cloud_mid, 626, 56
        dw sprite_cloud_right, 642, 56
        dw sprite_cloud_left, 720, 40
        dw sprite_cloud_mid, 736, 40
        dw sprite_cloud_right, 752, 40
        dw sprite_cloud_left, 830, 52
        dw sprite_cloud_mid, 846, 52
        dw sprite_cloud_right, 862, 52
        dw sprite_bush_left, 16, 144
        dw sprite_bush_mid, 32, 144
        dw sprite_bush_right, 48, 144
        dw sprite_bush_left, 160, 144
        dw sprite_bush_mid, 176, 144
        dw sprite_bush_right, 192, 144
        dw sprite_bush_left, 240, 144
        dw sprite_bush_mid, 256, 144
        dw sprite_bush_right, 272, 144
        dw sprite_bush_left, 464, 144
        dw sprite_bush_mid, 480, 144
        dw sprite_bush_right, 496, 144
        dw sprite_bush_left, 544, 144
        dw sprite_bush_mid, 560, 144
        dw sprite_bush_right, 576, 144
        dw sprite_bush_left, 656, 144
        dw sprite_bush_mid, 672, 144
        dw sprite_bush_right, 688, 144
        dw sprite_bush_left, 752, 144
        dw sprite_bush_mid, 768, 144
        dw sprite_bush_right, 784, 144
        dw 0

hud_dirty           db 1
hud_old_score_lo    dw 0
hud_old_score_hi    dw 0
hud_old_time        dw 0
hud_old_coins       db 0
hud_old_lives       db 0
hud_old_hp          db 0