// https://github.com/KhronosGroup/SPIRV-Headers/blob/main/include/spirv/spir-v.xml
const std = @import("std");
pub const spv = @import("enums.zig");
pub const display = @import("display.zig");
pub const SpirVIns = @import("ins.zig").SpirVIns;

pub const SpirVError = error{ InvalidWC, WriteFailed, OutOfMemory };

pub const SpirVOp = struct {
    raw: RawSpirVOp,
    operands: std.ArrayList(u32),

    pub fn new(raw: RawSpirVOp, allocator: std.mem.Allocator) !SpirVOp {
        var l = try std.ArrayList(u32).initCapacity(allocator, @as(usize, raw.wc() - 1));

        try l.resize(allocator, raw.wc() - 1);

        return .{ .raw = raw, .operands = l };
    }

    pub fn feed(self: *SpirVOp, io: std.Io, file: std.Io.File, offset: usize) !void {
        if (self.raw.wc() == 1)
            return;

        _ = try file.readPositionalAll(io, std.mem.sliceAsBytes(self.operands.items), offset);
    }

    pub fn decode(self: *SpirVOp, types: *std.AutoHashMap(u32, spv.SpvConstType)) SpirVError!SpirVIns {
        switch (self.raw.opcode()) {
            .OpCapability => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                const capability: spv.SpvCapability = @fromBackingInt(self.operands.items[0]);

                return .{
                    .capability = capability,
                };
            },
            .OpLabel => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .label = self.operands.items[0],
                };
            },
            .OpTypeVector => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_vector = .{
                        .result_id = self.operands.items[0],
                        .component_type = self.operands.items[1],
                        .component_count = self.operands.items[2],
                    },
                };
            },
            .OpConstantTrue => {
                return SpirVIns{
                    .constant_true = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                    },
                };
            },
            .OpConstantFalse => {
                return SpirVIns{
                    .constant_false = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                    },
                };
            },
            .OpConstant => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                // TODO(Juanperias): What if type does not exists?
                const typ = types.get(self.operands.items[0]).?;
                const val: spv.SpvConstVal = get_constant_val(typ, self.operands.items, 2);

                return SpirVIns{
                    .constant = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .val = val,
                    },
                };
            },
            .OpSLessThan => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .sless_than = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpSelect => {
                if (self.raw.wc() < 6) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .select = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .condition = self.operands.items[2],
                        .obj_1 = self.operands.items[3],
                        .obj_2 = self.operands.items[4],
                    },
                };
            },
            .OpSNegate => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .snegate = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand = self.operands.items[2],
                    },
                };
            },
            .OpBitwiseXor => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .bitwise_xor = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpBitwiseOr => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .bitwise_or = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpFunctionParameter => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .function_parameter = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                    },
                };
            },
            .OpImageQueryLod => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .image_query_size_lod = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .image = self.operands.items[2],
                        .level_of_detail = self.operands.items[3],
                    },
                };
            },
            .OpSpecConstant => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const typ = types.get(self.operands.items[0]).?;
                const val: spv.SpvConstVal = get_constant_val(typ, self.operands.items, 2);

                return SpirVIns{
                    .spec_constant = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .value = val,
                    },
                };
            },
            .OpSpecConstantTrue => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .spec_constant_true = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                    },
                };
            },
            .OpSpecConstantFalse => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .spec_constant_false = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                    },
                };
            },
            .OpBitcast => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .bitcast = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand = self.operands.items[2],
                    },
                };
            },
            .OpImageQuerySize => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .image_query_size = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .image = self.operands.items[2],
                    },
                };
            },
            .OpReturnValue => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .return_value = self.operands.items[0],
                };
            },
            .OpLogicalAnd => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .logical_and = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpFAdd => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .fadd = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpLoad => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .load = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .pointer = self.operands.items[2],
                    },
                };
            },
            .OpTypeSampledImage => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_sampled_image = .{
                        .result_id = self.operands.items[0],
                        .image_type = self.operands.items[1],
                    },
                };
            },
            .OpTypeSampler => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_sampler = self.operands.items[0],
                };
            },
            .OpTypeImage => {
                if (self.raw.wc() < 9) {
                    return SpirVError.InvalidWC;
                }

                const access_qualifier: ?spv.SpvAccessQualifier = if (self.operands.items.len > 8) @fromBackingInt(self.operands.items[8]) else null;

                return SpirVIns{
                    .type_image = .{
                        .result_id = self.operands.items[0],
                        .sampled_type = self.operands.items[1],
                        .dim = @fromBackingInt(self.operands.items[2]),
                        .depth = self.operands.items[3],
                        .arrayed = self.operands.items[4],
                        .ms = self.operands.items[5],
                        .sampled = self.operands.items[6],
                        .image_format = @fromBackingInt(self.operands.items[7]),
                        .access_qualifier = access_qualifier,
                    },
                };
            },
            .OpTypeFunction => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const parameters: []const u32 = if (self.operands.items.len > 2) self.operands.items[2..] else &[_]u32{};

                return SpirVIns{
                    .type_function = .{
                        .result_id = self.operands.items[0],
                        .return_type = self.operands.items[1],
                        .parameters = parameters,
                    },
                };
            },
            .OpTypeFloat => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const fp_enconding: ?spv.SpvFpEncoding = if (self.operands.items.len > 2) @fromBackingInt(self.operands.items[2]) else null;
                const width = self.operands.items[1];
                const key = self.operands.items[0];

                switch (width) {
                    64 => {
                        try types.put(key, .float_f64);
                    },
                    16 => {
                        try types.put(key, .float_f16);
                    },
                    32 => {
                        try types.put(key, .float_f32);
                    },
                    else => |size| {
                        std.debug.print("Unk float size {}\n", .{size});
                        std.process.exit(1);
                    },
                }

                return SpirVIns{
                    .type_float = .{
                        .result_id = self.operands.items[0],
                        .width = self.operands.items[1],
                        .fp_enconding = fp_enconding,
                    },
                };
            },
            .OpCompositeConstruct => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const constituents: []const u32 = if (self.operands.items.len > 2) self.operands.items[2..] else &.{};

                return SpirVIns{
                    .composite_construct = .{ .result_type = self.operands.items[0], .result_id = self.operands.items[1], .constituents = constituents },
                };
            },
            .OpBranchConditional => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const weights: []const u32 = if (self.operands.items.len > 3) self.operands.items[3..] else &.{};

                return SpirVIns{
                    .branch_conditional = .{
                        .condition = self.operands.items[0],
                        .true_label = self.operands.items[1],
                        .false_label = self.operands.items[2],
                        .branch_weights = weights,
                    },
                };
            },
            .OpTypeStruct => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                const members: []const u32 = if (self.operands.items.len > 1) self.operands.items[1..] else &.{};

                return SpirVIns{
                    .type_struct = .{
                        .result_id = self.operands.items[0],
                        .members = members,
                    },
                };
            },
            .OpFOrdLessThan => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .ford_less_than = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpIEqual => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .iequal = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpCompositeExtract => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const indexes: []const u32 = if (self.operands.items.len > 3) self.operands.items[3..] else &.{};

                return SpirVIns{
                    .composite_extract = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .composite = self.operands.items[2],
                        .indexes = indexes,
                    },
                };
            },
            .OpVariable => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const init: ?u32 = if (self.operands.items.len > 3) self.operands.items[3] else null;

                return SpirVIns{
                    .variable = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .storage_class = @fromBackingInt(self.operands.items[2]),
                        .init = init,
                    },
                };
            },
            .OpTypePointer => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_pointer = .{
                        .result_id = self.operands.items[0],
                        .storage_class = @fromBackingInt(self.operands.items[1]),
                        .ty = self.operands.items[2],
                    },
                };
            },
            .OpTypeInt => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const width = self.operands.items[1];
                const signedness = self.operands.items[2];
                const key = self.operands.items[0];

                // TODO(Juanperias): better panic system!
                switch (width) {
                    64 => {
                        if (signedness == 0) {
                            try types.put(key, .int_u64);
                        } else {
                            try types.put(key, .int_i64);
                        }
                    },
                    16 => {
                        if (signedness == 0) {
                            try types.put(key, .int_u16);
                        } else {
                            try types.put(key, .int_i16);
                        }
                    },
                    8 => {
                        if (signedness == 0) {
                            try types.put(key, .int_u8);
                        } else {
                            try types.put(key, .int_i8);
                        }
                    },
                    32 => {
                        if (signedness == 0) {
                            try types.put(key, .int_u32);
                        } else {
                            try types.put(key, .int_i32);
                        }
                    },
                    else => |size| {
                        std.debug.print("Unk size {}\n", .{size});
                        std.process.exit(1);
                    },
                }

                return SpirVIns{
                    .type_int = .{ .result_id = key, .width = width, .signedness = signedness },
                };
            },
            .OpTypeVoid => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_void = self.operands.items[0],
                };
            },

            .OpTypeBool => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_bool = self.operands.items[0],
                };
            },

            .OpBranch => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .branch = self.operands.items[0],
                };
            },

            .OpAccessChain => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const indexes: []const u32 = if (self.operands.items.len > 3) self.operands.items[3..] else &.{};

                return SpirVIns{
                    .access_chain = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .base = self.operands.items[2],
                        .indexes = indexes,
                    },
                };
            },

            .OpLoopMerge => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const params: []const u32 = if (self.operands.items.len > 3) self.operands.items[3..] else &.{};

                return SpirVIns{
                    .loop_merge = .{
                        .merge_block = self.operands.items[0],
                        .continue_target = self.operands.items[1],
                        .loop_control = @fromBackingInt(self.operands.items[2]),
                        .loop_control_params = params,
                    },
                };
            },

            .OpMemoryModel => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const addr_model_word = self.operands.items[0];
                const memory_model_word = self.operands.items[1];

                const addr_model: spv.SpvAddressingModel = @fromBackingInt(addr_model_word);
                const memory_model: spv.SpvMemoryModel = @fromBackingInt(memory_model_word);

                return .{
                    .memory_model = .{
                        .addr = addr_model,
                        .mem = memory_model,
                    },
                };
            },
            .OpFunctionEnd => {
                if (self.raw.wc() < 1) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .function_end = {},
                };
            },
            .OpReturn => {
                if (self.raw.wc() < 1) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    ._return = {},
                };
            },
            .OpExtInstImport => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const id = self.operands.items[0];
                const raw = std.mem.sliceAsBytes(self.operands.items[1 .. self.raw.wc() - 2]);

                return .{
                    .ext_inst_import = .{
                        .result_id = id,
                        .name = raw[0..detect_spv_string_end(raw)],
                    },
                };
            },
            .OpSpecConstantComposite => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const constituents: []const u32 = if (self.operands.items.len > 2) self.operands.items[2..] else &.{};

                return SpirVIns{
                    .spec_constant_composite = .{ .result_type = self.operands.items[0], .result_id = self.operands.items[1], .constituents = constituents },
                };
            },
            .OpIAdd => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .iadd = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpSpecConstantOp => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const operands: []const u32 = if (self.operands.items.len > 3) self.operands.items[3..] else &.{};

                return SpirVIns{
                    .spec_constant_op = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .opcode = @fromBackingInt(@intCast(self.operands.items[2])),
                        .operands = operands,
                    },
                };
            },
            .OpExtInst => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                const operands: []const u32 = if (self.operands.items.len > 4) self.operands.items[4..] else &.{};

                return SpirVIns{
                    .ext_inst = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .set = self.operands.items[2],
                        .instruction = self.operands.items[3],
                        .operands = operands,
                    },
                };
            },
            .OpMemberName => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const raw = std.mem.sliceAsBytes(self.operands.items[2..]);

                return SpirVIns{
                    .member_name = .{
                        .type = self.operands.items[0],
                        .member = self.operands.items[1],
                        .name = raw[0..detect_spv_string_end(raw)],
                    },
                };
            },
            .OpExtension => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                const raw = std.mem.sliceAsBytes(self.operands.items[0..]);

                return SpirVIns{ .extension = raw[0..detect_spv_string_end(raw)] };
            },
            .OpEntryPoint => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                // WAIT!!!!!!!! MAGIC NUMBER DETECTED!!!!!!!!!!!!!!! THE 2 IS BECAUSE DE STRING STARTS AT POSITION 2
                const name_len = detect_spv_string_end_operands(self.operands.items[2..]);
                const name_end = name_len + 2;

                const name = std.mem.sliceAsBytes(self.operands.items[2..name_end]);

                const interfaces = if (name_end + 1 >= self.operands.items.len) &.{} else self.operands.items[name_end + 1 ..];

                return SpirVIns{
                    .entry_point = .{
                        .execution_model = @fromBackingInt(self.operands.items[0]),
                        .entry_point = self.operands.items[1],
                        .name = name,
                        .interfaces = interfaces,
                    },
                };
            },
            .OpFunction => {
                if (self.raw.wc() < 5) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .function = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .function_control = @fromBackingInt(self.operands.items[2]),
                        .function_type = self.operands.items[3],
                    },
                };
            },
            .OpSource => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const source_language: spv.SpvSourceLanguage = @fromBackingInt(self.operands.items[0]);
                const version = self.operands.items[1];

                return .{
                    .source = .{
                        .source_lang = source_language,
                        .version = version,
                    },
                };
            },
            .OpConstantComposite => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const constituents = if (self.operands.items.len > 2) self.operands.items[2..] else &.{};

                return SpirVIns{
                    .constant_composite = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .constituents = constituents,
                    },
                };
            },
            .OpSourceExtension => {
                if (self.raw.wc() < 2) {
                    return SpirVError.InvalidWC;
                }

                const raw = std.mem.sliceAsBytes(self.operands.items[0 .. self.raw.wc() - 1]);

                return .{
                    .source_extension = raw[0..detect_spv_string_end(raw)],
                };
            },
            .OpStore => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .store = .{
                        .pointer = self.operands.items[0],
                        .object = self.operands.items[1],
                    },
                };
            },
            .OpName => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const raw = std.mem.sliceAsBytes(self.operands.items[1 .. self.raw.wc() - 1]);

                return .{
                    .name = .{ .id_target = self.operands.items[0], .name = raw[0..detect_spv_string_end(raw)] },
                };
            },
            .OpTypeArray => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .type_array = .{
                        .result_id = self.operands.items[0],
                        .element_type = self.operands.items[1],
                        .length = self.operands.items[2],
                    },
                };
            },
            .OpFunctionCall => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const args: []const u32 = if (self.operands.items.len > 3) self.operands.items[3..] else &.{};

                return SpirVIns{
                    .function_call = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .function = self.operands.items[2],
                        .args = args,
                    },
                };
            },
            .OpMemberDecorate => {
                if (self.raw.wc() < 4) {
                    return SpirVError.InvalidWC;
                }

                const decoration: spv.SpvDecoration = @fromBackingInt(self.operands.items[2]);

                return SpirVIns{
                    .member_decorate = .{ .structure_type = self.operands.items[0], .member = self.operands.items[1], .decoration = decoration, .extra_operand = get_extra_operand(decoration, self.operands.items, 3) },
                };
            },
            .OpDecorate => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                // NOTE: This behavior is used in other op so this should be in a function or something like that
                const decoration: spv.SpvDecoration = @fromBackingInt(self.operands.items[1]);

                return .{
                    .decoration = .{
                        .id_target = self.operands.items[0],
                        .decoration = decoration,
                        .extra_operand = get_extra_operand(decoration, self.operands.items, 2),
                    },
                };
            },
            .OpFMul => {
                return SpirVIns{
                    .fmul = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                        .operand_1 = self.operands.items[2],
                        .operand_2 = self.operands.items[3],
                    },
                };
            },
            .OpConstantNull => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                return SpirVIns{
                    .constant_null = .{
                        .result_type = self.operands.items[0],
                        .result_id = self.operands.items[1],
                    },
                };
            },
            .OpExecutionMode => {
                if (self.raw.wc() < 3) {
                    return SpirVError.InvalidWC;
                }

                const literals: []const u32 = if (self.operands.items.len > 2) self.operands.items[2..] else &.{};

                return SpirVIns{
                    .execution_mode = .{
                        .entry_point = self.operands.items[0],
                        .mode = @fromBackingInt(self.operands.items[1]),
                        .literals = literals,
                    },
                };
            },
            else => {
                return .{
                    ._unk = self.raw.opcode(),
                };
            },
        }
    }

    pub fn deinit(self: *SpirVOp, allocator: std.mem.Allocator) void {
        self.operands.deinit(allocator);
    }
};

pub const RawSpirVOp = extern struct {
    op: u32,

    pub fn wc(self: *const RawSpirVOp) u16 {
        return @intCast((self.op >> 16) & 0xffff);
    }

    pub fn opcode(self: *const RawSpirVOp) spv.SpvOpCode {
        return @fromBackingInt(@intCast(self.op & 0xffff));
    }
};

pub const SpirVHeader = extern struct {
    magic_number: u32,
    version: u32,
    gen_magic_number: u32,
    bound: u32,
    _reserved: u32,

    pub fn is_valid(self: *const SpirVHeader) bool {
        return self.magic_number == 0x07230203;
    }

    pub fn tool_id_string(self: *const SpirVHeader) []const u8 {
        return switch (self.tool_id()) {
            0 => "Khronos",
            1 => "LunarG",
            2 => "Valve",
            3 => "Codeplay",
            4 => "NVIDIA",
            5 => "ARM",
            6 => "Khronos LLVM/SPIR-V Translator",
            7 => "Khronos SPIR-V Tools Assembler",
            8 => "Khronos Glslang Reference Front End",
            9 => "Qualcomm",
            10 => "AMD",
            11 => "Intel",
            12 => "Imagination",
            13 => "Google Shaderc over Glslang",
            14 => "Google spiregg",
            15 => "Google rspirv",
            16 => "X-LEGEND Mesa3D GLSL-IR/SPIR-V Translator",
            17 => "Khronos SPIR-V Tools Linker",
            18 => "Wine VKD3D Shader Compiler",
            19 => "Tellusim Clay Shader Compiler",
            20 => "W3C WebGPU Group WHLSL Shader Translator",
            21 => "Google Clspv",
            22 => "LLVM MLIR SPIR-V Serializer",
            23 => "Google Tint Compiler",
            24 => "Google ANGLE Shader Compiler",
            25 => "Netease Games Messiah Shader Compiler",
            26 => "Xenia Xenia Emulator Microcode Translator",
            27 => "Embark Studios Rust GPU Compiler Backend",
            28 => "gfx-rs community Naga",
            29 => "Mikkosoft Productions MSP Shader Compiler",
            30 => "SpvGenTwo community SpvGenTwo SPIR-V IR Tools",
            31 => "Google Skia SkSL",
            32 => "TornadoVM Beehive SPIRV Toolkit",
            33 => "DragonJoker ShaderWriter",
            34 => "Rayan Hatout SPIRVSmith",
            35 => "Saarland University Shady",
            36 => "Taichi Graphics Taichi",
            37 => "heroseh Hero C Compiler",
            38 => "Meta SparkSL",
            39 => "SirLynix Nazara ShaderLang Compiler",
            40 => "Khronos Slang Compiler",
            41 => "Zig Software Foundation Zig Compiler",
            42 => "Rendong Liang spq",
            43 => "LLVM LLVM SPIR-V Backend",
            44 => "Robert Konrad Kongruent",
            45 => "Kitsunebi Games Nuvk SPIR-V Emitter and DLSL compiler",
            46 => "Nintendo",
            47 => "ARM",
            48 => "Goopax",
            49 => "Icyllis Milica Arc3D Shader Compiler",
            50 => "Isochron Pred",
            51 => "apilatosba Apila Jai Compiler",
            else => "??",
        };
    }

    pub fn tool_id(self: *const SpirVHeader) u16 {
        return @intCast((self.gen_magic_number >> 16) & 0xffff);
    }

    pub fn tool_version(self: *const SpirVHeader) u16 {
        return @intCast(self.gen_magic_number & 0xffff);
    }

    pub fn major(self: *const SpirVHeader) u8 {
        return @intCast((self.version >> 16) & 0xff);
    }

    pub fn minor(self: *const SpirVHeader) u8 {
        return @intCast((self.version >> 8) & 0xff);
    }
};

pub fn detect_spv_string_end_operands(spv_operands: []const u32) usize {
    var end: usize = 0;

    for (spv_operands) |spv_operand| {
        const m: []const u8 = std.mem.asBytes(&spv_operand);

        if (m[0] == 0 and m[1] == 0 and m[2] == 0 and m[3] == 0) {
            break;
        } else if (m[0] == 0 or m[1] == 0 or m[2] == 0 or m[3] == 0) {
            end += 1;
            break;
        }

        end += 1;
    }

    return end;
}

pub fn get_extra_operand(decoration: spv.SpvDecoration, operands: []u32, offset: usize) spv.DecorationExtraOperand {
    var extra_op: spv.DecorationExtraOperand = undefined;

    switch (decoration) {
        .BuiltIn => {
            extra_op = spv.DecorationExtraOperand{
                .build_in = @fromBackingInt(operands[offset]),
            };
        },
        .SpecId, .ArrayStride, .MatrixStride, .UniformId, .Stream, .Location, .Component, .Index, .Binding, .DescriptorSet, .Offset, .XfbBuffer, .XfbStride => {
            extra_op = spv.DecorationExtraOperand{
                .literal = operands[offset],
            };
        },
        else => {
            extra_op = spv.DecorationExtraOperand{
                .none = {},
            };
        },
    }

    return extra_op;
}

pub fn get_constant_val(typ: spv.SpvConstType, operands: []const u32, off: usize) spv.SpvConstVal {
    var val: spv.SpvConstVal = undefined;

    switch (typ) {
        .int_u8 => {
            val = .{
                .int_u8 = @intCast(operands[off]),
            };
        },
        .int_i8 => {
            const tmp: i32 = @bitCast(operands[off]);

            val = .{
                .int_i8 = @intCast(tmp),
            };
        },

        .int_u16 => {
            val = .{
                .int_u16 = @intCast(operands[off]),
            };
        },
        .int_i16 => {
            const tmp: i32 = @bitCast(operands[off]);

            val = .{
                .int_i16 = @intCast(tmp),
            };
        },

        .float_f16 => {
            const tmp: f32 = @bitCast(operands[off]);

            val = .{
                .float_f16 = @floatCast(tmp),
            };
        },

        .int_u32 => {
            val = .{
                .int_u32 = operands[off],
            };
        },

        .int_i32 => {
            val = .{
                .int_i32 = @bitCast(operands[off]),
            };
        },

        .float_f32 => {
            val = .{
                .float_f32 = @bitCast(operands[off]),
            };
        },

        .int_u64 => {
            // LE-ASYCS: Little Endian As You Can See
            const lo: u64 = operands[off];
            const hi: u64 = operands[off + 1];

            val = .{ .int_u64 = (hi << 32) | lo };
        },

        .int_i64 => {
            const lo: u64 = operands[off];
            const hi: u64 = operands[off + 1];

            val = .{ .int_i64 = @bitCast((hi << 32) | lo) };
        },

        .float_f64 => {
            const lo: u64 = operands[off];
            const hi: u64 = operands[off + 1];

            val = .{ .float_f64 = @bitCast((hi << 32) | lo) };
        },
    }

    return val;
}

pub fn detect_spv_string_end(spv_str: []const u8) usize {
    var end: usize = 0;

    for (spv_str) |m| {
        if (m == 0) {
            break;
        }

        end += 1;
    }

    return end;
}
