use std::convert::UnsafeFrom;
#[field(not(goldilocks))]
global G_A: [Field] = [-282608142060723387702497189224219065418].as_vector();
#[field(goldilocks)]
global G_A: [Field] = [-2826081420607233877].as_vector();
fn main() -> pub u8 {
    let (a, _) = G_A.pop_back();
    let (_, f) = a.pop_back();
    u8::unsafe_from(f)
}
