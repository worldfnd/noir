unconstrained fn main() -> pub [u8; 32] {
    func_2([(0, &mut -2924343225)]).to_le_bytes()
}
unconstrained fn func_2(mut b: [(u32, &mut Field); 1]) -> Field {
    let mut idx_e: u32 = 0;
    loop {
        if idx_e == 1 {
            break;
        } else {
            idx_e = idx_e + 1;
        }
    }
    // The dividend is a multiple of the divisor, so the quotient is the same on every field.
    (-4610330215327643175 / *b[0].1)
}
