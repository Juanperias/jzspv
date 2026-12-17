const std = @import("std");
const spirv = @import("root.zig");
const spv = spirv.spv;

pub const DisplayCtx = struct {
    symbols: std.AutoHashMap(u32, []const u8),

    pub fn init(allocator: std.mem.Allocator) DisplayCtx {
        return .{
            .symbols = std.AutoHashMap(u32, []const u8).init(allocator),
        };
    }

    // TODO!
    // pub fn feed() {}

    pub fn print(self: *DisplayCtx, ins: spirv.SpirVIns, writer: *std.Io.Writer) !void {
        _ = self;
        try writer.writeByte('\t');

        switch (ins) {
            .capability => |cap| {
                try writer.print("OpCapability {s}\n", .{@tagName(cap)});
            },
            .memory_model => |mem| {
                try writer.print("OpMemoryModel {s} {s}\n", .{ @tagName(mem.addr), @tagName(mem.mem) });
            },
            .bitcast => |bitcast| {
                try writer.print("%{} = OpBitcast %{} %{}\n", .{ bitcast.result_id, bitcast.result_type, bitcast.operand });
            },
            .image_query_size => |img| {
                try writer.print("%{} = OpImageQuerySize %{} %{}\n", .{ img.result_id, img.result_type, img.image });
            },
            .return_value => |ret| {
                try writer.print("OpReturnValue %{}\n", .{ret});
            },
            .label => |label| {
                try writer.print("%{} = OpLabel\n", .{label});
            },
            .image_query_size_lod => |lod| {
                try writer.print("%{} = OpImageQuerySizeLod %{} %{} %{}\n", .{ lod.result_id, lod.result_type, lod.image, lod.level_of_detail });
            },
            .sless_than => |sless| {
                try writer.print("%{} = OpSLessThan %{} %{} %{}\n", .{ sless.result_id, sless.result_type, sless.operand_1, sless.operand_2 });
            },
            .ford_less_than => |ford_less| {
                try writer.print("%{} = OpFOrdLessThan %{} %{} %{}", .{ ford_less.result_id, ford_less.result_type, ford_less.operand_1, ford_less.operand_2 });
            },
            .type_void => |v| {
                try writer.print("%{} = OpTypeVoid\n", .{v});
            },
            .constant_composite => |composite| {
                try writer.print("%{} = OpConstantComposite %{}", .{ composite.result_id, composite.result_type });

                for (composite.constituents) |constituent| {
                    try writer.print(" %{}", .{constituent});
                }

                try writer.print("\n", .{});
            },
            .select => |select| {
                try writer.print("%{} = OpSelect %{} %{} %{} %{}\n", .{ select.result_id, select.result_type, select.condition, select.obj_1, select.obj_2 });
            },
            .type_sampled_image => |sampled| {
                try writer.print("%{} = OpTypeSampledImage %{}\n", .{ sampled.result_id, sampled.image_type });
            },
            .function_call => |func| {
                try writer.print("%{} = OpFunctionCall %{} %{}", .{ func.result_id, func.result_type, func.function });

                for (func.args) |arg| {
                    try writer.print(" %{}", .{arg});
                }

                try writer.print("\n", .{});
            },
            .logical_and => |log| {
                try writer.print("%{} = OpLogicalAnd %{} %{} %{}\n", .{ log.result_id, log.result_type, log.operand_1, log.operand_2 });
            },
            .bitwise_xor => |xor| {
                try writer.print("%{} = OpBitwiseXor %{} %{} %{}\n", .{ xor.result_id, xor.result_type, xor.operand_1, xor.operand_2 });
            },
            .bitwise_or => |bit_or| {
                try writer.print("%{} = OpBitwiseOr %{} %{} %{}\n", .{ bit_or.result_id, bit_or.result_type, bit_or.operand_1, bit_or.operand_2 });
            },
            .type_sampler => |sampler| {
                try writer.print("%{} = OpTypeSampler\n", .{sampler});
            },
            .function_parameter => |param| {
                try writer.print("%{} = OpFunctionParameter %{}\n", .{ param.result_id, param.result_type });
            },
            .type_image => |img| {
                try writer.print("%{} = OpTypeImage %{} {s} {} {} {} {} {s}", .{
                    img.result_id,
                    img.sampled_type,
                    @tagName(img.dim)[3..],
                    img.depth,
                    img.arrayed,
                    img.ms,
                    img.sampled,
                    @tagName(img.image_format),
                });

                if (img.access_qualifier) |aq| {
                    try writer.print(" {s}", .{@tagName(aq)});
                }

                try writer.print("\n", .{});
            },
            .snegate => |negate| {
                try writer.print("%{} = OpSNegate %{} %{}\n", .{ negate.result_id, negate.result_type, negate.operand });
            },
            .type_bool => |v| {
                try writer.print("%{} = OpTypeBool\n", .{v});
            },
            .branch => |target| {
                try writer.print("OpBranch %{}\n", .{target});
            },
            .type_struct => |ty_struct| {
                try writer.print("%{} = OpTypeStruct", .{ty_struct.result_id});

                for (ty_struct.members) |member| {
                    try writer.print(" %{}", .{member});
                }

                try writer.print("\n", .{});
            },
            .access_chain => |ac| {
                try writer.print("%{} = OpAccessChain %{} %{}", .{ ac.result_id, ac.result_type, ac.base });

                for (ac.indexes) |idx| {
                    try writer.print(" %{}", .{idx});
                }

                try writer.print("\n", .{});
            },
            .fadd => |fadd| {
                try writer.print("%{} = OpFAdd %{} %{} %{}\n", .{ fadd.result_id, fadd.result_type, fadd.operand_1, fadd.operand_2 });
            },
            .member_name => |member| {
                try writer.print("OpMemberName %{} {} \"{s}\"\n", .{ member.type, member.member, member.name });
            },
            .constant_true => |con| {
                try writer.print("%{} = OpConstantTrue %{}\n", .{ con.result_id, con.result_type });
            },
            .constant_false => |con| {
                try writer.print("%{} = OpConstantFalse %{}\n", .{ con.result_id, con.result_type });
            },
            .loop_merge => |lm| {
                try writer.print("OpLoopMerge %{} %{} {f}", .{ lm.merge_block, lm.continue_target, lm.loop_control });

                for (lm.loop_control_params) |param| {
                    try writer.print(" {}", .{param});
                }

                try writer.print("\n", .{});
            },
            .fmul => |fmul| {
                try writer.print("%{} = OpFMul %{} %{} %{}\n", .{ fmul.result_id, fmul.result_type, fmul.operand_1, fmul.operand_2 });
            },
            .function => |func| {
                try writer.print("%{} = OpFunction %{} {s} %{}\n", .{ func.result_id, func.result_type, @tagName(func.function_control), func.function_type });
            },
            .constant => |con| {
                try writer.print("%{} = OpConstant %{}", .{ con.result_id, con.result_type });

                switch (con.val) {
                    inline else => |val| try writer.print(" {}\n", .{val}),
                }
            },
            .spec_constant => |spec| {
                try writer.print("%{} = OpSpecConstant %{}", .{ spec.result_id, spec.result_type });

                switch (spec.value) {
                    inline else => |val| try writer.print(" {}\n", .{val}),
                }
            },
            .branch_conditional => |cond| {
                try writer.print("OpBranchConditional %{} %{} %{}", .{ cond.condition, cond.true_label, cond.false_label });

                for (cond.branch_weights) |weights| {
                    try writer.print(" {}", .{weights});
                }

                try writer.print("\n", .{});
            },
            .spec_constant_false => |spec| {
                try writer.print("%{} = OpSpecConstantFalse %{}\n", .{ spec.result_id, spec.result_type });
            },
            .spec_constant_true => |spec| {
                try writer.print("%{} = OpSpecConstantTrue %{}\n", .{ spec.result_id, spec.result_type });
            },
            .spec_constant_composite => |spec| {
                try writer.print("%{} = OpSpecConstantComposite %{}", .{ spec.result_id, spec.result_type });

                for (spec.constituents) |constituent| {
                    try writer.print(" %{}", .{constituent});
                }

                try writer.print("\n", .{});
            },
            .iadd => |iadd| {
                try writer.print("%{} = OpIAdd %{} %{} %{}\n", .{ iadd.result_id, iadd.result_type, iadd.operand_1, iadd.operand_2 });
            },
            .iequal => |iequal| {
                try writer.print("%{} = OpIEqual %{} %{} %{}\n", .{ iequal.result_id, iequal.result_type, iequal.operand_1, iequal.operand_2 });
            },
            .spec_constant_op => |spec| {
                const opcode_name = @tagName(spec.opcode);

                try writer.print("%{} = OpSpecConstantOp %{} {s}", .{ spec.result_id, spec.result_type, opcode_name[2..] });

                for (spec.operands) |operand| {
                    try writer.print(" %{}", .{operand});
                }

                try writer.print("\n", .{});
            },
            .composite_construct => |composite| {
                try writer.print("%{} = OpCompositeConstruct %{}", .{ composite.result_id, composite.result_type });

                for (composite.constituents) |constituent| {
                    try writer.print(" %{}", .{constituent});
                }

                try writer.print("\n", .{});
            },
            .load => |l| {
                try writer.print("%{} = OpLoad %{} %{}\n", .{ l.result_id, l.result_type, l.pointer });
            },
            .type_function => |f| {
                try writer.print("%{} = OpTypeFunction %{}", .{ f.result_id, f.return_type });
                for (f.parameters) |param| {
                    try writer.print("%{} ", .{param});
                }

                try writer.print("\n", .{});
            },
            .composite_extract => |composite| {
                try writer.print("%{} = OpCompositeExtract %{} %{}", .{ composite.result_id, composite.result_type, composite.composite });

                for (composite.indexes) |index| {
                    try writer.print(" {}", .{index});
                }

                try writer.print("\n", .{});
            },
            .type_float => |ty_float| {
                try writer.print("%{} = OpTypeFloat {}", .{ ty_float.result_id, ty_float.width });

                if (ty_float.fp_enconding) |enc| {
                    try writer.print(" {s}", .{@tagName(enc)});
                }

                try writer.print("\n", .{});
            },
            .extension => |name| {
                try writer.print("OpExtension \"{s}\"\n", .{name});
            },
            .variable => |variable| {
                try writer.print("%{} = OpVariable %{} {s}", .{ variable.result_id, variable.result_type, @tagName(variable.storage_class) });

                if (variable.init) |_init| {
                    try writer.print(" %{}", .{_init});
                }

                try writer.print("\n", .{});
            },
            .ext_inst_import => |ins_import| {
                try writer.print("%{} = OpExtInstImport \"{s}\"\n", .{ ins_import.result_id, ins_import.name });
            },
            .ext_inst => |ext| {
                try writer.print("%{} = OpExtInst %{} %{} {}", .{ ext.result_id, ext.result_type, ext.set, ext.instruction });

                for (ext.operands) |operand| {
                    try writer.print(" %{}", .{operand});
                }

                try writer.print("\n", .{});
            },
            .source => |s| {
                try writer.print("OpSource {s} {}\n", .{ @tagName(s.source_lang), s.version });
            },
            .source_extension => |ext| {
                try writer.print("OpSourceExtension \"{s}\"\n", .{ext});
            },
            .name => |name| {
                try writer.print("OpName %{} \"{s}\"\n", .{ name.id_target, name.name });
            },
            .execution_mode => |exe| {
                try writer.print("OpExecutionMode %{} {s}", .{ exe.entry_point, @tagName(exe.mode) });

                for (exe.literals) |literal| {
                    try writer.print(" {}", .{literal});
                }

                try writer.print("\n", .{});
            },
            .entry_point => |entry| {
                try writer.print("OpEntryPoint {s} %{} \"{s}\"", .{ @tagName(entry.execution_model), entry.entry_point, entry.name });

                for (entry.interfaces) |interface| {
                    try writer.print(" %{}", .{interface});
                }

                try writer.print("\n", .{});
            },
            ._return => {
                try writer.print("OpReturn\n", .{});
            },
            .type_int => |int| {
                try writer.print("%{} = OpTypeInt {} {}\n", .{ int.result_id, int.width, int.signedness });
            },
            .type_pointer => |ptr| {
                try writer.print("%{} = OpTypePointer {s} %{}\n", .{ ptr.result_id, @tagName(ptr.storage_class), ptr.ty });
            },
            .function_end => {
                try writer.print("OpFunctionEnd\n", .{});
            },
            .store => |store| {
                try writer.print("OpStore %{} %{}\n", .{ store.pointer, store.object });
            },
            .type_array => |array| {
                try writer.print("%{} = OpTypeArray %{} %{}\n", .{ array.result_id, array.element_type, array.length });
            },
            .type_vector => |vec| {
                try writer.print("%{} = OpTypeVector %{} {}\n", .{ vec.result_id, vec.component_type, vec.component_count });
            },
            .constant_null => |const_null| {
                try writer.print("%{} = OpConstantNull %{}\n", .{ const_null.result_id, const_null.result_type });
            },
            .member_decorate => |dec| {
                try writer.print("OpMemberDecorate %{} {} {s}", .{ dec.structure_type, dec.member, @tagName(dec.decoration) });

                switch (dec.extra_operand) {
                    .literal => |lit| {
                        try writer.print(" {}", .{lit});
                    },
                    .build_in => |b| {
                        try writer.print(" {s}", .{@tagName(b)});
                    },
                    else => {},
                }

                try writer.print("\n", .{});
            },
            .decoration => |dec| {
                try writer.print("OpDecorate %{} {s}", .{ dec.id_target, @tagName(dec.decoration) });

                switch (dec.extra_operand) {
                    .literal => |lit| {
                        try writer.print(" {}", .{lit});
                    },
                    .build_in => |b| {
                        try writer.print(" {s}", .{@tagName(b)});
                    },
                    else => {},
                }

                try writer.print("\n", .{});
            },
            ._unk => |op| {
                try writer.print("{s} is ??\n", .{@tagName(op)});
            },
        }
    }

    pub fn deinit(self: *DisplayCtx) void {
        self.symbols.deinit();
    }
};
