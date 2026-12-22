const std = @import("std");
const testing = std.testing;

/// A round robin load balancer over a sorted list of items.
///
/// Items are kept sorted so that the rotation order is stable no matter what order items are added in. `next`
/// hands out each item in turn and wraps around at the end of the list.
///
/// `T` must be an integer, a float or a non-slice pointer. Pointers are compared by address. Structs, arrays and
/// slices are not supported.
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
            // if the list is empty or the item to be added is greater than the final value, just append.
            if (self.list.items.len == 0 or !lessThan(item, self.list.items[self.list.items.len - 1])) {
                try self.list.append(allocator, item);
                return;
            }

            // insert the item in the correct cell
            const index = std.sort.lowerBound(T, self.list.items, item, order);
            try self.list.insert(allocator, index, item);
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

        /// Return the next item in the rotation, or null when the list is empty
        pub fn next(self: *Self) ?T {
            if (self.list.items.len == 0) return null;

            self.current_index = @min(self.list.items.len - 1, self.current_index);
            const item = self.list.items[self.current_index];

            self.current_index = (self.current_index + 1) % self.list.items.len;

            return item;
        }

        /// Return the order of the underlying items
        fn order(left: T, right: T) std.math.Order {
            return switch (@typeInfo(T)) {
                .pointer => std.math.order(@intFromPtr(left), @intFromPtr(right)),
                else => std.math.order(left, right),
            };
        }

        /// Return true if the left is less than the right
        fn lessThan(left: T, right: T) bool {
            return order(left, right) == .lt;
        }
    };
}

test "keeps items sorted and rotates" {
    const allocator = testing.allocator;

    var rr = RoundRobin(u32).init();
    defer rr.deinit(allocator);

    const values = [_]u32{ 30, 10, 20, 10 };
    for (values) |v| try rr.addItem(allocator, v);

    const expected = [_]u32{ 10, 10, 20, 30 };
    try testing.expectEqualSlices(u32, &expected, rr.list.items);

    // fully cycle through the values
    for (expected) |v| try testing.expectEqual(v, rr.next());

    // wrap around and do it again
    for (expected) |v| try testing.expectEqual(v, rr.next());
}

test "addItem appends in order and inserts out of order" {
    const allocator = testing.allocator;

    var rr = RoundRobin(u32).init();
    defer rr.deinit(allocator);

    const ordered_values = [_]u32{ 1, 2, 3 };

    for (ordered_values) |v| try rr.addItem(allocator, v);
    try testing.expectEqualSlices(u32, &ordered_values, rr.list.items);

    const unordered_values = [_]u32{ 0, 5, 2 };
    for (unordered_values) |v| try rr.addItem(allocator, v);

    const expected_values = [_]u32{ 0, 1, 2, 2, 3, 5 };
    try testing.expectEqualSlices(u32, &expected_values, rr.list.items);
}

test "removeItem keeps sorted order" {
    const allocator = testing.allocator;

    var rr = RoundRobin(u32).init();
    defer rr.deinit(allocator);

    try rr.addItem(allocator, 3);
    try rr.addItem(allocator, 1);
    try rr.addItem(allocator, 2);

    try testing.expect(rr.removeItem(2));
    try testing.expect(!rr.removeItem(2));
    try testing.expectEqualSlices(u32, &.{ 1, 3 }, rr.list.items);
}

test "supports pointer items" {
    const allocator = testing.allocator;

    var a: u8 = 1;
    var b: u8 = 2;
    var rr = RoundRobin(*u8).init();
    defer rr.deinit(allocator);

    try rr.addItem(allocator, &b);
    try rr.addItem(allocator, &a);

    try testing.expect(@intFromPtr(rr.list.items[0]) < @intFromPtr(rr.list.items[1]));
    try testing.expectEqual(rr.list.items[0], rr.next().?);
    try testing.expectEqual(rr.list.items[1], rr.next().?);
}

test "next returns null when empty" {
    const allocator = testing.allocator;

    var rr = RoundRobin(u32).init();
    defer rr.deinit(allocator);

    try testing.expectEqual(null, rr.next());
}
