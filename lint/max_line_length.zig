//! disallows lines longer than `max_columns` unicode characters

const std = @import("std");
const zlinter = @import("zlinter");

pub const Config = struct {
    severity: zlinter.rules.LintProblemSeverity = .@"error",
    max_columns: u32 = 120,
};

pub fn buildRule(options: zlinter.rules.RuleOptions) zlinter.rules.LintRule {
    _ = options;

    return .{
        .rule_id = "max_line_length",
        .run = &run,
    };
}

fn run(
    rule: zlinter.rules.LintRule,
    _: *zlinter.session.LintContext,
    document: *const zlinter.session.LintDocument,
    allocator: std.mem.Allocator,
    options: zlinter.rules.RunOptions,
) zlinter.rules.RunError!?zlinter.results.LintResult {
    const config = options.getConfig(Config);
    if (config.severity == .off) return null;

    var problems: std.ArrayList(zlinter.results.LintProblem) = .empty;
    defer problems.deinit(allocator);

    var line_start: usize = 0;
    var lines = std.mem.splitScalar(u8, document.handle.tree.source, '\n');
    while (lines.next()) |line| : (line_start += line.len + 1) {
        const columns = std.unicode.utf8CountCodepoints(line) catch line.len;
        if (columns <= config.max_columns) continue;

        try problems.append(allocator, .{
            .rule_id = rule.rule_id,
            .severity = config.severity,
            .start = .{ .byte_offset = line_start },
            .end = .{ .byte_offset = line_start + line.len - 1 },
            .message = try std.fmt.allocPrint(
                allocator,
                "Line has {d} columns, the limit is {d}",
                .{ columns, config.max_columns },
            ),
        });
    }

    if (problems.items.len == 0) return null;
    return try zlinter.results.LintResult.init(allocator, document.path, try problems.toOwnedSlice(allocator));
}
