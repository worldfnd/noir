use std::convert::UnsafeFrom;
#[field(not(goldilocks))]
global G_A: [Field] = [
    (-89475623400669066614290885116958338078),
    (48908553793922955213460396216351077763),
    (-334812293488173760196216156611283261679),
]
    .as_vector();
#[field(goldilocks)]
global G_A: [Field] =
    [(-8947562340066906661), (4890855379392295521), (-3348122934881737601)].as_vector();
#[field(not(goldilocks))]
global G_B: Field = -284015218230919225711528337869756109769;
#[field(goldilocks)]
global G_B: Field = -2840152182309192257;
#[field(not(goldilocks))]
global G_C: Field = -64182487568962597178733740932221199270;
#[field(goldilocks)]
global G_C: Field = -6418248756896259717;
fn main(b: pub u8) -> pub u8 {
    let b = Field::from(b);
    let result = if b == G_B {
        -b
    } else if b == G_C {
        G_A[1887189234_u32]
    } else {
        b
    };
    u8::unsafe_from(result)
}
