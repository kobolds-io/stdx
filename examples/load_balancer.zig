const std = @import("std");
const assert = std.debug.assert;

const stdx = @import("stdx");
const LoadBalancer = stdx.LoadBalancer;
const RoundRobin = stdx.RoundRobin;

const Worker = struct {
    name: []const u8,
    handled_count: u32 = 0,
};

pub fn main(init: std.process.Init) !void {
    const allocator = init.gpa;

    // Balance across integer ids using the LoadBalancer union
    var id_balancer: LoadBalancer(u64) = .{ .round_robin = .init() };
    defer switch (id_balancer) {
        .round_robin => |*round_robin| round_robin.deinit(allocator),
    };

    // Items are kept sorted, so the add order does not change the rotation order
    switch (id_balancer) {
        .round_robin => |*round_robin| {
            try round_robin.addItem(allocator, 30);
            try round_robin.addItem(allocator, 10);
            try round_robin.addItem(allocator, 20);

            assert(round_robin.next() == 10);
            assert(round_robin.next() == 20);
            assert(round_robin.next() == 30);

            // The rotation wraps around at the end of the list
            assert(round_robin.next() == 10);

            // Removing an item takes it out of the rotation
            assert(round_robin.removeItem(20));
            assert(!round_robin.removeItem(20));
        },
    }

    // Balance across pointers to workers. Pointers are compared by address.
    var workers = [_]Worker{
        .{ .name = "alpha" },
        .{ .name = "bravo" },
        .{ .name = "charlie" },
    };

    var worker_balancer: RoundRobin(*Worker) = .init();
    defer worker_balancer.deinit(allocator);

    for (&workers) |*worker| {
        try worker_balancer.addItem(allocator, worker);
    }

    // Hand out 9 jobs; each worker gets 3
    for (0..9) |_| {
        const worker = worker_balancer.next() orelse unreachable;
        worker.handled_count += 1;
    }

    for (workers) |worker| {
        assert(worker.handled_count == 3);
        std.debug.print("{s} handled {d} jobs\n", .{ worker.name, worker.handled_count });
    }

    // An empty balancer returns null
    var empty_balancer: RoundRobin(u32) = .init();
    defer empty_balancer.deinit(allocator);
    assert(empty_balancer.next() == null);
}
