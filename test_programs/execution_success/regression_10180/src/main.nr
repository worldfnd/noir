use std::convert::UnsafeFrom;
global G_B: [(str<2>, Field)] = [
    ("SM", 1934324309209150576),
    ("QK", 2851705133082291778),
    ("XJ", -3033549574772107481),
]
    .as_vector();
fn main(b: bool) -> pub u128 {
    if b {
        u128::unsafe_from(G_B[(1783103175_u32 % G_B.len())].1)
    } else {
        u128::unsafe_from(G_B[1771627614_u32].1 / G_B[2334904280_u32].1)
    }
}
