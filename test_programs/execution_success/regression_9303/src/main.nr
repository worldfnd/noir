global G_A: (Field, bool, bool) = (1, true, true);
unconstrained fn main() -> pub ([u8; 32], bool) {
    let mut ctx_limit: u32 = 2;
    let (value, flag) = func_5(((&mut [-1]), (&mut false)), G_A, (&mut ctx_limit));
    // Negated, so that the expected `-1` gives the bytes of 1 on every field.
    let negated = -value;
    (negated.to_le_bytes(), flag)
}
unconstrained fn func_5(
    a: (&mut [Field; 1], &mut bool),
    mut c: (Field, bool, bool),
    ctx_limit: &mut u32,
) -> (Field, bool) {
    if ((*ctx_limit) == 0_u32) {
        (a.0[0], *a.1)
    } else {
        *ctx_limit = ((*ctx_limit) - 1_u32);
        func_5(if (*a.1) { a } else { (a.0, (&mut c.1)) }, c, ctx_limit)
    }
}
