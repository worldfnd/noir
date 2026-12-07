use std::{collections::BTreeMap, path::Path};

use acvm::acir::{circuit::Program, native_types::WitnessMap};
use acvm::blackbox_solver::StubbedBlackBoxSolver;
use acvm::pwg::{ACVM, ACVMStatus};
use acvm::{AcirField, FieldConfig, FieldElement, FieldId};
use noirc_driver::{
    CompileOptions, check_crate_with_comptime_io, compile_no_check, file_manager_with_stdlib,
    prepare_crate,
};
use noirc_errors::CustomDiagnostic;
use noirc_frontend::elaborator::{FrontendOptions, UnstableFeature};
use noirc_frontend::graph::CrateId;
use noirc_frontend::hir::comptime::{ComptimeIo, EvaluationTracker};
use noirc_frontend::hir::def_map::{CrateDefMap, parse_file};
use noirc_frontend::hir::{CheckState, Context, ParsedFiles};
use noirc_frontend::monomorphization::monomorphize;

/// The frontend options these tests elaborate under: `field`, with enums enabled.
fn frontend_options(field: FieldId) -> FrontendOptions<'static> {
    FrontendOptions {
        debug_comptime_in_file: None,
        enabled_unstable_features: &[UnstableFeature::Enums],
        disable_required_unstable_features: true,
        field: FieldConfig::new(field),
    }
}

/// Where comptime code prints, with a tracker: it makes the interpreter answer
/// `is_unconstrained()` from the calling context rather than always `true`, so constrained
/// branches run under `comptime` as well.
fn tracking_io() -> ComptimeIo {
    ComptimeIo {
        evaluation_tracker: Some(EvaluationTracker::new(Default::default())),
        ..ComptimeIo::stdout()
    }
}

/// A context holding the standard library and `source` as `main.nr`, ready to elaborate.
fn context_with_stdlib(source: &str) -> (Context, CrateId) {
    let root = Path::new("");
    let file_name = Path::new("main.nr");
    let mut file_manager = file_manager_with_stdlib(root);
    file_manager.add_file_with_source(file_name, source.to_owned()).unwrap();
    let parsed_files: ParsedFiles = file_manager
        .as_file_map()
        .all_file_ids()
        .map(|&file_id| (file_id, parse_file(&file_manager, file_id)))
        .collect();
    let mut context = Context::new(file_manager, parsed_files);
    let crate_id = prepare_crate(&mut context, file_name);
    (context, crate_id)
}

/// Every diagnostic of elaborating `source` under `field`, rendered. The standard library's
/// warnings are included, which `check_crate` would drop.
fn elaborate(source: &str, field: FieldId) -> Vec<String> {
    let options = frontend_options(field);
    let (mut context, crate_id) = context_with_stdlib(source);
    let (mut comptime_io, mut state) = (tracking_io(), CheckState::default());
    let errors =
        CrateDefMap::collect_defs(crate_id, &mut context, options, &mut comptime_io, &mut state);
    errors
        .iter()
        .map(|error| {
            let location = error.location();
            let path = context.file_manager.path(location.file).unwrap().display();
            let diagnostic = CustomDiagnostic::from(error);
            let notes: Vec<_> =
                diagnostic.secondaries.iter().map(|secondary| secondary.message.clone()).collect();
            format!(
                "{path} @ {}: {} {}",
                location.span.start(),
                diagnostic.message,
                notes.join(" ")
            )
        })
        .collect()
}

#[test]
fn numeric_traits_and_limits_work_for_configured_fields() {
    let source = "
        use std::cmp::Ord;
        use std::default::Default;
        use std::ops::{Add, Sub, Mul, Div, Rem, Neg, Not, BitOr, BitAnd, BitXor, Shl, Shr};

        fn exercise<T>(a: T, b: T) -> T
        where
            T: Add + Sub + Mul + Div + Rem + Not + BitOr + BitAnd + BitXor + Shl + Shr + Ord + Default + Eq,
        {
            let c = a.add(b).sub(b).mul(b).div(b).rem(b).bitxor(b);
            let c = c.not().not().bitor(b).bitand(c).shl(b).shr(b);
            if c.cmp(T::default()) == std::cmp::Ordering::less() { b } else { c }
        }

        fn main() {
            comptime {
                assert(exercise(1 as u8, 2 as u8) == 3);
                assert(exercise(1 as u34, 2 as u34) == 3);
                assert(exercise(1 as u256, 2 as u256) == 3);
                assert(exercise(1 as i128, 2 as i128) == 3);
                assert(exercise(1 as i34, 2 as i34) == 3);
                assert((1 as i34).neg() == -1);
                assert(u128::max_value() == 340282366920938463463374607431768211455);
                assert(u34::max_value() == 17179869183);
                assert(u34::min_value() == 0);
                assert(u34::bits() == 34);
                assert(i34::max_value() == 8589934591);
                assert(i34::min_value() == -8589934592);
                assert(i128::max_value() == 170141183460469231731687303715884105727);
                assert(i128::min_value() == -170141183460469231731687303715884105728);
                assert(i16384::bits() == 16384);
                assert(u2::max_value() == 3);
                assert(u2::min_value() == 0);
                assert(i2::max_value() == 1);
                assert(i2::min_value() == -2);
                assert(u2::bits() == 2);
                assert(u3::max_value() == 7);
                assert(i3::min_value() == -4);
            }
        }
    ";
    for field in FieldId::ALL {
        let errors = elaborate(source, field);
        assert!(errors.is_empty(), "{field}: {}", errors.join("\n"));
    }
}

/// `Type::as_integer` describes an integer type of every width the language has: `IntegerType`
/// holds the width in a `u32`, which the widest type needs.
#[test]
fn as_integer_describes_an_integer_type_of_every_width() {
    let source = "
        fn main() {
            comptime {
                let narrow = quote { u34 }.as_type().as_integer().unwrap();
                assert(!narrow.is_signed());
                assert(narrow.bits() == 34);
                let wide = quote { i<256> }.as_type().as_integer().unwrap();
                assert(wide.is_signed());
                assert(wide.bits() == 256);
                assert(quote { u16384 }.as_type().as_integer().unwrap().bits() == 16384);
                assert(quote { Field }.as_type().as_integer().is_none());
            }
        }
    ";
    for field in FieldId::ALL {
        let errors = elaborate(source, field);
        assert!(errors.is_empty(), "{field}: {}", errors.join("\n"));
    }
}

/// `Field::lt`, `Hash` for the integers wider than `u32` and the wrapping operations have one
/// definition each, and it computes the same values under every field: the wrapping results at
/// the corners of every width, the 32-bit limbs a hasher is handed, and the canonical order.
#[test]
fn wrapping_hash_and_field_order_hold_their_values_under_every_field() {
    let source = "
        use std::hash::{Hash, Hasher};
        use std::ops::{WrappingAdd, WrappingSub, WrappingMul};

        struct Limbs { values: [Field; 4], len: u32 }
        impl Hasher for Limbs {
            fn finish(self) -> Field { Field::from(self.len) }
            fn write(&mut self, input: Field) {
                self.values[self.len] = input;
                self.len += 1;
            }
        }

        unconstrained fn check_unconstrained_order() {
            assert(Field::lt(0, -1));
            assert(!Field::lt(-1, 0));
        }

        fn main() {
            comptime {
                let max64 = u64::max_value();
                let max128 = u128::max_value();
                assert(max64.wrapping_add(1) == 0);
                assert(max128.wrapping_add(max128) == max128 - 1);
                assert(0u64.wrapping_sub(1) == max64);
                assert(0u128.wrapping_sub(max128) == 1);
                assert(5u64.wrapping_add(7) == 12);
                assert(7u128.wrapping_sub(5) == 2);
                assert(max64.wrapping_mul(max64) == 1);
                assert(max128.wrapping_mul(max128) == 1);
                assert((1u128 << 64).wrapping_mul(1u128 << 64) == 0);
                assert(i64::max_value().wrapping_add(1) == i64::min_value());
                assert(i64::min_value().wrapping_sub(1) == i64::max_value());
                assert(i64::min_value().wrapping_mul(-1) == i64::min_value());

                let max8 = u8::max_value();
                let max16 = u16::max_value();
                let max32 = u32::max_value();
                assert(max8.wrapping_add(1) == 0);
                assert(0u8.wrapping_sub(1) == max8);
                assert(max8.wrapping_mul(max8) == 1);
                assert(max16.wrapping_add(max16) == max16 - 1);
                assert(0u16.wrapping_sub(max16) == 1);
                assert(max16.wrapping_mul(max16) == 1);
                assert(max32.wrapping_add(1) == 0);
                assert(max32.wrapping_add(max32) == max32 - 1);
                assert(0u32.wrapping_sub(1) == max32);
                assert(0u32.wrapping_sub(max32) == 1);
                assert(max32.wrapping_mul(max32) == 1);
                assert(0x10000u32.wrapping_mul(0x10000) == 0);
                assert(0x12345678u32.wrapping_mul(0x9abcdef0) == 0x242d2080);

                let mut limbs = Limbs { values: [0; 4], len: 0 };
                max64.hash(&mut limbs);
                assert(limbs.len == 2);
                assert(limbs.values == [0xffffffff, 0xffffffff, 0, 0]);
                limbs = Limbs { values: [0; 4], len: 0 };
                0x112233445566778899aabbccddeeff00u128.hash(&mut limbs);
                assert(limbs.len == 4);
                assert(limbs.values == [0xddeeff00, 0x99aabbcc, 0x55667788, 0x11223344]);
                limbs = Limbs { values: [0; 4], len: 0 };
                (-1i64).hash(&mut limbs);
                assert(limbs.values == [0xffffffff, 0xffffffff, 0, 0]);

                assert(Field::lt(0, 1));
                assert(!Field::lt(1, 0));
                assert(!Field::lt(42, 42));
                assert(Field::lt(1, 0x100));
                assert(Field::lt(0x100, -1));
                assert(!Field::lt(-1, 0));
                assert(Field::lt(-2, -1));
                assert(!Field::lt(-1, -2));
                check_unconstrained_order();
            }
        }
    ";
    for field in FieldId::ALL {
        let errors = elaborate(source, field);
        assert!(errors.is_empty(), "{field}: {}", errors.join("\n"));
    }
}

/// The monomorphized program of `source`, compiled against the stdlib under `field`.
fn monomorphized(source: &str, field: FieldId) -> String {
    let (context, crate_id) = context_with_stdlib(source);
    let options = CompileOptions { field, ..Default::default() };
    let (context, result) =
        check_crate_with_comptime_io(context, crate_id, &options, &mut tracking_io());
    result.expect("the program compiles");
    let main = context.get_main_function(&crate_id).expect("main is defined");
    monomorphize(main, &context.def_interner, false).unwrap().to_string()
}

/// Wrapping arithmetic is integer code under every field: no operation on any integer type names
/// `Field` in the monomorphized program.
#[test]
fn integer_wrapping_arithmetic_names_no_field() {
    let types = ["u8", "u16", "u32", "u64", "u128", "i8", "i16", "i32", "i64"];
    let mut naming_field = Vec::new();
    for field in FieldId::ALL {
        for op in ["Add", "Sub", "Mul"] {
            for typ in types {
                let method = op.to_lowercase();
                let source = format!(
                    "use std::ops::Wrapping{op};
                    fn main(x: {typ}, y: {typ}) -> pub {typ} {{ x.wrapping_{method}(y) }}"
                );
                if monomorphized(&source, field).contains("Field") {
                    naming_field.push(format!("{field}: wrapping_{method} on {typ}"));
                }
            }
        }
    }
    assert!(naming_field.is_empty(), "these name `Field`:\n{}", naming_field.join("\n"));
}

/// `u8`, `u16` and `u64` wrap in the type twice as wide, under every field.
#[test]
fn wrapping_arithmetic_widens_under_every_field() {
    for field in FieldId::ALL {
        for (bits, wide) in [(8, 16), (16, 32), (64, 128)] {
            for method in ["add", "sub", "mul"] {
                let source = format!(
                    "use std::ops::{{WrappingAdd, WrappingMul, WrappingSub}};
                    fn main(x: u{bits}, y: u{bits}) -> pub u{bits} {{ x.wrapping_{method}(y) }}"
                );
                let program = monomorphized(&source, field);
                assert!(
                    program.contains(&format!("as u{wide}")),
                    "{field}: wrapping_{method} on u{bits}\n{program}"
                );
            }
        }
    }
}

fn compile_circuit(source: &str) -> Program<FieldElement> {
    let (context, crate_id) = context_with_stdlib(source);
    let options = CompileOptions::default();
    let (context, result) =
        check_crate_with_comptime_io(context, crate_id, &options, &mut tracking_io());
    result.expect("the program type checks");
    let main = context.get_main_function(&crate_id).expect("main is defined");
    compile_no_check(&context, &options, Path::new(""), false, main, None, false)
        .expect("the program lowers to a circuit")
        .program
}

fn solve_circuit(
    program: &Program<FieldElement>,
    inputs: impl IntoIterator<Item = u128>,
) -> WitnessMap<FieldElement> {
    let circuit = &program.functions[0];
    let arguments = circuit.circuit_arguments();
    let inputs: Vec<_> = inputs.into_iter().map(FieldElement::from).collect();
    assert_eq!(inputs.len(), arguments.len(), "one input per circuit argument");
    let initial_witness =
        WitnessMap::from(arguments.into_iter().zip(inputs).collect::<BTreeMap<_, _>>());
    let mut acvm = ACVM::new(
        &StubbedBlackBoxSolver,
        &circuit.opcodes,
        initial_witness,
        &program.unconstrained_functions,
        &[],
    );
    assert_eq!(acvm.solve(), ACVMStatus::Solved);
    acvm.finalize()
}

/// Even the Goldilocks circuit backend can lower all six operations on dynamic inputs.
#[test]
fn wrapping_32_bit_arithmetic_runs_in_a_circuit() {
    let source = "
        use std::ops::{WrappingAdd, WrappingSub, WrappingMul};
        fn main(x: u32, y: u32, expected: [u32; 3]) {
            assert(x.wrapping_add(y) == expected[0]);
            assert(x.wrapping_sub(y) == expected[1]);
            assert(x.wrapping_mul(y) == expected[2]);

            let a = x as i32;
            let b = y as i32;
            assert(a.wrapping_add(b) == expected[0] as i32);
            assert(a.wrapping_sub(b) == expected[1] as i32);
            assert(a.wrapping_mul(b) == expected[2] as i32);
        }
    ";
    let program = compile_circuit(source);
    for (x, y) in [
        (0, 1),
        (u32::MAX, 1),
        (u32::MAX, u32::MAX),
        (i32::MAX as u32, 1),
        (i32::MIN as u32, u32::MAX),
        (0x10000, 0x10000),
        (0x12345678, 0x9abcdef0),
    ] {
        solve_circuit(
            &program,
            [x, y, x.wrapping_add(y), x.wrapping_sub(y), x.wrapping_mul(y)].map(u128::from),
        );
    }
}

#[test]
fn field_order_runs_in_a_circuit() {
    let byte_count = FieldElement::max_num_bits().div_ceil(8) as usize;
    let comparison = |lt: &str| {
        format!(
            "fn main(x: [u8; {byte_count}], y: [u8; {byte_count}]) -> pub bool {{
                {lt}(Field::from_le_bytes(x), Field::from_le_bytes(y))
            }}"
        )
    };
    let program = compile_circuit(&comparison("Field::lt"));
    let circuit = &program.functions[0];
    if FieldId::linked() == FieldId::Bn254 {
        // The comparison every field shares takes no more opcodes than the BN254-specific one.
        let bn254 = compile_circuit(&comparison("std::field::bn254::lt"));
        let (shared, specific) = (circuit.opcodes.len(), bn254.functions[0].opcodes.len());
        assert!(shared <= specific, "Field::lt took {shared} opcodes, bn254::lt {specific}");
    }

    let zero = FieldElement::zero();
    let one = FieldElement::one();
    let max = -one;
    let mut bytes = vec![0; byte_count.div_ceil(2) + 1];
    bytes[0] = 1;
    let radix = FieldElement::from_be_bytes_reduce(&bytes);
    for (x, y, expected) in [
        (zero, one, true),
        (one, zero, false),
        (zero, max, true),
        (max, zero, false),
        (max, max, false),
        (max - one, max, true),
        (max, max - one, false),
        (radix - one, radix, true),
        (radix, radix - one, false),
    ] {
        let inputs = x.to_le_bytes().into_iter().chain(y.to_le_bytes()).map(u128::from);
        let witness = solve_circuit(&program, inputs);
        let output = circuit.return_values.0.first().unwrap();
        assert_eq!(witness[output], FieldElement::from(u128::from(expected)), "{x}, {y}");
    }
}

/// The limb multiplication of a `u128` divides by a constant. A divisor passed in as an argument
/// is a variable to a backend that does not specialize the callee, and costs it far more.
#[test]
fn wrapping_u128_multiplication_divides_by_a_constant() {
    let source = "use std::ops::WrappingMul;
        fn main(x: u128, y: u128) -> pub u128 { x.wrapping_mul(y) }";
    for field in FieldId::ALL {
        let program = monomorphized(source, field);
        // A local is printed as `name$l<id>`, a global as `name$g<id>`.
        let by_a_local = program
            .lines()
            .filter(|line| {
                line.split(" / ").chain(line.split(" % ")).skip(1).any(|divisor| {
                    divisor
                        .split(|c: char| !c.is_alphanumeric() && c != '_' && c != '$')
                        .next()
                        .is_some_and(|name| name.contains("$l"))
                })
            })
            .collect::<Vec<_>>();
        assert!(by_a_local.is_empty(), "{field}: {by_a_local:?}\n{program}");
    }
}

/// An `Ordering` is one of three small integers, so comparing integers through `Ord` involves
/// no `Field`.
#[test]
fn ordering_holds_no_field() {
    let source = "
        #[derive(Eq, Ord)]
        struct Version { major: u32, minor: u32 }

        fn main(a: u32, b: u32) -> pub bool {
            let (older, newer) = (Version { major: a, minor: b }, Version { major: b, minor: a });
            (older < newer) & (older.cmp(newer) == std::cmp::Ordering::less())
        }";
    for field in FieldId::ALL {
        let program = monomorphized(source, field);
        assert!(!program.contains("Field"), "{field}:\n{program}");
    }
}

/// The standard library has no item that says which field it is compiled for.
#[test]
fn the_standard_library_does_not_name_its_field() {
    let source = "fn main() { assert(std::compat::is_bn254()); }";
    for field in FieldId::ALL {
        let errors = elaborate(source, field);
        assert!(
            errors.iter().any(|error| error.contains("Could not resolve 'compat' in path")),
            "{field}: {errors:?}"
        );
    }
}

#[test]
fn bn254_crypto_is_gated_by_the_configured_field() {
    let source = "fn main() { let _ = std::hash::pedersen_hash([1]); }";
    for field in FieldId::ALL {
        let errors = elaborate(source, field);
        if field == FieldId::Bn254 {
            assert!(errors.is_empty(), "{}", errors.join("\n"));
        } else {
            assert!(!errors.is_empty(), "pedersen_hash should not resolve under {field}");
        }
    }
}

/// `UnsafeFrom` wraps: into `Field` modulo the field, a signed source by its bit pattern, and out
/// of `Field` to the low bits of the target.
#[test]
fn unsafe_from_reduces_and_truncates_at_the_boundaries() {
    use num_bigint::BigUint;

    let u64_max = BigUint::from(u64::MAX);
    let u256_max = (BigUint::from(1u8) << 256u32) - 1u8;
    for field in FieldId::ALL {
        let modulus = FieldConfig::new(field).modulus();
        let source = format!(
            "
            use std::convert::UnsafeFrom;

            fn main() {{
                comptime {{
                    let wide: u64 = {u64_max};
                    assert(Field::unsafe_from(wide) == {});
                    let wider: u256 = {u256_max};
                    assert(Field::unsafe_from(wider) == {});
                    let negative: i8 = -1;
                    assert(Field::unsafe_from(negative) == 255);

                    let element: Field = 0x1234;
                    assert(u8::unsafe_from(element) == 0x34);
                    let top: Field = {};
                    assert(u256::unsafe_from(top) == {});
                    let byte: Field = 255;
                    assert(i8::unsafe_from(byte) == -1);
                }}
            }}
            ",
            &u64_max % modulus,
            &u256_max % modulus,
            modulus - 1u8,
            modulus - 1u8,
        );
        let errors = elaborate(&source, field);
        assert!(errors.is_empty(), "{field}: {}", errors.join("\n"));
    }
}

/// The conversions can be named in full, with no import, in run-time and compile-time code.
#[test]
fn qualified_unsafe_from_path_resolves_in_runtime_and_comptime() {
    let source = "
        fn widen(x: u64) -> Field {
            <Field as std::convert::UnsafeFrom<u64>>::unsafe_from(x)
        }

        fn narrow(x: Field) -> u8 {
            <u8 as std::convert::UnsafeFrom<Field>>::unsafe_from(x)
        }

        fn main(x: u64) -> pub u8 {
            comptime {
                assert(widen(3) == 3);
                assert(narrow(259) == 3);
            }
            narrow(widen(x))
        }
    ";
    for field in FieldId::ALL {
        let errors = elaborate(source, field);
        assert!(errors.is_empty(), "{field}: {}", errors.join("\n"));
    }
}

/// `TryFrom` is `Some` exactly when the value fits, and then holds the value: into `Field`
/// below the modulus, out of `Field` within the target's range.
#[test]
fn try_from_is_some_exactly_when_the_value_fits() {
    use num_bigint::BigUint;

    let u64_max = BigUint::from(u64::MAX);
    for field in FieldId::ALL {
        let modulus = FieldConfig::new(field).modulus();
        let top = modulus - 1u8;
        let source = format!(
            "
            use std::convert::TryFrom;

            fn main() {{
                comptime {{
                    let wide: u64 = {u64_max};
                    assert(Field::try_from(wide).is_some() == {});
                    let below: u256 = {top};
                    assert(Field::try_from(below) == Option::some({top}));
                    let at: u256 = {modulus};
                    assert(Field::try_from(at).is_none());
                    let negative: i8 = -1;
                    assert(Field::try_from(negative).is_none());
                    let positive: i8 = 127;
                    assert(Field::try_from(positive) == Option::some(127));

                    let byte: Field = 255;
                    assert(u8::try_from(byte) == Option::some(255));
                    let over: Field = 256;
                    assert(u8::try_from(over).is_none());
                    let top: Field = {top};
                    assert(u256::try_from(top) == Option::some({top}));
                    let most: Field = 127;
                    assert(i8::try_from(most) == Option::some(127));
                    let past: Field = 128;
                    assert(i8::try_from(past).is_none());
                }}
            }}
            ",
            &u64_max < modulus,
        );
        let errors = elaborate(&source, field);
        assert!(errors.is_empty(), "{field}: {}", errors.join("\n"));
    }
}

/// Where `From` converts every value of the source, the denial of a cast into `Field` names it
/// rather than the conversions for a value that may not fit. Goldilocks has no `From<u64>`.
#[test]
fn the_denial_of_a_cast_into_field_suggests_from_where_every_value_fits() {
    for field in FieldId::ALL {
        let suggests_from = |typ: &str| {
            let source = format!(
                "fn widen(x: {typ}) -> Field {{ x as Field }}
                fn main() {{ let _ = widen(0); }}"
            );
            let errors = elaborate(&source, field);
            assert_eq!(errors.len(), 1, "{field} {typ}: {}", errors.join("\n"));
            errors[0].contains(&format!("Use `Field::from`, which converts every `{typ}` exactly"))
        };
        let wide_fits = field != FieldId::Goldilocks;
        for (typ, expected) in [
            ("u8", true),
            ("u32", true),
            ("u64", wide_fits),
            ("u128", wide_fits),
            ("u256", false),
            ("i8", false),
        ] {
            assert_eq!(suggests_from(typ), expected, "{field} {typ}");
        }
    }
}

/// `Expr::resolve` type checks a quoted expression inside whatever function it is given. A cast
/// is denied wherever it is resolved, a standard library function included.
#[test]
fn a_cast_resolved_inside_the_stdlib_is_denied_where_it_is_spliced() {
    let source = "
        comptime fn launder() -> Quoted {
            let inside = quote { std::mem::zeroed }
                .as_expr()
                .unwrap()
                .resolve(Option::none())
                .as_function_definition()
                .unwrap();
            let cast = quote { 5_u32 as Field }.as_expr().unwrap().resolve(Option::some(inside));
            quote { $cast }
        }

        fn main() {
            let _: Field = launder!();
        }
    ";
    // The same cast resolved in the function that splices it.
    let in_place = source.replace("Option::some(inside)", "Option::none()");
    for field in FieldId::ALL {
        for source in [source, in_place.as_str()] {
            let errors = elaborate(source, field);
            let denials =
                errors.iter().filter(|error| error.contains("Cannot cast `u32` as `Field`"));
            assert_eq!(denials.count(), 1, "{field}: {}", errors.join("\n"));
        }
    }
}
