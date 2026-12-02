// Each value is held as its low and high 64 bits, so that every literal fits a 64-bit field.
global G_A_LO: [[Field; 1]; 2] = [[-1549889079292348122], [-6177204145211530838]];
global G_A_HI: [[Field; 1]; 2] = [[-13233350864735369550], [-4678676765412182605]];
fn main() {
    if true {
        for idx_a in 7845584091265575028_i64..7845584091265575034_i64 {
            let mut b: [&mut u32; 1] = [(&mut 81586902_u32)];
            let g: (i64, (i8, Field, Field, Field, Field, Field), u64) = (
                idx_a,
                (
                    -118_i8, 1, (13668992089290912497 / G_A_LO[1_u32][((*b[0_u32]) % 1_u32)]),
                    (8421153372149041350 / G_A_HI[1_u32][((*b[0_u32]) % 1_u32)]),
                    G_A_LO[((*b[0_u32]) % 2_u32)][((*b[0_u32]) % 1_u32)],
                    G_A_HI[((*b[0_u32]) % 2_u32)][((*b[0_u32]) % 1_u32)],
                ), 1313306195659668909_u64,
            );
        }
    }
}
