const std = @import("std");
const stdx = @import("stdx");
const zbench = @import("zbench");

const assert = std.debug.assert;
const constants = @import("./constants.zig");
const testing = std.testing;

const LoadBalancer = stdx.LoadBalancer;

const BenchmarkLoadBalancerRoundRobinNext = struct {
    const Self = @This();

    list: *std.ArrayList(usize),
    load_balancer: *LoadBalancer(usize),

    fn new(list: *std.ArrayList(usize), load_balancer: *LoadBalancer(usize)) Self {
        return .{
            .list = list,
            .load_balancer = load_balancer,
        };
    }

    pub fn run(self: *Self, _: std.mem.Allocator) void {
        // call next once for every data point in the list
        for (self.list.items) |_| {
            const item = self.load_balancer.round_robin.next();
            assert(item != null);
        }
    }
};

const BenchmarkLoadBalancerRoundRobinAddItem = struct {
    const Self = @This();

    allocator: std.mem.Allocator,
    list: *std.ArrayList(usize),
    load_balancer: *LoadBalancer(usize),

    fn new(allocator: std.mem.Allocator, list: *std.ArrayList(usize), load_balancer: *LoadBalancer(usize)) Self {
        return .{
            .allocator = allocator,
            .list = list,
            .load_balancer = load_balancer,
        };
    }

    pub fn run(self: *Self, _: std.mem.Allocator) void {
        // add every data point in the list in reverse so every add has to sort
        var index = self.list.items.len;
        while (index > 0) {
            index -= 1;
            self.load_balancer.round_robin.addItem(self.allocator, self.list.items[index]) catch unreachable;
        }

        // drop ALL items but keep the capacity for the next run
        self.load_balancer.round_robin.list.clearRetainingCapacity();
    }
};

const BenchmarkLoadBalancerRoundRobinRemoveItem = struct {
    const Self = @This();

    list: *std.ArrayList(usize),
    load_balancer: *LoadBalancer(usize),

    fn new(list: *std.ArrayList(usize), load_balancer: *LoadBalancer(usize)) Self {
        return .{
            .list = list,
            .load_balancer = load_balancer,
        };
    }

    pub fn run(self: *Self, _: std.mem.Allocator) void {
        // refill without sorting; the data list is already sorted
        self.load_balancer.round_robin.list.appendSliceAssumeCapacity(self.list.items);

        // remove every data point in the list
        for (self.list.items) |item| {
            assert(self.load_balancer.round_robin.removeItem(item));
        }
    }
};

test "LoadBalancer benchmarks" {
    const allocator = std.testing.allocator;
    const io = std.testing.io;

    var bench = zbench.Benchmark.init(
        allocator,
        .{ .iterations = constants.benchmark_max_iterations },
    );
    defer bench.deinit();

    // Create a list of `n` length that will be used/reused by each benchmarking test
    var data_list = try std.ArrayList(usize).initCapacity(
        allocator,
        constants.benchmark_max_queue_data_list,
    );
    defer data_list.deinit(allocator);

    // fill the data list with items
    for (0..data_list.capacity) |data| data_list.appendAssumeCapacity(data);

    // A smaller list for adds and removes, which are linear per call
    const small_data_list_len = 1_000;
    var small_data_list = try std.ArrayList(usize).initCapacity(allocator, small_data_list_len);
    defer small_data_list.deinit(allocator);

    for (0..small_data_list_len) |data| small_data_list.appendAssumeCapacity(data);

    // load balancer used by the next benchmarks, filled with every item in the small list
    var next_load_balancer: LoadBalancer(usize) = .{ .round_robin = .init() };
    defer next_load_balancer.round_robin.deinit(allocator);

    for (small_data_list.items) |data| try next_load_balancer.round_robin.addItem(allocator, data);

    // load balancer used by the add and remove benchmarks, starts empty with enough capacity
    var mutate_load_balancer: LoadBalancer(usize) = .{ .round_robin = .init() };
    defer mutate_load_balancer.round_robin.deinit(allocator);

    try mutate_load_balancer.round_robin.list.ensureTotalCapacity(allocator, small_data_list_len);

    const next_title = try std.fmt.allocPrint(
        allocator,
        "next {} items over {} items",
        .{ data_list.items.len, small_data_list.items.len },
    );
    defer allocator.free(next_title);

    const add_item_title = try std.fmt.allocPrint(
        allocator,
        "addItem {} items",
        .{small_data_list.items.len},
    );
    defer allocator.free(add_item_title);

    const remove_item_title = try std.fmt.allocPrint(
        allocator,
        "removeItem {} items",
        .{small_data_list.items.len},
    );
    defer allocator.free(remove_item_title);

    try bench.addParam(
        next_title,
        &BenchmarkLoadBalancerRoundRobinNext.new(&data_list, &next_load_balancer),
        .{},
    );

    try bench.addParam(
        add_item_title,
        &BenchmarkLoadBalancerRoundRobinAddItem.new(allocator, &small_data_list, &mutate_load_balancer),
        .{ .iterations = 1_000 },
    );

    try bench.addParam(
        remove_item_title,
        &BenchmarkLoadBalancerRoundRobinRemoveItem.new(&small_data_list, &mutate_load_balancer),
        .{ .iterations = 1_000 },
    );

    const stderr = std.Io.File.stderr();
    var stderr_writer = stderr.writerStreaming(io, &.{});
    const writer = &stderr_writer.interface;

    try writer.writeAll("\n");
    try writer.writeAll("|-------------------------|\n");
    try writer.writeAll("| LoadBalancer Benchmarks |\n");
    try writer.writeAll("|-------------------------|\n");
    try bench.run(io, stderr);
}
