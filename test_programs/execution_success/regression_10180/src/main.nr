use std::convert::UnsafeFrom;
// Each value is held as its low and high 64 bits, so that every literal fits a 64-bit field.
global G_B: [(str<2>, Field, Field)] = [
    ("SM", 12972506972579050225, 10485993091680418428),
    ("QK", 13999823591195320090, 1545912450287942643),
    ("XJ", -6979144911439761026, -16444905196551985529),
]
    .as_vector();
fn main(b: bool) -> pub u128 {
    if b {
        u128::unsafe_from(G_B[(1783103175_u32 % G_B.len())].1)
            + (u128::unsafe_from(G_B[(1783103175_u32 % G_B.len())].2) << 64)
    } else {
        u128::unsafe_from(G_B[1771627614_u32].1 / G_B[2334904280_u32].1)
            + (u128::unsafe_from(G_B[1771627614_u32].2 / G_B[2334904280_u32].2) << 64)
    }
}
