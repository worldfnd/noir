use std::convert::UnsafeFrom;
#[field(not(goldilocks))]
global G_B: [(str<2>, Field)] = [
    ("SM", 193432430920915057603408161267722629873),
    ("QK", 28517051330822917784420357897851281178),
    ("XJ", -303354957477210748157621923488550325890),
]
    .as_vector();
#[field(goldilocks)]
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
