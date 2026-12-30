pub const Frontmatter = opaque {
    pub const Syntax = struct {
        pub const indicator = struct {
            pub const openingIndicator = struct {
                pub const first: u8 = '=';
                pub const second: u8 = '=';
                pub const third: u8 = '=';
            };
            pub const closingIndicator = struct {
                pub const first: u8 = '=';
                pub const second: u8 = '=';
                pub const third: u8 = '=';
            };
        };
        pub const keyValuePair = struct {
            pub const separator = struct {
                pub const colon: u8 = ':';
                pub const space: u8 = ' ';
            };
        };
    };

    pub const Content = struct {
        pub const requiresContent = true;
        pub const allowsEmptyContent = false;
    };

    pub const Rules = struct {
        pub const prohibitsLeadingWhitespace = true;
        pub const beginsDocument = true;
        pub const endsDocument = true;
        pub const prohibitsFrontmatterAfterFirstLine = true;
        pub const prohibitsContentOnSameLineAsIndicators = true;
        pub const prohibitsEmptyKey = true;
        pub const prohibitsEmptyValue = true;
        pub const prohibitsDuplicateKeys = true;
    };

    pub const Alarms = struct {
        pub const Alarm0001 = struct {
            pub const id = 1;
            pub const condition = "Document line not beginning at column 0";
            pub const cause = "A document line begins with one or more space or tab characters.";
        };
        pub const Alarm0011 = struct {
            pub const id = 11;
            pub const condition = "Frontmatter block fence not beginning on the first line of a " ++
                "document";
            pub const cause = "Document content precedes a frontmatter block fence outside a " ++
                "flow block fence.";
        };
        pub const Alarm0012 = struct {
            pub const id = 12;
            pub const condition = "Frontmatter block fence preceded by blank line at start of " ++
                "document";
            pub const cause = "A blank line precedes a frontmatter block fence at the start of " ++
                "a document.";
        };
        pub const Alarm0013 = struct {
            pub const id = 13;
            pub const condition = "More than one frontmatter block fence per document";
            pub const cause = "Multiple frontmatter block fences appear outside a flow block " ++
                "fence.";
        };
        pub const Alarm0016 = struct {
            pub const id = 16;
            pub const condition = "Empty frontmatter block fence with zero interior lines";
            pub const cause = "The closing fence indicator immediately follows the opening " ++
                "fence indicator line.";
        };
        pub const Alarm0017 = struct {
            pub const id = 17;
            pub const condition = "Empty frontmatter block fence containing only blank lines";
            pub const cause = "A frontmatter block fence contains only blank lines between its " ++
                "fence indicators.";
        };
        pub const Alarm0018 = struct {
            pub const id = 18;
            pub const condition = "Space within or following closing frontmatter block fence";
            pub const cause = "One or more space characters appear within or after the closing " ++
                "fence indicator.";
        };
        pub const Alarm0019 = struct {
            pub const id = 19;
            pub const condition = "Tab within or following closing frontmatter block fence";
            pub const cause = "One or more tab characters appear within or after the closing " ++
                "fence indicator.";
        };
        pub const Alarm0020 = struct {
            pub const id = 20;
            pub const condition = "Content within closing frontmatter block fence, or content or " ++
                "blank line following it";
            pub const cause = "Characters appear within or after the closing fence indicator, or " ++
                "line endings follow it.";
        };
        pub const Alarm0021 = struct {
            pub const id = 21;
            pub const condition = "Space within or following opening frontmatter block fence";
            pub const cause = "One or more space characters appear within or after the opening " ++
                "fence indicator.";
        };
        pub const Alarm0022 = struct {
            pub const id = 22;
            pub const condition = "Tab within or following opening frontmatter block fence";
            pub const cause = "One or more tab characters appear within or after the opening " ++
                "fence indicator.";
        };
        pub const Alarm0023 = struct {
            pub const id = 23;
            pub const condition = "Content within or following opening frontmatter block fence";
            pub const cause = "Content characters appear within or after the opening fence " ++
                "indicator.";
        };
        pub const Alarm0024 = struct {
            pub const id = 24;
            pub const condition = "Unclosed frontmatter block fence at end of document";
            pub const cause = "The document reaches end of file before the frontmatter block " ++
                "fence is closed.";
        };
        pub const Alarm0025 = struct {
            pub const id = 25;
            pub const condition = "Frontmatter line missing separator";
            pub const cause = "A nonblank line inside frontmatter contains no colon followed by a space.";
        };
        pub const Alarm0026 = struct {
            pub const id = 26;
            pub const condition = "Frontmatter empty key identifier";
            pub const cause = "A colon followed by a space appears with no preceding key " ++
                "identifier content.";
        };
        pub const Alarm0027 = struct {
            pub const id = 27;
            pub const condition = "Incomplete opening frontmatter block fence indicator";
            pub const cause = "An opening fence indicator contains fewer than three '=' characters.";
        };
        pub const Alarm0028 = struct {
            pub const id = 28;
            pub const condition = "Incomplete closing frontmatter block fence indicator";
            pub const cause = "A closing fence indicator contains fewer than three '=' characters.";
        };
        pub const Alarm0029 = struct {
            pub const id = 29;
            pub const condition = "Frontmatter with an empty value";
            pub const cause = "A frontmatter key-value pair contains no value content after the " ++
                "colon and space.";
        };
        pub const Alarm0030 = struct {
            pub const id = 30;
            pub const condition = "More than one key with the same identifier per frontmatter " ++
                "block fence";
            pub const cause = "More than one key shares the same identifier within the same " ++
                "frontmatter block.";
        };
    };
};
