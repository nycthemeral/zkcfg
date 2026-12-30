const std = @import("std");

pub const WriteFileOptions = std.Io.Dir.WriteFileOptions;
pub const CreateFileOptions = std.Io.Dir.CreateFileOptions;

pub const WriteFileFlags = struct {
    pub const overwrite: CreateFileOptions = CreateFileOptions{
        .truncate = true,
        .exclusive = false,
    };
    pub const exclusive: CreateFileOptions = CreateFileOptions{
        .truncate = false,
        .exclusive = true,
    };
};
