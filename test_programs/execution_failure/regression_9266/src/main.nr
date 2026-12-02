use std::convert::UnsafeFrom;
global G_A: [Field] =
    [-Field::unsafe_from(282608142060723387702497189224219065418_u128)].as_vector();
fn main() -> pub u8 {
    let (a, _) = G_A.pop_back();
    let (_, f) = a.pop_back();
    u8::unsafe_from(f)
}
