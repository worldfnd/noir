// Test that `#[field(..)]` keeps only the `foo` gated on the configured field.
fn main(mut x: u32) {
    assert(x > foo());
}

#[field(bn254)]
fn foo() -> u32 {
    1
}

#[field(23)]
fn foo() -> u32 {
    2
}

#[field(bls12_381)]
fn foo() -> u32 {
    3
}

#[field(goldilocks)]
fn foo() -> u32 {
    2
}
