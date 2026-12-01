const std = @import("std");

const RoundRobin = @import("./round_robin.zig").RoundRobin;

/// A load balancer that distributes work across items using the selected strategy.
pub fn LoadBalancer(comptime T: type) type {
    return union(LoadBalancerStrategy) {
        round_robin: RoundRobin(T),
    };
}

pub const LoadBalancerStrategy = enum {
    round_robin,
};
