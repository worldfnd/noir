#[field(not(goldilocks))]
global G_A: [[Field; 1]; 2] =
    [[-244112236639376348452645045105852040922], [-86306352895169753536594521383676370518]];
#[field(goldilocks)]
global G_A: [[Field; 1]; 2] = [[-2441122366393763484], [-8630635289516975353]];
#[field(not(goldilocks))]
global G_B: Field = 155342861061489534793205612322034234097;
#[field(goldilocks)]
global G_B: Field = 1553428610614895347;
fn main() {
    if true {
        for idx_a in 7845584091265575028_i64..7845584091265575034_i64 {
            let mut b: [&mut u32; 1] = [(&mut 81586902_u32)];
            let g: (i64, (i8, Field, Field, Field), u64) = (
                idx_a,
                (
                    -118_i8, 1, (G_B / G_A[1_u32][((*b[0_u32]) % 1_u32)]),
                    G_A[((*b[0_u32]) % 2_u32)][((*b[0_u32]) % 1_u32)],
                ), 1313306195659668909_u64,
            );
        }
    }
}
