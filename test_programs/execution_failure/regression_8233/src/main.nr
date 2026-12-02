use std::convert::UnsafeFrom;
global G_A: u128 = 34475917616803563277280217276819298828;
fn main(c: bool) -> pub u32 {
    let mut d: [Field; 1] = func_3(779302847);
    d = if c {
        d[0] = (Field::unsafe_from(G_A));
        d
    } else { d };
    1948156509
}

fn func_3(b: u32) -> [Field; 1] {
    [
        if true {
            if (if (!false) { 1061432097 } else { (b >> 41) } < (506440519 - 3531841762)) {
                if true {
                    (
                        (Field::unsafe_from(G_A))
                            - (
                                Field::unsafe_from(297742546099112882246414176413370796930_u128)
                                    + (Field::from(b))
                            )
                    )
                } else {
                    (Field::unsafe_from(G_A))
                }
            } else {
                (Field::unsafe_from(G_A))
            }
        } else {
            (Field::from(b))
        },
    ]
}
