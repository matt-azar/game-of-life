//! Grid struct
const std = @import("std");
const Grid = @This();

width: usize,
height: usize,
cells: []bool,

pub fn init(allocator: std.mem.Allocator, width: usize, height: usize) !Grid {
    std.debug.assert(width > 2 and height > 2);
    const cells: []bool = try allocator.alloc(bool, width * height);
    @memset(cells, false);
    return Grid{
        .width = width,
        .height = height,
        .cells = cells,
    };
}

pub fn deinit(self: *Grid, allocator: std.mem.Allocator) void {
    allocator.free(self.cells);
    self.cells = &.{};
}

fn index(self: *Grid, x: usize, y: usize) usize {
    std.debug.assert(x < self.width and y < self.height);
    return y * self.width + x;
}

/// Check if the cell at (x, y) is alive
pub fn get(self: *Grid, x: usize, y: usize) bool {
    return self.cells[self.index(x, y)];
}

/// Set the cell at (x, y) to alive or dead
pub fn set(self: *Grid, x: usize, y: usize, alive: bool) void {
    self.cells[self.index(x, y)] = alive;
}

/// Count the adjacent living cells
pub fn countNeighbors(self: *Grid, x: usize, y: usize) usize {
    var count: usize = 0;
    for ([_]usize{ self.height - 1, 0, 1 }) |dy| {
        for ([_]usize{ self.width - 1, 0, 1 }) |dx| {
            if (dx == 0 and dy == 0)
                continue;
            if (self.get((x + dx) % self.width, (y + dy) % self.height))
                count += 1;
        }
    }
    return count;
}

pub fn step(self: *Grid, next: *Grid) void {
    std.debug.assert(self.width == next.width and self.height == next.height);
    for (0..self.width) |x| {
        for (0..self.height) |y| {
            const n: usize = self.countNeighbors(x, y);
            next.set(x, y, n == 3 or self.get(x, y) and n == 2);
        }
    }
}
