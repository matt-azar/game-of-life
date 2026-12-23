const std = @import("std");

const Grid = @import("game_of_life").Grid;
const ui = @import("ui.zig");

const width = 100;
const height = 100;

pub fn main(init: std.process.Init) !void {
    const gpa = init.gpa;

    var current: Grid = try .init(gpa, width, height);
    defer current.deinit(gpa);
    var next: Grid = try .init(gpa, width, height);
    defer next.deinit(gpa);

    try ui.draw_ui(&current, &next);
}
