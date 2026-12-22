const std = @import("std");
const Io = std.Io;

const Grid = @import("game_of_life").Grid;

const width = 40;
const height = 20;
const generations = 200;
const frame_ms = 100;

const clear_screen = "\x1b[2J";
const cursor_home = "\x1b[H";
const hide_cursor = "\x1b[?25l";
const show_cursor = "\x1b[?25h";

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;
    const io = init.io;

    var stdout_buffer: [8192]u8 = undefined;
    var stdout_file_writer: Io.File.Writer = .init(.stdout(), io, &stdout_buffer);
    const stdout = &stdout_file_writer.interface;

    var current: Grid = try .init(gpa, width, height);
    defer current.deinit(gpa);
    var next: Grid = try .init(gpa, width, height);
    defer next.deinit(gpa);

    seedGlider(&current);

    try stdout.writeAll(clear_screen ++ hide_cursor);
    defer {
        stdout.writeAll(show_cursor) catch {};
        stdout.flush() catch {};
    }

    for (0..generations) |_| {
        try stdout.writeAll(cursor_home);
        try draw(&current, stdout);
        try stdout.flush();

        current.step(&next);
        std.mem.swap(Grid, &current, &next);

        try io.sleep(.fromMilliseconds(frame_ms), .awake);
    }
}

fn seedGlider(grid: *Grid) void {
    const cells = [_][2]usize{ .{ 1, 0 }, .{ 2, 1 }, .{ 0, 2 }, .{ 1, 2 }, .{ 2, 2 } };
    for (cells) |cell| grid.set(cell[0], cell[1], true);
}

/// Each cell is two characters wide so it looks roughly square.
fn draw(grid: *Grid, writer: *Io.Writer) Io.Writer.Error!void {
    for (0..grid.height) |y| {
        for (0..grid.width) |x| {
            try writer.writeAll(if (grid.get(x, y)) "██" else "  ");
        }
        try writer.writeByte('\n');
    }
}
