#[field(not(goldilocks))]
global G_A: Field = 292434322542114415011969994633470574393;
#[field(goldilocks)]
global G_A: Field = 2924343225421144150;
#[field(not(goldilocks))]
global G_B: Field = 157653526363045079447323020681982670581;
#[field(goldilocks)]
global G_B: Field = 1576535263630450794;
unconstrained fn main() -> pub [u8; 32] {
    func_2([(0, &mut -G_A)]).to_le_bytes()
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
    (G_B / *b[0].1)
}
