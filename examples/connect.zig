const std = @import("std");

const sble = @cImport({
    @cInclude("simplecble/simplecble.h");
});

pub fn main() void {
    const adapter = sble.simpleble_adapter_get_handle(0) orelse {
        std.debug.print("no bluetooth adapter found\n", .{});
        return;
    };
    defer sble.simpleble_adapter_release_handle(adapter);

    const err = sble.simpleble_adapter_scan_for(adapter, 4000);
    std.debug.print("result: {any}\n", .{err});

    const res = sble.simpleble_adapter_scan_get_results_count(adapter);
    for (0..res) |i| {
        const h = sble.simpleble_adapter_scan_get_results_handle(adapter, i);
        const add = sble.simpleble_adapter_address(h);
        std.debug.print("address: {s}\n", .{add});
    }
}
