const std = @import("std");
const c = @import("sdl.zig");
const Grid = @import("game_of_life").Grid;

const cell_size = 8;
const frame_ms = 200;

/// Let the user draw on the grid, then run the simulation once space is pressed.
/// `next` is scratch space for the following generation.
pub fn draw_ui(current: *Grid, next: *Grid) !void {
    const columns: c_int = @intCast(current.width);
    const rows: c_int = @intCast(current.height);
    // One extra pixel for the closing grid line.
    const window_width = columns * cell_size + 1;
    const window_height = rows * cell_size + 1;

    if (c.SDL_Init(c.SDL_INIT_VIDEO) != 0)
        return error.InitFailed;

    defer c.SDL_Quit();

    const window = c.SDL_CreateWindow(
        "SDL Grid",
        c.SDL_WINDOWPOS_CENTERED,
        c.SDL_WINDOWPOS_CENTERED,
        window_width,
        window_height,
        c.SDL_WINDOW_SHOWN,
    ) orelse return error.WindowFailed;

    defer c.SDL_DestroyWindow(window);

    const renderer = c.SDL_CreateRenderer(
        window,
        -1,
        c.SDL_RENDERER_ACCELERATED |
            c.SDL_RENDERER_PRESENTVSYNC,
    ) orelse return error.RendererFailed;

    defer c.SDL_DestroyRenderer(renderer);

    var running = true;
    var event: c.SDL_Event = undefined;
    var last_step = c.SDL_GetTicks64();
    var simulating = false;
    // While drawing, the state being painted: true to add cells, false to erase.
    var brush: ?bool = null;

    while (running) {
        while (c.SDL_PollEvent(&event) != 0) {
            switch (event.type) {
                c.SDL_QUIT => running = false,
                c.SDL_KEYDOWN => if (event.key.keysym.sym == c.SDLK_SPACE and event.key.repeat == 0) {
                    simulating = !simulating;
                    brush = null;
                    last_step = c.SDL_GetTicks64();
                },
                c.SDL_MOUSEBUTTONDOWN => if (!simulating and event.button.button == c.SDL_BUTTON_LEFT) {
                    if (cellAt(current, event.button.x, event.button.y)) |cell| {
                        const alive = !current.get(cell[0], cell[1]);
                        current.set(cell[0], cell[1], alive);
                        brush = alive;
                    }
                },
                c.SDL_MOUSEBUTTONUP => if (event.button.button == c.SDL_BUTTON_LEFT) {
                    brush = null;
                },
                c.SDL_MOUSEMOTION => if (brush) |alive| {
                    const motion = event.motion;
                    paintLine(current, motion.x - motion.xrel, motion.y - motion.yrel, motion.x, motion.y, alive);
                },
                else => {},
            }
        }

        // Advance on a timer so the speed doesn't depend on the refresh rate.
        const now = c.SDL_GetTicks64();
        if (simulating and now - last_step >= frame_ms) {
            current.step(next);
            std.mem.swap(Grid, current, next);
            last_step = now;
        }

        // Clear the background.
        _ = c.SDL_SetRenderDrawColor(renderer, 20, 20, 20, 255);
        _ = c.SDL_RenderClear(renderer);

        // Set the grid color.
        _ = c.SDL_SetRenderDrawColor(renderer, 100, 100, 100, 255);

        // Vertical lines.
        var column: c_int = 0;
        while (column <= columns) : (column += 1) {
            const x = column * cell_size;
            _ = c.SDL_RenderDrawLine(renderer, x, 0, x, window_height - 1);
        }

        // Horizontal lines.
        var row: c_int = 0;
        while (row <= rows) : (row += 1) {
            const y = row * cell_size;
            _ = c.SDL_RenderDrawLine(renderer, 0, y, window_width - 1, y);
        }

        // Fill the living cells, leaving the grid lines visible.
        _ = c.SDL_SetRenderDrawColor(renderer, 240, 240, 240, 255);
        for (0..current.height) |y| {
            for (0..current.width) |x| {
                if (!current.get(x, y)) continue;
                const rect: c.SDL_Rect = .{
                    .x = @as(c_int, @intCast(x)) * cell_size + 1,
                    .y = @as(c_int, @intCast(y)) * cell_size + 1,
                    .w = cell_size - 1,
                    .h = cell_size - 1,
                };
                _ = c.SDL_RenderFillRect(renderer, &rect);
            }
        }

        c.SDL_RenderPresent(renderer);
    }
}

fn cellAt(grid: *const Grid, x: c_int, y: c_int) ?[2]usize {
    if (x < 0 or y < 0) return null;
    const column: usize = @intCast(@divTrunc(x, cell_size));
    const row: usize = @intCast(@divTrunc(y, cell_size));
    if (column >= grid.width or row >= grid.height) return null;
    return .{ column, row };
}

/// Paint every cell between two points, so fast drags don't leave gaps.
fn paintLine(grid: *Grid, x0: c_int, y0: c_int, x1: c_int, y1: c_int, alive: bool) void {
    const dx = x1 - x0;
    const dy = y1 - y0;
    const steps: c_int = @intCast(@max(@abs(dx), @abs(dy), 1));
    var i: c_int = 0;
    while (i <= steps) : (i += 1) {
        const x = x0 + @divTrunc(dx * i, steps);
        const y = y0 + @divTrunc(dy * i, steps);
        if (cellAt(grid, x, y)) |cell| grid.set(cell[0], cell[1], alive);
    }
}
