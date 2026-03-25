const std = @import("std");

// build script
pub fn build(b: *std.Build) void {
    // target and optimizew options from the CLI
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const is_macos = target.result.os.tag == .macos;
    const is_linux = target.result.os.tag == .linux;

    // creating a static library since we want a standalone zig library
    const lib = b.addLibrary(.{
        .name = "simpleble",
        .linkage = .static,
        .root_module = b.createModule(.{
            .target = target,
            .optimize = optimize,
            // keeping this as null to indicate this module is only made up of link objects
            .root_source_file = null,
        }),
    });

    // add include paths since the compiler needs to know where to find
    // header files since we are working with c/ c++ here
    lib.addIncludePath(b.path("deps/simpleble/simplecble/include"));
    lib.addIncludePath(b.path("deps/simpleble/simpleble/include"));
    // we need to also link Cmake generated export file since the
    // cble code uses it
    lib.addIncludePath(b.path("deps/simpleble/simplecble/build/export"));
    lib.addIncludePath(b.path("deps/simpleble/simplecble/build/simpleble/export"));
    // the above won't alwaus work seamlessly because now we need to add
    // the c++ standard library since the ble code actuall depends on that
    lib.linkLibCpp();
    // same as with linking the c++ standard library, a codebase also generally
    // relies on external 3rd party dependencies, so we link those as well
    lib.addIncludePath(b.path("deps/simpleble/dependencies/external"));
    // fmt library (header-only)
    lib.addIncludePath(b.path("deps/simpleble/dependencies/internal/include"));
    // internal source includes
    lib.addIncludePath(b.path("deps/simpleble/simpleble/src"));
    lib.addIncludePath(b.path("deps/simpleble/simpleble/src/builders"));
    lib.addIncludePath(b.path("deps/simpleble/simpleble/src/external"));
    lib.addIncludePath(b.path("deps/simpleble/simpleble/src/backends/common"));
    lib.addIncludePath(b.path("deps/simpleble/simpleble/src/backends/dongl"));
    lib.addIncludePath(b.path("deps/simpleble/simpleble/src/frontends/safe"));

    // these are c compiler flags required for compiling successfully
    // backend selection based on target platform
    const cpp_flags: []const []const u8 = &.{
        "-std=c++17",
        "-DSIMPLEBLE_VERSION=\"0.12.2\"",
        "-DFMT_HEADER_ONLY",
        if (is_macos) "-DSIMPLEBLE_BACKEND_MACOS=1" else "-DSIMPLEBLE_BACKEND_MACOS=0",
        if (is_linux) "-DSIMPLEBLE_BACKEND_LINUX=1" else "-DSIMPLEBLE_BACKEND_LINUX=0",
        "-DSIMPLEBLE_BACKEND_WINDOWS=0",
        "-DSIMPLEBLE_BACKEND_ANDROID=0",
        "-DSIMPLEBLE_BACKEND_IOS=0",
        "-DSIMPLEBLE_BACKEND_PLAIN=0",
    };

    const c_flags: []const []const u8 = &.{
        "-DSIMPLEBLE_VERSION=\"0.12.2\"",
        if (is_macos) "-DSIMPLEBLE_BACKEND_MACOS=1" else "-DSIMPLEBLE_BACKEND_MACOS=0",
        if (is_linux) "-DSIMPLEBLE_BACKEND_LINUX=1" else "-DSIMPLEBLE_BACKEND_LINUX=0",
        "-DSIMPLEBLE_BACKEND_WINDOWS=0",
        "-DSIMPLEBLE_BACKEND_ANDROID=0",
        "-DSIMPLEBLE_BACKEND_IOS=0",
        "-DSIMPLEBLE_BACKEND_PLAIN=0",
    };

    // SimpleCBLE sources (C bindings)
    addAllCSourceFiles(b, lib, "deps/simpleble/simplecble/src", cpp_flags);

    // SimpleBLE core sources
    addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src", cpp_flags);

    // Frontend sources
    addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/frontends/base", cpp_flags);
    addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/frontends/safe", cpp_flags);

    // Common backend sources
    addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/backends/common", cpp_flags);
    addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/backends/dongl", cpp_flags);
    addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/backends/dongl/serial", cpp_flags);
    addAllCSourceFiles(b, lib, "deps/simpleble/dependencies/internal/src/nanopb", c_flags);
    lib.addCSourceFiles(.{
        .files = &.{
            "deps/simpleble/simpleble/src/backends/dongl/protocol/basic.pb.c",
            "deps/simpleble/simpleble/src/backends/dongl/protocol/d2h.pb.c",
            "deps/simpleble/simpleble/src/backends/dongl/protocol/h2d.pb.c",
            "deps/simpleble/simpleble/src/backends/dongl/protocol/simpleble.pb.c",
        },
        .flags = c_flags,
    });

    if (is_linux) {
        // Linux backend include paths
        lib.addIncludePath(b.path("deps/simpleble/simpledbus/include"));
        lib.addIncludePath(b.path("deps/simpleble/simplebluez/include"));
        lib.addIncludePath(b.path("deps/simpleble/simpleble/src/backends/linux"));

        // SimpleDBus sources
        addAllCSourceFiles(b, lib, "deps/simpleble/simpledbus/src/base", cpp_flags);
        addAllCSourceFiles(b, lib, "deps/simpleble/simpledbus/src/advanced", cpp_flags);
        addAllCSourceFiles(b, lib, "deps/simpleble/simpledbus/src/interfaces", cpp_flags);

        // SimpleBluez sources
        addAllCSourceFiles(b, lib, "deps/simpleble/simplebluez/src", cpp_flags);
        addAllCSourceFiles(b, lib, "deps/simpleble/simplebluez/src/interfaces", cpp_flags);
        addAllCSourceFiles(b, lib, "deps/simpleble/simplebluez/src/standard", cpp_flags);

        // Linux backend sources
        addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/backends/linux", cpp_flags);
        lib.addCSourceFiles(.{
            .files = &.{
                "deps/simpleble/simpleble/src/backends/dongl/usb/UsbHelper.cpp",
                "deps/simpleble/simpleble/src/backends/dongl/usb/UsbHelperLinux.cpp",
            },
            .flags = cpp_flags,
        });

        // Link DBus
        lib.linkSystemLibrary("dbus-1");
    } else if (is_macos) {
        // macOS backend include path
        lib.addIncludePath(b.path("deps/simpleble/simpleble/src/backends/macos"));

        // macOS-specific flags (adds -fobjc-arc for Objective-C++ ARC)
        const macos_flags: []const []const u8 = &.{
            "-std=c++17",
            "-DSIMPLEBLE_VERSION=\"0.12.2\"",
            "-DFMT_HEADER_ONLY",
            "-DSIMPLEBLE_BACKEND_MACOS=1",
            "-DSIMPLEBLE_BACKEND_LINUX=0",
            "-DSIMPLEBLE_BACKEND_WINDOWS=0",
            "-DSIMPLEBLE_BACKEND_ANDROID=0",
            "-DSIMPLEBLE_BACKEND_IOS=0",
            "-DSIMPLEBLE_BACKEND_PLAIN=0",
            "-fobjc-arc",
        };

        // macOS backend sources (Objective-C++)
        addAllCSourceFiles(b, lib, "deps/simpleble/simpleble/src/backends/macos", macos_flags);
        lib.addCSourceFiles(.{
            .files = &.{
                "deps/simpleble/simpleble/src/backends/dongl/usb/UsbHelper.cpp",
                "deps/simpleble/simpleble/src/backends/dongl/usb/UsbHelperApple.cpp",
            },
            .flags = cpp_flags,
        });

        // Link macOS frameworks
        lib.linkFramework("Foundation");
        lib.linkFramework("CoreBluetooth");
        lib.linkFramework("IOBluetooth");
        lib.linkFramework("IOKit");
    } else {
        lib.addCSourceFiles(.{
            .files = &.{
                "deps/simpleble/simpleble/src/backends/dongl/usb/UsbHelper.cpp",
                "deps/simpleble/simpleble/src/backends/dongl/usb/UsbHelperNull.cpp",
            },
            .flags = cpp_flags,
        });
    }
    // Note: unsupported platforms will fail to link due to missing backend

    // adding the install step so the build has some dependency
    // and hence executes the library
    // this tells the build system to install the library as an output
    // which is in turn the standalone lib output we want
    b.installArtifact(lib);

    const ex_mod = b.addModule("examples", .{
        .root_source_file = b.path("examples/connect.zig"),
        .target = target,
        .optimize = optimize,
    });

    const exe = b.addExecutable(.{ .root_module = ex_mod, .name = "connect" });
    // link library to exe
    exe.linkLibrary(lib);
    exe.addIncludePath(b.path("deps/simpleble/simplecble/include"));
    exe.addIncludePath(b.path("deps/simpleble/simpleble/include"));
    exe.addIncludePath(b.path("deps/simpleble/simplecble/build/export"));
    exe.addIncludePath(b.path("deps/simpleble/simplecble/build/simpleble/export"));
    // install the executable
    b.installArtifact(exe);
    // add run artifcat
    const run_ex = b.addRunArtifact(exe);
    // depends on install step
    run_ex.step.dependOn(b.getInstallStep());
    // run command ..
    const run_st = b.step("run", "examples");
    // depends on run artifact
    run_st.dependOn(&run_ex.step);
}

fn addAllCSourceFiles(
    b: *std.Build,
    lib: *std.Build.Step.Compile,
    dir_path: []const u8,
    flags: []const []const u8,
) void {
    var sources: std.ArrayList([]const u8) = .{};

    var dir = std.fs.cwd().openDir(dir_path, .{ .iterate = true }) catch |err| {
        std.log.err("Failed to open directory '{s}': {}", .{ dir_path, err });
        return;
    };
    defer dir.close();

    var it = dir.iterate();
    while (it.next() catch null) |entry| {
        if (entry.kind != .file) continue;
        const ext = std.fs.path.extension(entry.name);
        if (std.mem.eql(u8, ext, ".cpp") or
            std.mem.eql(u8, ext, ".mm") or
            std.mem.eql(u8, ext, ".c"))
        {
            const path = std.fmt.allocPrint(b.allocator, "{s}/{s}", .{ dir_path, entry.name }) catch continue;
            sources.append(b.allocator, path) catch continue;
        }
    }

    if (sources.items.len > 0) {
        lib.addCSourceFiles(.{
            .files = sources.items,
            .flags = flags,
        });
    }
}
