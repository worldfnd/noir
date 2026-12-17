//! The intrinsics Mavros declares in its additions to the standard library.

use crate::hir::comptime::InterpreterError;
use crate::hir::def_collector::dc_crate::CompilationError;
use crate::monomorphization::ast::{Definition, Expression};
use crate::monomorphization::errors::MonomorphizationError;
use crate::monomorphization::visitor::visit_expr;
use crate::shared::Builtin;
use crate::test_utils::{
    GetProgramOptions, get_monomorphized_with_options, get_program_with_options,
};

/// A `#[builtin]` is declared only in the standard library, which the root crate stands in for.
fn as_stdlib() -> GetProgramOptions<'static> {
    GetProgramOptions { root_and_stdlib: true, ..Default::default() }
}

/// Mavros reads the monomorphized program, so a runtime call to one of its intrinsics has to
/// reach that program as a call to the builtin Mavros declared. A name outside the builtin list
/// stops at monomorphization instead.
#[test]
fn a_runtime_call_keeps_its_mavros_intrinsic_through_monomorphization() {
    let programs = [
        (
            Builtin::MavrosUnsafeCast,
            "
            #[builtin(mavros_unsafe_cast)]
            fn unsafe_cast<T>(x: Field) -> T {}
            fn main() -> pub u8 { unsafe_cast(1) }
        ",
        ),
        (
            Builtin::MavrosSpread,
            "
            #[builtin(mavros_spread)]
            fn spread_inner(value: u32, bits: u32) -> u64 {}
            fn main(x: u32) -> pub u64 { spread_inner(x, 8) }
        ",
        ),
        (
            Builtin::MavrosUnspread,
            "
            #[builtin(mavros_unspread)]
            fn unspread_inner(value: u64, bits: u32) -> (u32, u32) {}
            fn main(x: u64) -> pub (u32, u32) { unspread_inner(x, 8) }
        ",
        ),
    ];
    for (intrinsic, source) in programs {
        let program = get_monomorphized_with_options(source, as_stdlib())
            .unwrap_or_else(|error| panic!("{intrinsic}: {error:?}"));
        let mut called = false;
        for function in &program.functions {
            visit_expr(&function.body, &mut |expr| {
                if let Expression::Call(call) = expr
                    && let Expression::Ident(ident) = call.func.as_ref()
                {
                    called |= ident.definition == Definition::Builtin(intrinsic);
                }
                true
            });
        }
        assert!(called, "{intrinsic}: {program}");
    }

    let unknown = "
        #[builtin(mavros_no_such_intrinsic)]
        fn no_such_intrinsic(x: u32) -> u32 {}
        fn main(x: u32) -> pub u32 { no_such_intrinsic(x) }
    ";
    let error = get_monomorphized_with_options(unknown, as_stdlib()).unwrap_err();
    assert!(
        matches!(
            &error,
            MonomorphizationError::UnknownBuiltin { name, .. } if name == "mavros_no_such_intrinsic"
        ),
        "{error:?}"
    );
}

/// Each Mavros intrinsic resolves from the name Mavros declares it under. This compiler implements
/// none of them, so the comptime interpreter refuses a call to one by that name, whatever its
/// arguments, rather than evaluate it as some other builtin.
#[test]
fn comptime_refuses_a_mavros_intrinsic() {
    let programs = [
        (
            "mavros_unsafe_cast",
            Builtin::MavrosUnsafeCast,
            "
            #[builtin(mavros_unsafe_cast)]
            fn unsafe_cast<T>(x: Field) -> T {}
            fn main() { comptime { let _: u8 = unsafe_cast(1); } }
        ",
        ),
        (
            "mavros_spread",
            Builtin::MavrosSpread,
            "
            #[builtin(mavros_spread)]
            fn spread_inner(value: u32, bits: u32) -> u64 {}
            fn main() { comptime { let _ = spread_inner(3, 8); } }
        ",
        ),
        (
            "mavros_unspread",
            Builtin::MavrosUnspread,
            "
            #[builtin(mavros_unspread)]
            fn unspread_inner(value: u64, bits: u32) -> (u32, u32) {}
            fn main() { comptime { let _ = unspread_inner(5, 8); } }
        ",
        ),
    ];
    for (builtin, intrinsic, source) in programs {
        assert_eq!(Builtin::lookup(builtin), Some(intrinsic));

        let errors = get_program_with_options(source, as_stdlib()).2;
        let refused = errors.iter().any(|error| {
            matches!(
                error,
                CompilationError::InterpreterError(InterpreterError::Unimplemented { item, .. })
                    if item.contains(&format!("'{builtin}'"))
            )
        });
        assert!(refused, "{builtin}: {errors:?}");
    }
}
