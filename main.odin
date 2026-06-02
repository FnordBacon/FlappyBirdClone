package main

import "core:flags/example"
import "core:fmt"
import rl "vendor:raylib"
import "core:math/rand"

main :: proc() {
    
    // Constants
    WINDOW_WIDTH :: 800
    WINDOW_HEIGHT :: 600
    SPAWN_RATE_MIN :: 0.5
    SPAWN_RATE_MAX :: 2

    // Create a window
    rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "Flappy Bird Clone in Odin")
    rl.SetTargetFPS(60)
    defer rl.CloseWindow()

    // Game Variables
    game_state: Game_State = Game_State.StartScreen

    score: i32 = 0

    spawn_timer: f32 = 0
    next_spawn_time: f32 = 0
    reveal_timer: f32 = 0

    player: Player = player_init(f32(WINDOW_WIDTH / 2), f32(WINDOW_HEIGHT / 2), 10, 15)
    pipe_gap_pool: [10]PipeGap
    window_bounds := Rect{
        x = 0,
        y = 0,
        width = WINDOW_WIDTH,
        height = WINDOW_HEIGHT,
    }

    StartScreen_Label := "Press Space to Start"
    GameOver_Label := "Game Over"
    StartScreen_text_width := rl.MeasureText(fmt.ctprint(StartScreen_Label), 40)
    GameOver_text_width := rl.MeasureText(fmt.ctprint(GameOver_Label), 40)

    // Game Loop
    for !rl.WindowShouldClose()
    {
        // Update logic
        delta_time := rl.GetFrameTime()

        switch game_state {
            case Game_State.StartScreen: {
                if rl.IsKeyReleased(.SPACE) {
                    game_state = Game_State.InPlay
                }
            }
            
            case Game_State.InPlay: {
                spawn_timer += delta_time

                if spawn_timer > next_spawn_time {
                    pipe_pool_activate_pipe(&pipe_gap_pool, WINDOW_WIDTH)
                    spawn_timer = 0
                    next_spawn_time = rand.float32() * (SPAWN_RATE_MAX - SPAWN_RATE_MIN) + SPAWN_RATE_MIN
                }
                
                for &pipe in &pipe_gap_pool {
                    if (pipe.IsActive) {
                        // check if the game should end
                        if did_hit_pipe(&player, &pipe) || did_leave_window(&player, window_bounds) {
                            player.IsAlive = false
                            game_state = Game_State.GameOver
                        }
                        else
                        { // check if a point should be awarded
                            if !pipe.Scored && pipe.x + pipe.width < player.x {
                                pipe.Scored = true
                                score += 1
                            }
                        }
                    }
                }

                player_update(&player, delta_time)
                pipe_pool_update(&pipe_gap_pool, delta_time)
            }

            case Game_State.GameOver: {
                reveal_timer += delta_time
                player_update(&player, delta_time)
                if rl.IsKeyReleased(.R) {
                    score = 0
                    reveal_timer = 0
                    reset_game_state(&player, window_bounds, &pipe_gap_pool)
                    game_state = Game_State.InPlay
                }
            }
        }

        // Draw logic
        rl.BeginDrawing()
        rl.ClearBackground(rl.Color{0,0,0,255})

        switch game_state {
            case Game_State.StartScreen: {
                rl.DrawRectangle(10,10,WINDOW_WIDTH-20,WINDOW_HEIGHT-20, rl.Color{30, 30, 30, 255})
                rl.DrawText(fmt.ctprint(StartScreen_Label), (WINDOW_WIDTH - StartScreen_text_width)/2, WINDOW_HEIGHT/2, 40, rl.Color{0, 255, 0, 225})
            }

            case Game_State.InPlay: {
                player_draw(&player)
                pipe_pool_draw(&pipe_gap_pool, WINDOW_HEIGHT)

                rl.DrawText(fmt.ctprint("Score: ", score), 10, 10, 20, rl.Color{255, 255, 255, 255})
            }

            case Game_State.GameOver: {
                player_draw(&player)
                pipe_pool_draw(&pipe_gap_pool, WINDOW_HEIGHT)

                label := "Your Final Score: "
                text_width := rl.MeasureText(fmt.ctprint(label, score), 30)

                rl.DrawText(fmt.ctprint(label, score), (WINDOW_WIDTH - text_width)/2, (WINDOW_HEIGHT-30)/2, 30, rl.Color{60, 30, 30, 225})

                rl.DrawText(fmt.ctprint(GameOver_Label), (WINDOW_WIDTH - GameOver_text_width)/2, (WINDOW_HEIGHT + 40)/2, 40, rl.Color{255, 0, 0, 225})

                if reveal_timer > 1.5 {
                    label := "Press R to Start Over"
                    text_width := rl.MeasureText(fmt.ctprint(label), 20)
                    rl.DrawText(fmt.ctprint(label), (WINDOW_WIDTH - text_width)/2, WINDOW_HEIGHT/2+20+40, 20, rl.Color{60, 30, 30, 225})
                }
            }
        }

        rl.EndDrawing()
    }
}

/// Game State
Game_State :: enum {
    StartScreen,
    InPlay,
    GameOver,
}

reset_game_state :: proc(player: ^Player, window_bounds: Rect, pool: ^[$N]PipeGap) {
    // reset player
    player.IsAlive = true
    player.x = f32(window_bounds.width / 2)
    player.y = f32(window_bounds.height / 2)
    player.velocity_x = 0
    player.velocity_y = 0

    // reset pipes
    for &pipe_gap in pool^ {
        pipe_gap.IsActive = false
    }
}

/// Player Elements
Player :: struct {
    IsAlive: bool,

    using bounding_box : Rect,

    velocity_x: f32,
    velocity_y: f32,

    speed: f32,
}

player_init :: proc(pos_x, pos_y, w, h: f32) -> Player {
    return Player{
        IsAlive = true,

        x = pos_x,
        y = pos_y,

        velocity_x = 0,
        velocity_y = 0,

        width = w,
        height = h,

        speed = -400,
    }
}

player_update :: proc(player: ^Player, delta_time: f32) {
    player.velocity_y += 1000 * delta_time // Gravity

    if rl.IsKeyPressed(.SPACE) && player.IsAlive {
        player.velocity_y = player.speed
    }

    player.y += player.velocity_y * delta_time
}

player_draw :: proc(player: ^Player)
{
    if player.IsAlive {
        rl.DrawEllipse(i32(player.x + player.width / 2), i32(player.y + player.height / 2), player.height, player.width, rl.Color{0, 127, 255, 255})
    } else {
        rl.DrawEllipse(i32(player.x + player.height / 2), i32(player.y + player.width / 2), player.width, player.height, rl.Color{0, 127, 255, 255})
    }
}


/// Pipe Elements
PipeGap :: struct {
    IsActive: bool,
    Scored: bool,
    using gap_bounding_box: Rect,
}

pipe_gap_update :: proc(pipe_gap: ^PipeGap, delta_time: f32) {
    pipe_gap.x += -230 * delta_time

    // disable the pipe_gap when its past the edge of the screen
    if pipe_gap.x + pipe_gap.width < -100 {
        pipe_gap.IsActive = false
    }
}

pipe_gap_draw :: proc(pipe_gap: ^PipeGap, window_max_y: i32)
{
    top: i32 = 0
    bottom := window_max_y
    right := i32(pipe_gap.x)
    
    gap_top := i32(pipe_gap.y)
    gap_bottom := i32(pipe_gap.y + pipe_gap.height)

    // upper pipe
    rl.DrawRectangle(right, top, i32(pipe_gap.width), gap_top, rl.Color{0, 255, 0, 255})

    // lower pipe
    rl.DrawRectangle(right, gap_bottom, i32(pipe_gap.width), bottom, rl.Color{0, 255, 0, 255})
}

pipe_gap_reset :: proc(pipe_gap: ^PipeGap, window_max_x: i32) {
    max: f32 = 300
    min: f32 = 150

    pipe_gap.IsActive = true
    pipe_gap.Scored = false
    pipe_gap.x = f32(window_max_x) + 0
    pipe_gap.y = rand.float32() * (max - min) + min
    pipe_gap.width = 80
    pipe_gap.height = rand.float32() * (max - min) + min
}

/// Pool Methods

pipe_pool_update :: proc(pool: ^[$N]PipeGap, delta_time: f32) {
    for &pipe_gap in pool^ {
        if pipe_gap.IsActive {
            pipe_gap_update(&pipe_gap, delta_time)
        }
    }
}

pipe_pool_draw :: proc(pool: ^[$N]PipeGap, window_max_y: i32) {
    for &pipe_gap in pool^ {
        if pipe_gap.IsActive {
            pipe_gap_draw(&pipe_gap, window_max_y)
        }
    }
}

pipe_pool_activate_pipe :: proc(pool: ^[$N]PipeGap, window_max_x: i32) {
    for &pipe_gap in pool^ {
        if !pipe_gap.IsActive {
            pipe_gap_reset(&pipe_gap, window_max_x)
            break
        }
    }
}

// Collision Methods
did_hit_pipe :: proc(player : ^Player, pipe_gap : ^PipeGap) -> bool {
    gap_top := pipe_gap.y
    gap_bottom := gap_top + pipe_gap.height
    pipe_left := pipe_gap.x
    pipe_right := pipe_left + pipe_gap.width

    top := player.y
    bottom := player.y + player.height
    left := player.x
    right := player.x + player.width

    // your inside the top pipe
    if (right > pipe_left && left < pipe_right) && top < gap_top {
        return true
    }

    // your inside the bottom pipe
    if (right > pipe_left && left < pipe_right) && bottom > gap_bottom {
        return true
    }

    return false
}

did_leave_window :: proc(player : ^Player, window_bounding_box : Rect) -> bool {
    return !is_collision(player.bounding_box, window_bounding_box)
}

Rect :: struct {
    width: f32,
    height: f32,
    x: f32,
    y: f32,
}

is_collision :: proc(rectA, rectB : Rect) -> bool {
    leftA := rectA.x
    rightA := rectA.x + rectA.width
    topA := rectA.y
    bottomA := rectA.y + rectA.height

    leftB := rectB.x
    rightB := rectB.x + rectB.width
    topB := rectB.y
    bottomB := rectB.y + rectB.height

    is_x_overlap := !(leftA > rightB || rightA < leftB)
    is_y_overlap := !(topA > bottomB || bottomA < topB)

    return is_x_overlap && is_y_overlap
}