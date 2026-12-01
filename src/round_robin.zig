const std = @import("std");

/// A round robin load balancer over a sorted list of items.
///
/// Items are kept sorted so that the rotation order is stable no matter what
/// order items are added in. `next` hands out each item in turn and wraps
/// around at the end of the list.
///
/// `T` must be an integer, a float or a non-slice pointer. Pointers are
/// compared by address. Structs, arrays and slices are not supported.
pub fn RoundRobin(comptime T: type) type {
    switch (@typeInfo(T)) {
        .int, .float => {},
        .pointer => |pointer_info| if (pointer_info.size == .slice) {
            @compileError("RoundRobin does not support slices: " ++ @typeName(T));
        },
        else => @compileError("RoundRobin only supports integers, floats and pointers: " ++ @typeName(T)),
    }

    return struct {
        const Self = @This();

        current_index: usize,
        list: std.ArrayList(T),

        pub fn init() Self {
            return Self{
                .current_index = 0,
                .list = .empty,
            };
        }

        pub fn deinit(self: *Self, allocator: std.mem.Allocator) void {
            self.list.deinit(allocator);
        }

        /// Add an item and keep the list sorted.
        pub fn addItem(self: *Self, allocator: std.mem.Allocator, item: T) !void {
            try self.list.append(allocator, item);
            errdefer _ = self.list.pop();

            const lessThan = struct {
                fn lessThan(_: void, left: T, right: T) bool {
                    return switch (@typeInfo(T)) {
                        .pointer => @intFromPtr(left) < @intFromPtr(right),
                        else => left < right,
                    };
                }
            }.lessThan;

            std.mem.sort(T, self.list.items, {}, lessThan);
        }

        /// Remove the first matching item. Returns true if an item was removed.
        pub fn removeItem(self: *Self, item: T) bool {
            for (self.list.items, 0..) |existing_item, index| {
                if (existing_item == item) {
                    // An ordered remove keeps the list sorted, so there is no need to sort again.
                    _ = self.list.orderedRemove(index);
                    return true;
                }
            }

            return false;
        }

        /// Return the next item in the rotation, or null when the list is empty.
        pub fn next(self: *Self) ?T {
            if (self.list.items.len == 0) return null;

            self.current_index = @min(self.list.items.len - 1, self.current_index);
            const item = self.list.items[self.current_index];

            self.current_index = (self.current_index + 1) % self.list.items.len;

            return item;
        }
    };
}
