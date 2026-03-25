# zig-bluetooth

This repository builds a static `SimpleBLE` library with Zig and includes a minimal scan example.

At the moment, this is a Zig build recipe around the upstream `SimpleBLE`/`SimpleCBLE` C and C++ sources. It does not expose a native Zig module yet. You use it by linking the static library and importing the C headers with `@cImport`.

## What the build does

- Compiles the upstream `SimpleBLE` and `SimpleCBLE` sources into a static library.
- Produces `zig-out/lib/libsimpleble.a`.
- Builds the example scanner at `zig-out/bin/connect`.
- Supports macOS and Linux in the current `build.zig`.

## Requirements

- Zig
- Git
- CMake
- A checkout of the upstream `SimpleBLE` repository at `deps/simpleble`

Platform notes:

- Linux: `dbus-1` development files must be installed because `build.zig` links `dbus-1`.
- macOS: the build links `Foundation`, `CoreBluetooth`, `IOBluetooth`, and `IOKit`.

## Setup

The build expects the full upstream `SimpleBLE` repository to exist at `deps/simpleble`. Cloning only headers or a prebuilt archive is not enough for static linking here, because `build.zig` compiles the upstream sources directly.

Clone the dependency into place:

```sh
git clone https://github.com/simpleble/simpleble.git deps/simpleble
```

Then run CMake once so the generated export headers exist under `deps/simpleble/simplecble/build/...`:

```sh
cmake -S deps/simpleble/simplecble -B deps/simpleble/simplecble/build
```

Those generated headers are required because the upstream public headers include:

- `simplecble/export.h`
- `simpleble/export.h`

## Build

Build the static library and example:

```sh
zig build
```

Outputs:

- `zig-out/lib/libsimpleble.a`
- `zig-out/bin/connect`

Run the example:

```sh
zig build run
```

The example grabs adapter `0`, scans for 4 seconds, and prints the discovered device addresses.

## Example usage

The example in [examples/connect.zig](/Users/amoghyermalkar/research/zig-bluetooth/examples/connect.zig) shows the intended usage pattern:

```zig
const sble = @cImport({
    @cInclude("simplecble/simplecble.h");
});
```

Then it:

- gets the first Bluetooth adapter
- starts a scan
- reads scan results
- prints each peripheral address

## Using this in your own Zig code

The current interface is the upstream C API from `SimpleCBLE`, imported with `@cImport`. There is no Zig wrapper layer in this repository yet.

If you want to follow the same approach in your own executable, the important parts are:

- link against the static library produced by this build
- make the `simplecble` headers available to the translation unit
- use `@cImport` on `simplecble/simplecble.h`

The example is the best reference for the call pattern, and [build.zig](/Users/amoghyermalkar/research/zig-bluetooth/build.zig) is the reference for required include paths and platform-specific linkage.
