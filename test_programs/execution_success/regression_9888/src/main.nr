use std::convert::UnsafeFrom;
global G_A: [Field] =
    [(-8947562340066906661), (4890855379392295521), (-3348122934881737601)].as_vector();
fn main(b: pub u8) -> pub u8 {
    let b = Field::from(b);
    let result = if b == -2840152182309192257 {
        -b
    } else if b == -6418248756896259717 {
        G_A[1887189234_u32]
    } else {
        b
    };
    u8::unsafe_from(result)
}
