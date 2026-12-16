use std::convert::UnsafeFrom;
global G_A: [Field] = [-2826081420607233877].as_vector();
fn main() -> pub u8 {
    let (a, _) = G_A.pop_back();
    let (_, f) = a.pop_back();
    u8::unsafe_from(f)
}
