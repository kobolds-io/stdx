const std = @import("std");

const version = std.SemanticVersion{ .major = 0, .minor = 4, .patch = 2 };
const zlinter = @import("zlinter");

// Although this function looks imperative, note that its job is to
// declaratively construct a build graph that will be executed by an external
// runner.
pub fn build(b: *std.Build) void {
    // Standard target options allows the person running `zig build` to choose
    // what target to build for. Here we do not override the defaults, which
    // means any target is allowed, and the default is native. Other options
    // for restricting supported target set are available.
    const target = b.standardTargetOptions(.{});

    // Standard optimization options allow the person running `zig build` to select
    // between Debug, ReleaseSafe, ReleaseFast, and ReleaseSmall. Here we do not
    // set a preferred release mode, allowing the user to decide how to optimize.
    const optimize = b.standardOptimizeOption(.{});

    // This is shamelessly taken from the `zbench` library's `build.zig` file. see [here](https://github.com/hendriknielaender/zBench/blob/b69a438f5a1a96d4dd0ea69e1dbcb73a209f76cd/build.zig)
    setupLibrary(b, target, optimize);
    setupTests(b, target, optimize);
    setupBenchmarks(b, target, optimize);
    setupExamples(b, target, optimize);
    setupLinter(b);
}

fn setupLibrary(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode) void {
    const lib = b.addLibrary(.{
        .name = "stdx",
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/stdx.zig"),
            .target = target,
            .optimize = optimize,
        }),
        .version = version,
    });

    // Explicitly export the `stdx` module so it can be imported by others
    _ = b.addModule("stdx", .{
        .root_source_file = b.path("src/stdx.zig"),
        .target = target,
        .optimize = optimize,
    });

    b.installArtifact(lib);
}

fn setupTests(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode) void {
    const lib_unit_tests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("src/test.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    const run_lib_unit_tests = b.addRunArtifact(lib_unit_tests);

    const test_step = b.step("test", "Run unit tests");
    test_step.dependOn(&run_lib_unit_tests.step);
}

fn setupExamples(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode) void {
    const example_step = b.step("examples", "Build examples");
    const example_names = [_][]const u8{
        "buffered_channel",
        "event_emitter",
        "load_balancer",
        "managed_queue",
        "memory_pool",
        "mpmc_bus",
        "mpmc_queue",
        "ring_buffer",
        "signal",
        "spsc_queue",
        "unbuffered_channel",
        "unmanaged_queue",
    };

    for (example_names) |example_name| {
        const example_exe = b.addExecutable(.{
            .name = example_name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("examples/{s}.zig", .{example_name})),
                .target = target,
                .optimize = optimize,
            }),
        });
        const install_example = b.addInstallArtifact(example_exe, .{});

        const stdx_mod = b.addModule("stdx", .{
            .root_source_file = b.path("src/stdx.zig"),
            .target = target,
            .optimize = optimize,
        });

        example_exe.root_module.addImport("stdx", stdx_mod);
        example_step.dependOn(&example_exe.step);
        example_step.dependOn(&install_example.step);
    }
}

fn setupBenchmarks(b: *std.Build, target: std.Build.ResolvedTarget, optimize: std.builtin.OptimizeMode) void {
    const bench_lib = b.addTest(.{
        .name = "bench",
        .root_module = b.createModule(.{
            .root_source_file = b.path("benchmarks/bench.zig"),
            .target = target,
            .optimize = optimize,
        }),
    });

    const stdx_mod = b.addModule("stdx", .{
        .root_source_file = b.path("src/stdx.zig"),
        .target = target,
        .optimize = optimize,
    });

    const zbench_dep = b.dependency("zbench", .{
        .target = target,
        .optimize = optimize,
    });
    const zbench_mod = zbench_dep.module("zbench");

    bench_lib.root_module.addImport("stdx", stdx_mod);
    bench_lib.root_module.addImport("zbench", zbench_mod);

    const run_bench_tests = b.addRunArtifact(bench_lib);
    const bench_test_step = b.step("bench", "Run benchmark tests");
    bench_test_step.dependOn(&run_bench_tests.step);
}

/// adds `zig build lint`. `.@"error"` fails the step, `.warning` only reports unless `--max-warnings` is exceeded
fn setupLinter(b: *std.Build) void {
    const lint_step = b.step("lint", "Check the source against the Kobolds style guide");

    // kobolds source. src/io is adapted third-party code and src/abi has its own linter below
    var linter = zlinter.builder(b, .{});
    linter.addPaths(.{
        .include = &.{b.path("src/")},
    });

    // function and parameter names
    // defaults kept: functions returning a type are TitleCase, parameters are snake_case
    linter.addRule(.{ .builtin = .function_naming }, .{
        // processMessages, not process_messages
        .function = .{ .style = .camel_case, .severity = .warning },
        // callback parameters are not checked, so they can stay snake_case
        .function_arg_that_is_fn = .{ .style = .off, .severity = .off },
    });

    // file names: topic_router.zig, not TopicRouter.zig
    linter.addRule(.{ .builtin = .file_naming }, .{});

    // names of `const` and `var` declarations
    linter.addRule(.{ .builtin = .declaration_naming }, .{
        // max_connections, not maxConnections or MAX_CONNECTIONS
        .const_decl = .{ .style = .snake_case, .severity = .warning },
        // const TopicRouter = struct {}, not topic_router
        .decl_that_is_type = .{ .style = .title_case, .severity = .warning },
        // const parseHeader = parser.parse, not parse_header
        .decl_that_is_fn = .{ .style = .camel_case, .severity = .warning },
        // no single-character names
        .decl_name_min_len = .{ .len = 2, .severity = .warning },
        // no maximum length
        .decl_name_max_len = .{ .len = 0, .severity = .off },
        // by default zlinter lets some short names through, allow none
        .decl_name_exclude_len = &.{},
        // `const SomeService = @This()`-style handler structs have no fields but are still types
        .decl_that_is_namespace = .{ .style = .off, .severity = .off },
    });

    // names of struct, enum, union and error fields
    // defaults kept: struct and union fields are snake_case, errors are TitleCase,
    // and error and union fields shorter than 3 characters get a warning
    linter.addRule(.{ .builtin = .field_naming }, .{
        // .round_robin, not .RoundRobin
        .enum_field = .{ .style = .snake_case, .severity = .@"error" },
        // no single-character struct fields, without exceptions
        .struct_field_min_len = .{ .len = 2, .severity = .@"error" },
        .struct_field_exclude_len = &.{},
        // enum fields can be any length
        .enum_field_min_len = .{ .len = 0, .severity = .off },
        // no maximum length for any field
        .struct_field_max_len = .{ .len = 0, .severity = .off },
        .enum_field_max_len = .{ .len = 0, .severity = .off },
        .error_field_max_len = .{ .len = 0, .severity = .off },
        .union_field_max_len = .{ .len = 0, .severity = .off },
        // function pointer fields, such as vtable members, are not checked
        .struct_field_that_is_fn = .{ .style = .off, .severity = .off },
    });

    // formatting

    // source must match `zig fmt` output
    linter.addRule(.{ .builtin = .require_fmt }, .{ .severity = .@"error" });
    // lines are at most 120 columns, including comments and strings
    linter.addRule(.{
        .custom = .{ .name = "max_line_length", .path = "lint/max_line_length.zig" },
    }, .{ .severity = .warning, .max_columns = 120 });
    // bodies that span more than one line need braces, `if (done) return;` is fine
    linter.addRule(.{ .builtin = .require_braces }, .{
        .if_statement = .{ .requirement = .multi_line_only, .severity = .@"error" },
        .for_statement = .{ .requirement = .multi_line_only, .severity = .@"error" },
        .catch_statement = .{ .requirement = .multi_line_only, .severity = .@"error" },
    });

    // control flow

    // `else` is the last case in a switch
    linter.addRule(.{ .builtin = .switch_case_ordering }, .{ .else_is_last = .@"error" });
    // `continue` inside a nested loop names the loop it continues
    linter.addRule(.{ .builtin = .require_labeled_continue }, .{ .severity = .warning });
    // use `.?` instead of `orelse unreachable`
    linter.addRule(.{ .builtin = .no_orelse_unreachable }, .{ .severity = .warning });
    // no conditions made only of literals, such as `if (true)`. `while (true)` is fine
    linter.addRule(.{ .builtin = .no_literal_only_bool_expression }, .{ .severity = .warning });

    // errors

    // public functions declare their error set, so no `!void` or `anyerror!void`. private functions may infer
    linter.addRule(.{ .builtin = .no_inferred_error_unions }, .{ .severity = .warning, .allow_anyerror = false });
    // no `catch {}`, `catch unreachable`, or the same in `else |_|`. tests are skipped
    linter.addRule(.{ .builtin = .no_swallow_error }, .{});
    // no `@panic`, return an error instead. tests are skipped
    linter.addRule(.{ .builtin = .no_panic }, .{});

    // memory and state

    // no direct use of std allocators such as `page_allocator`, take an allocator parameter. tests are skipped
    linter.addRule(.{ .builtin = .no_hidden_allocations }, .{ .severity = .warning });
    // no mutable globals
    linter.addRule(.{ .builtin = .no_global_vars }, .{ .severity = .warning });

    // dead code and comments

    // no unused imports, constants or functions at container level
    linter.addRule(.{ .builtin = .no_unused }, .{ .container_declaration = .warning });
    // no use of anything documented as `Deprecated:`, including in std
    linter.addRule(.{ .builtin = .no_deprecated }, .{});
    // a TODO needs an issue number or a URL: `// TODO(#123): handle reconnect`
    linter.addRule(.{ .builtin = .no_todo }, .{});
    // no commented-out code. detection is a heuristic, so false positives are possible
    linter.addRule(.{ .builtin = .no_comment_out_code }, .{});

    lint_step.dependOn(linter.build());
}
