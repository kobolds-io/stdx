# Overview

[![Latest Release](https://gitlab.com/kobolds-io/stdx/-/badges/release.svg)](https://gitlab.com/kobolds-io/stdx/-/releases)
![License](https://img.shields.io/gitlab/license/kobolds-io/stdx)
![Last Commit](https://img.shields.io/gitlab/last-commit/kobolds-io/stdx)
![Zig](https://img.shields.io/badge/Zig-0.16.0-orange.svg?logo=zig)

This is a library adding several generally useful tools that are either not included in the standard library or have slightly different behavior. As the `zig` programming language matures, we should get more and more awesome `std` library features but until then...

All data structures, algorithms and utilities included in this library are written from scratch. This minimizes the threat of malicious or unintentional supply chain attacks. It also ensures that all code is controlled in a single place and HOPEFULLY minimizes the chance that `zig` turns into the hellish monstrocity that is `npm` and the `nodejs` ecosystem.

In general people use this library for the `RingBuffer` and the `MemoryPool` datastructures. See below for details.

## Mirrors and Sources:

- [GitLab source repo](https://gitlab.com/kobolds-io/stdx)
- [Github mirror](https://github.com/kobolds-io/stdx)

# Table of Contents

1. [Overview](#overview)
   1. [Usage](#usage)
   2. [Installation](#installation)
   3. [Organization](#organization)
   4. [Examples](#examples)
   5. [Benchmarks](#benchmarks)
   6. [Contributing](#contributing)
   7. [Code of Conduct](#code-of-conduct)
2. [Documentation](#documentation)
   1. [stdx](#stdx)
      1. [BufferedChannel](#bufferedchannel)
      1. [UnbufferedChannel](#unbufferedchannel)
      1. [Signal](#signal)
      1. [EventEmitter](#eventemitter)
      1. [ManagedQueue](#managedqueue)
      1. [UnmanagedQueue](#unmanagedqueue)
      1. [RingBuffer](#ringbuffer)
      1. [SPSCQueue](#spscqueue)
      1. [MemoryPool](#memorypool)
      1. [LoadBalancer](#loadbalancer)

## Usage

| zig version | stdx version |
| ----------- | ------------ |
| 0.15.x      | 0.2.1        |
| 0.16.0      | 0.3.0+       |

Using `stdx` is just as simple as using any other `zig` dependency.

```zig
// import the library into your file
const stdx = @import("stdx");

fn main(init: std.process.Init) !void {
    const io = init.io;
    // your code
    // ....

    const memory_pool = try stdx.MemoryPool(i32).init(allocator, io, 200);
    defer memory_pool.deinit();

    // your code
    // ...
}

```

## Installation

Install using zig fetch

```bash
zig fetch --save  https://gitlab.com/kobolds-io/stdx/-/archive/v0.4.2/stdx-v0.4.2.tar.gz
```

Alternatively, you can install `stdx` just like any other `zig` dependency by editing your `build.zig.zon` file.

```zig
    .dependencies = .{
        .stdx = .{
            .url = "https://gitlab.com/kobolds-io/stdx/-/archive/v0.4.2/stdx-v0.4.2.tar.gz",
            .hash = "<hash>",
        },
    },
```

run `zig build --fetch` to fetch the dependencies. This will return an error as the has will not match. Copy the new hash and try again.Sometimes `zig` is helpful and it caches stuff for you in the `zig-cache` dir. Try deleting that directory if you see some issues.

In the `build.zig` file add the library as a dependency.

```zig
// ...boilerplate

const stdx_dep = b.dependency("stdx", .{
    .target = target,
    .optimize = optimize,
});
const stdx_mod = stdx_dep.module("stdx");

exe.root_module.addImport("stdx", stdx_mod);
```

## Organization

This library organized as `stdx.<DataStructure/Algorithm>`. Very simple.

## Examples

There are examples included in this library that go over a brief overview of how each feature can be used. You can build and run examples by performing the following steps. Examples are in the [examples](./examples/) directory. Examples are always welcome.

```bash

# add optimization flags if you want ;)
zig build examples

./zig-out/bin/<example_name>
```

Examples are best used if you modify the code and add print statements to figure out what is going on. Look at the source code files for additional tips on how features work by taking a look at the `test`s included in the source code.

## Benchmarks

There are benchmarks included in this library that you can run your local hardware or target hardware. You can run benchmarksby performing the following steps. Benchmarks are in the [benchmarks](./benchmarks/) directory. More benchmarks are always welcome. Benchmarks in this library are written using [`zbench`](https://github.com/hendriknielaender/zBench) by hendriknielander. Please check out that repo and star it and support other `zig` developers.

**Note** Benchmarks are always a point of contention between everyone. One of my goals is to provision some hardware in the cloud that is consistently used as the hardware for all comparisons. Until then, you can run the code locally to test out your performance. These benchmarks are run inside of a virtual machine and the CPU is fully emulated. This means you will see better performance on your native machines.

```bash
# with standard optimizations (debug build)
zig build bench

# or with more optimizations
zig build bench -Doptimize=ReleaseSafe
```

Example output

```plaintext
--------------------------------------------------------
  Operating System: linux x86_64
  CPU:              AMD Ryzen AI 9 HX 370 w/ Radeon 890M
  CPU Cores:        12
  Total Memory:     30.620GiB
--------------------------------------------------------

|----------------------------|
| BufferedChannel Benchmarks |
|----------------------------|
benchmark             runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
----------------------------------------------------------------------------------------------------------------------------------
send 10000 items      65535    5.978s         91.23us ± 7.848us     (89.537us ... 768.6us)       90.78us    94.607us   100.619us
receive 10000 items   65535    5.578s         85.129us ± 4.506us    (83.957us ... 296.235us)     84.869us   88.175us   90.56us

|-------------------------|
| EventEmitter Benchmarks |
|-------------------------|
benchmark                        runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
---------------------------------------------------------------------------------------------------------------------------------------------
emit 1 listeners 10000 items     1        45.406us       45.406us ± 0ns        (45.406us ... 45.406us)      45.406us   45.406us   45.406us
emit 10 listeners 10000 items    1        131.196us      131.196us ± 0ns       (131.196us ... 131.196us)    131.196us  131.196us  131.196us
emit 100 listeners 10000 items   1        1.093ms        1.093ms ± 0ns         (1.093ms ... 1.093ms)        1.093ms    1.093ms    1.093ms

|-------------------------|
| LoadBalancer Benchmarks |
|-------------------------|
benchmark                          runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
-----------------------------------------------------------------------------------------------------------------------------------------------
next 10000 items over 1000 items   65535    659.466ms      10.062us ± 280ns      (9.878us ... 36.068us)       10.049us   11.07us    11.542us
addItem 1000 items                 1000     1.168s         1.168ms ± 17.055us    (1.144ms ... 1.561ms)        1.171ms    1.224ms    1.241ms
removeItem 1000 items              1000     21.712ms       21.712us ± 374ns      (21.54us ... 29.184us)       21.691us   23.604us   24.096us

|-----------------------|
| MemoryPool Benchmarks |
|-----------------------|
benchmark                  runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
---------------------------------------------------------------------------------------------------------------------------------------
create 10000 items         65535    7.022s         107.149us ± 3.108us   (104.255us ... 737.412us)    107.742us  110.487us  111.809us
unsafeCreate 10000 items   65535    2.459s         37.534us ± 1.04us     (36.669us ... 90.77us)       37.531us   40.486us   41.858us

|-----------------------|
| RingBuffer Benchmarks |
|-----------------------|
benchmark                 runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
--------------------------------------------------------------------------------------------------------------------------------------
prepend 10000 items       65535    1.61s          24.575us ± 494ns      (24.415us ... 61.705us)      24.526us   26.87us    27.432us
enqueue 10000 items       65535    1.542s         23.535us ± 1.082us    (22.953us ... 85.17us)       23.464us   26.019us   26.9us
enqueueMany 10000 items   65535    1.451s         22.149us ± 552ns      (21.981us ... 58.019us)      22.091us   24.336us   24.906us
dequeue 10000 items       65535    1.46s          22.289us ± 443ns      (21.74us ... 49.844us)       22.452us   24.345us   24.937us
dequeueMany 10000 items   65535    1.507s         23us ± 433ns          (22.823us ... 45.886us)      22.963us   25.157us   25.708us
concatenate 10000 items   65535    1.859s         28.375us ± 1.323us    (27.131us ... 86.703us)      28.323us   30.417us   30.978us
copy 10000 items          65535    1.822s         27.816us ± 486ns      (27.372us ... 51.537us)      27.762us   30.276us   30.838us
sort 10000 items          65535    28.591s        436.275us ± 12.223us  (425.758us ... 1.289ms)      438.152us  450.224us  457.377us

|-------------------|
| Signal Benchmarks |
|-------------------|
benchmark                  runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
---------------------------------------------------------------------------------------------------------------------------------------
send/receive 10000 items   65535    10.873s        165.915us ± 3.75us    (164.057us ... 503.764us)    166.122us  169.107us  169.938us

|----------------------|
| SPSCQueue Benchmarks |
|----------------------|
benchmark             runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
----------------------------------------------------------------------------------------------------------------------------------
enqueue 32768 items   65535    2.26s          34.49us ± 987ns       (33.062us ... 97.062us)      34.314us   38.482us   38.582us

|------------------------------|
| UnbufferedChannel Benchmarks |
|------------------------------|
benchmark                  runs     total time     time/run (avg ± σ)    (min ... max)                p75        p99        p995
---------------------------------------------------------------------------------------------------------------------------------------
send/receive 10000 items   65535    22.984s        350.72us ± 7.35us     (346.8us ... 1.065ms)        351.388us  358.923us  364.042us
```

## Contributing

Please see [Contributing](./CONTRIBUTING.md) for more information on how to get involved.

## Code of Conduct

Please see the [Code of Conduct](./CODE_OF_CONDUCT.md) file. Simple library, simple rules.

---

# Documentation

## stdx

The `stdx` top level module and should be imported as `const stdx = @import("stdx");` or importing structures directly using `const RingBuffer = @import("stdx").RingBuffer;`.

### BufferedChannel

> added v0.0.3 as `stdx.BufferedChannel`

The `BufferedChannel` is a structure that can be used to safely transmit data across threads. It uses a backing buffer which stores the actual values transmitted. Additionally it has a very simple api `send`/`receive` and supports concepts like cancellation and timeouts.

See [example](./examples/buffered_channel.zig) and [source](./src/buffered_channel.zig) for more information on usage.

### UnbufferedChannel

> added v0.0.3 as `stdx.UnbufferedChannel`

The `UnbufferedChannel` is a structure that can be used to safely transmit data across threads. It uses a `Condition` to notify receivers that there is new data. Additionally it has a very simple api `send`/`receive` and supports concepts like timeouts but does not currently support cancellation.

See [example](./examples/unbuffered_channel.zig) and [source](./src/unbuffered_channel.zig) for more information on usage.

### Signal

> added v0.0.8 as `stdx.Signal`

The `Signal` is a structure that can be used to safely transmit data across threads. Unlike a channel, it does not require that both threads become synchronized at the same point. Think of a `Signal` as a way for a sender to throw a value over the fence and a receiver to pick the value at a later time (when it is convenient for the receiver). `Signal`s are "one shots", meaning that they should only ever be used once. These structures are ideal for things like `request`->`reply` kinds of problems.

See [example](./examples/signal.zig) and [source](./src/signal.zig) for more information on usage.

### ManagedQueue

> added v0.0.2 as `stdx.ManagedQueue`

The `ManagedQueue` is a generic queue implementation that uses a singly linked list. It allows for the management of a queue with operations like enqueueing, dequeueing, checking if the queue is empty, concatenating two queues, and handles the allocation/deallocation of memory used by the queue. The queue is managed by an allocator, which is used for creating and destroying nodes.

See [example](./examples/managed_queue.zig) and [source](./src/managed_queue.zig) for more information on usage.

### UnmanagedQueue

> added v0.0.2 as `stdx.UnmanagedQueue`

The `UnmanagedQueue` is a generic queue implementation that uses a singly linked list. It most closely represents the `std.SinglyLinkedList` in its functionality. Differing from the `ManagedQueue`, the `UnmanagedQueue` requires memory allocations to be external to the queue and provides a generic `Node` structure to help link everything together.

Please also see `UnmanagedQueueNode` which is the `Node` used by the `UnmanagedQueue`.

See [example](./examples/unmanaged_queue.zig) and [source](./src/unmanaged_queue.zig) for more information on usage.

### RingBuffer

> added v0.0.1 as `stdx.RingBuffer`

A `RingBuffer` is a data structure that is really useful for managing memory in a fixed memory allocation. This particular implementation is particularly useful for a fixed size queue. Kobolds uses the `RingBuffer` data structure for inboxes and outboxes for when messages are received/sent through TCP connections.

See [example](./examples/ring_buffer.zig) and [source](./src/ring_buffer.zig) for more information on usage.

### SPSCQueue

> added v0.4.0 as `stdx.SPSCQueue`

SPSCQueue is a lock-free, atomic queue for passing data safely between one producer thread and one consumer thread. It behaves like a lightweight channel, but avoids locks and blocking, making it a good fit for high-throughput, one-way handoff between threads. Use it when data only needs to flow in one direction and you want predictable, low-overhead communication.

See [example](./examples/spsc_queue.zig) and [source](./src/spsc_queue.zig) for more information on usage.

### MemoryPool

> added v0.0.1 as `stdx.MemoryPool`

A `MemoryPool` is a structure that uses pre-allocated blocks of memory to quickly allocoate and deallocate resources quickly. It is very useful in situations where you have statically allocated memory but you will have fluctuating usage of that memory. A good example would be handling messages flowing throughout a system.

See [example](./examples/memory_pool.zig) and [source](./src/memory_pool.zig) for more information on usage.

### EventEmitter

> added v0.0.6 as `stdx.EventEmitter`

The `EventEmitter` is a tool for managing communications across callbacks. This is a very similar implementation to the nodejs event emitter class which is one of the fundemental building blocks for asynchronous events. The `EventEmitter` provides a simple(ish) api to register `Callback`s with appropriate `Context`s to be called when a specific `Event` is called.

See [example](./examples/event_emitter.zig) and [source](./src/event_emitter.zig) for more information on usage.

### LoadBalancer

> [unreleased] added v0.5.0 as `stdx.LoadBalancer`

The `LoadBalancer` is helpful for distributing work between possible resources. There are different strategies that can be implemented to handle this but for now there is only 1 strategy, round_robin. Round robin equally distributes a load between the available resources. It is a simple but effective strategy for ensuring one resource doesn't get overwhelmed.

See [example](./examples/load_balancer.zig) and [source](./src/load_balancer.zig) for more information on usage.
