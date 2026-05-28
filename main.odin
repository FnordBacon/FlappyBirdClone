package main

import "core:fmt"
import rl "vendor:raylib"
import "core:math/rand"

main :: proc() {
    
    // Constants
    WINDOW_WIDTH :: 800
    WINDOW_HEIGHT :: 600
    SPAWN_RATE :: 2

    // Create a window
    rl.InitWindow(WINDOW_WIDTH, WINDOW_HEIGHT, "Flappy Bird Clone in Odin")
    rl.SetTargetFPS(60)
    defer rl.CloseWindow()

    // Game Variables
    spawn_timer: f32 = 0

    player: Player = player_init(f32(WINDOW_WIDTH / 2), f32(WINDOW_HEIGHT / 2), 10, 15)
    pipe_gap_pool: [10]PipeGap

    // Game Loop
    for !rl.WindowShouldClose() 
    {
        delta_time := rl.GetFrameTime()
        spawn_timer += delta_time

        if spawn_timer > SPAWN_RATE {
            pipe_pool_activate_pipe(&pipe_gap_pool, WINDOW_WIDTH)
            spawn_timer = 0
        }

        // Update logic
        player_update(&player, delta_time)
        pipe_pool_update(&pipe_gap_pool, delta_time)

        // Draw logic
        rl.BeginDrawing()
        rl.ClearBackground(rl.Color{0,0,0,255})

        player_draw(&player)
        pipe_pool_draw(&pipe_gap_pool, WINDOW_HEIGHT)

        rl.EndDrawing()
    }
}

/// Player Elements
Player :: struct {
    IsAlive: bool,

    position_x: f32,
    position_y: f32,

    velocity_x: f32,
    velocity_y: f32,

    width: f32,
    height: f32,

    speed: f32,
}

player_init :: proc(pos_x, pos_y, w, h: f32) -> Player {
    return Player{
        IsAlive = true,

        position_x = pos_x,
        position_y = pos_y,

        velocity_x = 0,
        velocity_y = 0,

        width = w,
        height = h,

        speed = -400,
    }
}

player_update :: proc(player: ^Player, delta_time: f32) {
    player.velocity_y += 1000 * delta_time // Gravity

    if rl.IsKeyPressed(.SPACE) {
        player.velocity_y = player.speed
    }

    player.position_y += player.velocity_y * delta_time
}

player_draw :: proc(player: ^Player)
{
    rl.DrawEllipse(i32(player.position_x), i32(player.position_y), player.height, player.width, rl.Color{0, 127, 255, 255})
}


/// Pipe Elements
PipeGap :: struct {
    IsActive: bool,

    // the position of the gap between the pipes
    position_x: f32,
    position_y: f32,

    // the size of the gap in the pipes
    width: f32,
    height: f32,
}

pipe_gap_update :: proc(pipe_gap: ^PipeGap, delta_time: f32) {
    pipe_gap.position_x += -230 * delta_time

    // disable the pipe_gap when its past the edge of the screen
    if pipe_gap.position_x + pipe_gap.width < -100 {
        pipe_gap.IsActive = false
    }
}

pipe_gap_draw :: proc(pipe_gap: ^PipeGap, window_max_y: i32)
{
    top: i32 = 0
    bottom := window_max_y
    right := i32(pipe_gap.position_x + pipe_gap.width)
    
    gap_top := i32(pipe_gap.position_y)
    gap_bottom := i32(pipe_gap.position_y + pipe_gap.height)

    // upper pipe
    rl.DrawRectangle(right, top, i32(pipe_gap.width), gap_top, rl.Color{0, 255, 0, 255})

    // lower pipe
    rl.DrawRectangle(right, gap_bottom, i32(pipe_gap.width), bottom, rl.Color{0, 255, 0, 255})
}

pipe_gap_reset :: proc(pipe_gap: ^PipeGap, window_max_x: i32) {
    pipe_gap.IsActive = true
    pipe_gap.position_x = f32(window_max_x) + 100
    pipe_gap.position_y = rand.float32() * (300 - 100) + 100
    pipe_gap.width = 80
    pipe_gap.height = rand.float32() * (300 - 100) + 100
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