const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const module = b.addModule("zkcfg", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const internalModule = b.createModule(.{
        .root_source_file = b.path("src/internal.zig"),
        .target = target,
        .optimize = optimize,
    });

    const moduleTests = b.addTest(.{
        .root_module = module,
    });
    const runModuleTests = b.addRunArtifact(moduleTests);

    const testImports = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("tests/test-imports.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "zkcfg", .module = internalModule }},
        }),
    });
    const runTestImports = b.addRunArtifact(testImports);

    const publicContractTests = b.addTest(.{
        .root_module = b.createModule(.{
            .root_source_file = b.path("tests/public-contract-test.zig"),
            .target = target,
            .optimize = optimize,
            .imports = &.{.{ .name = "zkcfg", .module = module }},
        }),
    });
    const runPublicContractTests = b.addRunArtifact(publicContractTests);

    const testStep = b.step("test", "Run tests");
    testStep.dependOn(&runModuleTests.step);
    testStep.dependOn(&runTestImports.step);
    testStep.dependOn(&runPublicContractTests.step);
}
