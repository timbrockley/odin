//--------------------------------------------------------------------------------
// sudo apt install libx11-dev
//--------------------------------------------------------------------------------
package main

import rl "vendor:raylib"

main :: proc() {
	rl.InitWindow(800, 600, "My First Window")
	defer rl.CloseWindow()

	for !rl.WindowShouldClose() {
		rl.BeginDrawing()
		rl.ClearBackground(rl.RAYWHITE)

		rl.DrawText("Hello from Odin!", 250, 280, 24, rl.BLACK)

		rl.EndDrawing()
	}
}
//--------------------------------------------------------------------------------
