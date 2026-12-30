const std = @import("std");
const parserTypes = @import("../types/parser-types.zig");
const frontmatterTypes = @import("../types/frontmatter-types.zig");
const frontmatter = @import("../records/frontmatter.zig");
const alarmRecord = @import("../records/alarm.zig");

pub fn collectAlarms(
    allocator: std.mem.Allocator,
    recognizedFrontmatter: frontmatter.Record,
) !alarmRecord.List {
    var collectedAlarms: alarmRecord.List = recognizedFrontmatter.alarms;

    for (recognizedFrontmatter.leadingWhitespace.items) |leadingWhitespaceEntry| {
        for (leadingWhitespaceEntry.alarms0001.items) |alarm0001| {
            try collectedAlarms.append(
                allocator,
                alarmRecord.Record{
                    .id = frontmatterTypes.Frontmatter.Alarms.Alarm0001.id,
                    .location = parserTypes.ContentLocation{
                        .beginning = alarm0001.alarmPosition,
                        .end = alarm0001.alarmPosition,
                    },
                    .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0001.condition,
                    .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0001.cause,
                },
            );
        }
    }

    for (recognizedFrontmatter.precedingContent.items) |precedingContentEntry| {
        for (precedingContentEntry.alarms0011.items) |alarm0011| {
            try collectedAlarms.append(
                allocator,
                alarmRecord.Record{
                    .id = frontmatterTypes.Frontmatter.Alarms.Alarm0011.id,
                    .location = parserTypes.ContentLocation{
                        .beginning = alarm0011.alarmPosition,
                        .end = alarm0011.alarmPosition,
                    },
                    .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0011.condition,
                    .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0011.cause,
                },
            );
        }
    }

    for (recognizedFrontmatter.precedingLineEndings.items) |precedingLineEndingEntry| {
        for (precedingLineEndingEntry.alarms0012.items) |alarm0012| {
            try collectedAlarms.append(
                allocator,
                alarmRecord.Record{
                    .id = frontmatterTypes.Frontmatter.Alarms.Alarm0012.id,
                    .location = parserTypes.ContentLocation{
                        .beginning = alarm0012.alarmPosition,
                        .end = alarm0012.alarmPosition,
                    },
                    .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0012.condition,
                    .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0012.cause,
                },
            );
        }
    }

    for (recognizedFrontmatter.postContent.items) |postContentEntry| {
        for (postContentEntry.alarms0020.items) |alarm0020| {
            try collectedAlarms.append(
                allocator,
                alarmRecord.Record{
                    .id = frontmatterTypes.Frontmatter.Alarms.Alarm0020.id,
                    .location = parserTypes.ContentLocation{
                        .beginning = alarm0020.alarmPosition,
                        .end = alarm0020.alarmPosition,
                    },
                    .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0020.condition,
                    .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0020.cause,
                },
            );
        }
    }

    for (recognizedFrontmatter.postLineEndings.items) |postLineEndingEntry| {
        for (postLineEndingEntry.alarms0020.items) |alarm0020| {
            try collectedAlarms.append(
                allocator,
                alarmRecord.Record{
                    .id = frontmatterTypes.Frontmatter.Alarms.Alarm0020.id,
                    .location = parserTypes.ContentLocation{
                        .beginning = alarm0020.alarmPosition,
                        .end = alarm0020.alarmPosition,
                    },
                    .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0020.condition,
                    .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0020.cause,
                },
            );
        }
    }

    for (recognizedFrontmatter.alarms0013.items) |alarm0013| {
        try collectedAlarms.append(
            allocator,
            alarmRecord.Record{
                .id = frontmatterTypes.Frontmatter.Alarms.Alarm0013.id,
                .location = parserTypes.ContentLocation{
                    .beginning = alarm0013.alarmPosition,
                    .end = alarm0013.alarmPosition,
                },
                .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0013.condition,
                .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0013.cause,
            },
        );
    }

    for (recognizedFrontmatter.alarms0016.items) |alarm0016| {
        try collectedAlarms.append(
            allocator,
            alarmRecord.Record{
                .id = frontmatterTypes.Frontmatter.Alarms.Alarm0016.id,
                .location = parserTypes.ContentLocation{
                    .beginning = alarm0016.alarmPosition,
                    .end = alarm0016.alarmPosition,
                },
                .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0016.condition,
                .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0016.cause,
            },
        );
    }

    for (recognizedFrontmatter.alarms0017.items) |alarm0017| {
        try collectedAlarms.append(
            allocator,
            alarmRecord.Record{
                .id = frontmatterTypes.Frontmatter.Alarms.Alarm0017.id,
                .location = alarm0017.alarmLocation,
                .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0017.condition,
                .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0017.cause,
            },
        );
    }

    for (recognizedFrontmatter.alarms0024.items) |alarm0024| {
        try collectedAlarms.append(
            allocator,
            alarmRecord.Record{
                .id = frontmatterTypes.Frontmatter.Alarms.Alarm0024.id,
                .location = parserTypes.ContentLocation{
                    .beginning = alarm0024.alarmPosition,
                    .end = alarm0024.alarmPosition,
                },
                .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0024.condition,
                .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0024.cause,
            },
        );
    }

    for (recognizedFrontmatter.alarms0030.items) |alarm0030| {
        try collectedAlarms.append(
            allocator,
            alarmRecord.Record{
                .id = frontmatterTypes.Frontmatter.Alarms.Alarm0030.id,
                .location = parserTypes.ContentLocation{
                    .beginning = alarm0030.alarmPosition,
                    .end = alarm0030.alarmPosition,
                },
                .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0030.condition,
                .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0030.cause,
            },
        );
    }

    for (recognizedFrontmatter.slots.items) |frontmatterSlot| {
        if (frontmatterSlot.openingIndicator) |openingIndicator| {
            for (openingIndicator.alarms0021.items) |alarm0021| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0021.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0021.alarmPosition,
                            .end = alarm0021.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0021.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0021.cause,
                    },
                );
            }

            for (openingIndicator.alarms0022.items) |alarm0022| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0022.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0022.alarmPosition,
                            .end = alarm0022.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0022.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0022.cause,
                    },
                );
            }

            for (openingIndicator.alarms0023.items) |alarm0023| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0023.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0023.alarmPosition,
                            .end = alarm0023.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0023.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0023.cause,
                    },
                );
            }

            for (openingIndicator.alarms0027.items) |alarm0027| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0027.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0027.alarmPosition,
                            .end = alarm0027.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0027.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0027.cause,
                    },
                );
            }
        }

        if (frontmatterSlot.keyValuePair) |keyValuePair| {
            for (keyValuePair.alarms0025.items) |alarm0025| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0025.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0025.alarmPosition,
                            .end = alarm0025.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0025.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0025.cause,
                    },
                );
            }

            for (keyValuePair.alarms0026.items) |alarm0026| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0026.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0026.alarmPosition,
                            .end = alarm0026.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0026.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0026.cause,
                    },
                );
            }

            for (keyValuePair.alarms0029.items) |alarm0029| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0029.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0029.alarmPosition,
                            .end = alarm0029.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0029.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0029.cause,
                    },
                );
            }
        }

        if (frontmatterSlot.closingIndicator) |closingIndicator| {
            for (closingIndicator.alarms0018.items) |alarm0018| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0018.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0018.alarmPosition,
                            .end = alarm0018.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0018.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0018.cause,
                    },
                );
            }

            for (closingIndicator.alarms0019.items) |alarm0019| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0019.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0019.alarmPosition,
                            .end = alarm0019.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0019.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0019.cause,
                    },
                );
            }

            for (closingIndicator.alarms0020.items) |alarm0020| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0020.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0020.alarmPosition,
                            .end = alarm0020.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0020.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0020.cause,
                    },
                );
            }

            for (closingIndicator.alarms0028.items) |alarm0028| {
                try collectedAlarms.append(
                    allocator,
                    alarmRecord.Record{
                        .id = frontmatterTypes.Frontmatter.Alarms.Alarm0028.id,
                        .location = parserTypes.ContentLocation{
                            .beginning = alarm0028.alarmPosition,
                            .end = alarm0028.alarmPosition,
                        },
                        .condition = frontmatterTypes.Frontmatter.Alarms.Alarm0028.condition,
                        .cause = frontmatterTypes.Frontmatter.Alarms.Alarm0028.cause,
                    },
                );
            }
        }
    }

    return collectedAlarms;
}
